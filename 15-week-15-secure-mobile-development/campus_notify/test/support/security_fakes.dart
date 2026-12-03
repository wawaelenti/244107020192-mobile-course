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

class FakeTokenStore implements TokenStore {
  FakeTokenStore({this.access, this.refresh});
  String? access;
  String? refresh;
  int accessReads = 0;
  int clears = 0;
  int saves = 0;
  bool failReadAccess = false;
  bool failReadRefresh = false;
  bool failSave = false;
  bool failClear = false;
  @override
  Future<String?> readAccess() async {
    accessReads++;
    if (failReadAccess) throw StateError('SYNTHETIC_STORAGE_ERROR');
    return access;
  }

  @override
  Future<String?> readRefresh() async {
    if (failReadRefresh) throw StateError('SYNTHETIC_STORAGE_ERROR');
    return refresh;
  }

  @override
  Future<void> save({required String access, required String refresh}) async {
    saves++;
    if (failSave) throw StateError('SYNTHETIC_STORAGE_ERROR');
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (failClear) throw StateError('SYNTHETIC_STORAGE_ERROR');
    access = null;
    refresh = null;
  }
}

// Compatibility name for existing Week 15 fixtures; no platform implementation.
typedef MemorySession = FakeTokenStore;
