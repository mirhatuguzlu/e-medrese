import 'dart:io';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  SupabaseClient client(int port) => SupabaseClient(
    'http://127.0.0.1:$port',
    'anahtar',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  test('cevapsız kalan istek 4 saniyede bırakılır', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    // İstekleri alır, hiç cevaplamaz.
    final requests = server.listen((_) {});
    final c = client(server.port);
    final repo = LiveRepository(c);
    final results = await Future.wait([
      repo.answer('g1', 1, 'a'),
      repo.view('g1'),
    ]).timeout(const Duration(seconds: 6));
    for (final r in results) {
      expect((r as Err<dynamic, AppFailure>).error, isA<TimeoutFailure>());
    }
    await requests.cancel();
    await server.close(force: true);
    await c.dispose();
  });

  test('bağlantı hatası Türkçe yazılır', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    final c = client(port);
    final result = await LiveRepository(c).answer('g1', 1, 'a');
    expect((result as Err<void, AppFailure>).error, isA<ConnectionFailure>());
    await c.dispose();
  });
}
