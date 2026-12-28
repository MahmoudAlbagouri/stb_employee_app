import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:stb_core/network/api_client.dart';

typedef Handler = FutureOr<ResponseBody> Function(RequestOptions options);

/// يرد على الطلبات بلا شبكة، ويسجّل ما وصله.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final Handler handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, dynamic> envelope(Object data) => {
  'success': true,
  'message': 'ok',
  'statusCode': 200,
  'data': data,
};

/// `ApiClient` حقيقي فوق [FakeAdapter]: يختبر طبقة البيانات بلا شبكة.
ApiClient fakeApi(FakeAdapter adapter) =>
    ApiClient(Dio()..httpClientAdapter = adapter);
