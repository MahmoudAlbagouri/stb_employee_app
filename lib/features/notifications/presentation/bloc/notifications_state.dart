part of 'notifications_bloc.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.items = const [],
    this.unread = 0,
    this.page = 1,
    this.totalPages = 1,
    this.isLoaded = false,
    this.isLoadingMore = false,
    this.failure,
    this.group,
    this.unreadOnly = false,
  });

  final List<AppNotification> items;
  final int unread;
  final int page;
  final int totalPages;
  final bool isLoaded;
  final bool isLoadingMore;
  final AppFailure? failure;

  /// الفلتر المعروض؛ `null` = كل المجموعات
  final String? group;
  final bool unreadOnly;

  bool get hasMore => page < totalPages;

  NotificationsState copyWith({
    List<AppNotification>? items,
    int? unread,
    int? page,
    int? totalPages,
    bool? isLoaded,
    bool? isLoadingMore,
    AppFailure? failure,
    bool clearFailure = false,
  }) => NotificationsState(
    items: items ?? this.items,
    unread: unread ?? this.unread,
    page: page ?? this.page,
    totalPages: totalPages ?? this.totalPages,
    isLoaded: isLoaded ?? this.isLoaded,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    failure: clearFailure ? null : failure ?? this.failure,
    group: group,
    unreadOnly: unreadOnly,
  );

  /// فلتر جديد يبدأ قائمته من أولها، والعدّاد كما هو.
  NotificationsState filtered({String? group, required bool unreadOnly}) =>
      NotificationsState(unread: unread, group: group, unreadOnly: unreadOnly);

  @override
  List<Object?> get props => [
    items,
    unread,
    page,
    totalPages,
    isLoaded,
    isLoadingMore,
    failure,
    group,
    unreadOnly,
  ];
}
