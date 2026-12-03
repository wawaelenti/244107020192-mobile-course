import 'dart:typed_data';

import 'package:campus_notify/data/token_store.dart';
import 'package:dio/dio.dart';

class CallbackAdapter implements HttpClientAdapter {
  CallbackAdapter(this.respond);
  final Future<ResponseBody> Function(RequestOptions) respond;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) => respond(options);
  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(String body, int status) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

class MemorySession extends TokenStore {
  MemorySession({this.access, this.refresh});
  String? access;
  String? refresh;
  int accessReads = 0;
  @override
  Future<String?> readAccess() async {
    accessReads++;
    return access;
  }

  @override
  Future<String?> readRefresh() async => refresh;
  @override
  Future<void> save({required String access, required String refresh}) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}
