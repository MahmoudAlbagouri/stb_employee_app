import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/error/app_failure.dart';

import '../../domain/app_notification.dart';
import '../../domain/notifications_repository.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

/// صندوق الإشعارات والعدّاد والبث اللحظي. البث يعمل والتطبيق أمام المستخدم
/// فقط؛ `NotificationsPaused` يغلقه و`NotificationsResumed` يعيده ويحدّث القائمة.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc(this._repository) : super(const NotificationsState()) {
    on<NotificationsStarted>(_onStarted);
    on<NotificationsRefreshed>(_onRefreshed);
    on<NotificationsMoreRequested>(_onMoreRequested);
    on<NotificationsPaused>(_onPaused);
    on<NotificationsResumed>(_onResumed);
    on<NotificationOpened>(_onOpened);
    on<NotificationAcknowledged>(_onAcknowledged);
    on<NotificationsAllRead>(_onAllRead);
    on<NotificationHidden>(_onHidden);
    on<NotificationsReadHidden>(_onReadHidden);
    on<NotificationsFiltered>(_onFiltered);
    on<_StreamEventArrived>(_onStreamEvent);
  }

  final NotificationsRepository _repository;
  StreamSubscription<NotificationEvent>? _stream;

  void _connect() {
    _stream ??= _repository.events().listen(
      (event) => add(_StreamEventArrived(event)),
    );
  }

  Future<void> _disconnect() async {
    await _stream?.cancel();
    _stream = null;
  }

  Future<void> _onStarted(
    NotificationsStarted event,
    Emitter<NotificationsState> emit,
  ) async {
    _connect();
    await _loadFirstPage(emit);
  }

  Future<void> _onRefreshed(
    NotificationsRefreshed event,
    Emitter<NotificationsState> emit,
  ) async {
    await _loadFirstPage(emit);
    event.done?.complete();
  }

  Future<void> _onPaused(
    NotificationsPaused event,
    Emitter<NotificationsState> emit,
  ) => _disconnect();

  Future<void> _onResumed(
    NotificationsResumed event,
    Emitter<NotificationsState> emit,
  ) async {
    _connect();
    await _loadFirstPage(emit);
  }

  Future<void> _loadFirstPage(Emitter<NotificationsState> emit) async {
    final (group, unreadOnly) = (state.group, state.unreadOnly);
    try {
      final page = await _repository.inbox(
        group: group,
        unreadOnly: unreadOnly,
      );
      // فلتر تغيّر أثناء الجلب: ردّ القديم لا يُعرض تحت الجديد
      if (state.group != group || state.unreadOnly != unreadOnly) return;
      emit(
        state.copyWith(
          items: page.items,
          unread: page.unread,
          page: page.page,
          totalPages: page.totalPages,
          isLoaded: true,
          clearFailure: true,
        ),
      );
    } on Object catch (error) {
      emit(state.copyWith(isLoaded: true, failure: toFailure(error)));
    }
  }

  Future<void> _onMoreRequested(
    NotificationsMoreRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final next = await _repository.inbox(
        page: state.page + 1,
        group: state.group,
        unreadOnly: state.unreadOnly,
      );
      emit(
        state.copyWith(
          items: [...state.items, ...next.items],
          page: next.page,
          totalPages: next.totalPages,
          isLoadingMore: false,
        ),
      );
    } on Object {
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onOpened(
    NotificationOpened event,
    Emitter<NotificationsState> emit,
  ) async {
    final item = event.notification;
    if (item.isRead) return;

    final now = DateTime.now().toUtc();
    emit(
      state.copyWith(
        items: _replaced(item.copyWith(readAt: now)),
        unread: (state.unread - 1).clamp(0, state.unread),
      ),
    );
    try {
      await _repository.markRead(item.id);
    } on AppFailure {
      // يبقى مقروءاً محلياً، ويصحَّح مع أول تحديث
    }
  }

  Future<void> _onAcknowledged(
    NotificationAcknowledged event,
    Emitter<NotificationsState> emit,
  ) async {
    final item = event.notification;
    await _repository.acknowledge(item.id);
    emit(
      state.copyWith(
        items: _replaced(item.copyWith(acknowledgedAt: DateTime.now().toUtc())),
      ),
    );
  }

  Future<void> _onAllRead(
    NotificationsAllRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final now = DateTime.now().toUtc();
    final previous = state;
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            item.isRead ? item : item.copyWith(readAt: now),
        ],
        unread: 0,
      ),
    );
    try {
      await _repository.markAllRead();
    } on AppFailure catch (failure) {
      emit(previous.copyWith(failure: failure));
    }
  }

  Future<void> _onHidden(
    NotificationHidden event,
    Emitter<NotificationsState> emit,
  ) async {
    final item = event.notification;
    final previous = state;
    emit(
      state.copyWith(
        items: [
          for (final other in state.items)
            if (other.id != item.id) other,
        ],
        unread: item.isRead
            ? state.unread
            : (state.unread - 1).clamp(0, state.unread),
      ),
    );
    try {
      await _repository.hide(item.id);
    } on AppFailure catch (failure) {
      emit(previous.copyWith(failure: failure));
    }
  }

  Future<void> _onReadHidden(
    NotificationsReadHidden event,
    Emitter<NotificationsState> emit,
  ) async {
    final previous = state;
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            if (!item.isRead) item,
        ],
      ),
    );
    try {
      await _repository.hideRead();
      await _loadFirstPage(emit);
    } on AppFailure catch (failure) {
      emit(previous.copyWith(failure: failure));
    }
  }

  Future<void> _onFiltered(
    NotificationsFiltered event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.filtered(group: event.group, unreadOnly: event.unreadOnly));
    await _loadFirstPage(emit);
  }

  void _onStreamEvent(
    _StreamEventArrived event,
    Emitter<NotificationsState> emit,
  ) {
    switch (event.event) {
      case NotificationReceived(:final notification):
        emit(
          state.copyWith(
            // قائمة مفلترة بمجموعة: الجديد يدخلها مع أول تحديث
            items: state.group == null
                ? [notification, ...state.items]
                : state.items,
            unread: state.unread + 1,
          ),
        );
      case NotificationsSynced(:final unread):
        if (unread != null) emit(state.copyWith(unread: unread));
    }
  }

  List<AppNotification> _replaced(AppNotification updated) => [
    for (final item in state.items) item.id == updated.id ? updated : item,
  ];

  @override
  Future<void> close() async {
    await _disconnect();
    return super.close();
  }
}
