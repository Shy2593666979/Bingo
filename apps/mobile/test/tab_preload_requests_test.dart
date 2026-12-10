import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bingo/core/config/app_config.dart';
import 'package:bingo/features/chat/data/chat_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late HttpApiGateway gateway;
  late Completer<void> release;
  final requests = <String>[];

  setUp(() async {
    requests.clear();
    release = Completer<void>();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    gateway = HttpApiGateway(
        config: AppConfig(
            apiBaseUri: Uri.parse('http://127.0.0.1:${server.port}')));
    server.listen((request) async {
      requests
          .add('${request.uri.path}|${request.headers.value('authorization')}');
      await request.drain<void>();
      await release.future;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'code': 0, 'data': []}));
      await request.response.close();
    });
  });
  tearDown(() async {
    if (!release.isCompleted) release.complete();
    gateway.close();
    await server.close(force: true);
  });

  test('parallel tab loads share requests and later refreshes still fetch',
      () async {
    gateway.accessToken = 'alice';
    final loads = Future.wait<Object>([
      gateway.listRoles(),
      gateway.listGroups(),
      gateway.listRoles(),
      gateway.listGroups(),
    ]);
    release.complete();
    await loads;
    expect(requests.length, 2);
    await Future.wait<Object>([gateway.listRoles(), gateway.listGroups()]);
    expect(requests.length, 4);
  });

  test('an account change never reuses another accounts pending lists',
      () async {
    gateway.accessToken = 'alice';
    final alice =
        Future.wait<Object>([gateway.listRoles(), gateway.listGroups()]);
    // Let HttpClient create the authenticated requests before switching accounts.
    await Future<void>(() async {
      while (requests.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }).timeout(const Duration(seconds: 3));
    gateway.accessToken = 'bob';
    final bob =
        Future.wait<Object>([gateway.listRoles(), gateway.listGroups()]);
    release.complete();
    await Future.wait([alice, bob]);
    expect(requests.where((r) => r.endsWith('Bearer alice')).length, 2);
    expect(requests.where((r) => r.endsWith('Bearer bob')).length, 2);
  });
}
