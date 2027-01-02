import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeLiveRepository repo;
  late ProviderContainer container;
  late DateTime phone;

  LiveState state() => container.read(liveControllerProvider('g1'));

  Future<void> open(WidgetTester tester) async {
    // Telefonun saati sunucudan 7 dakika ileri.
    phone = DateTime.utc(2027, 1, 2, 10, 7);
    container = ProviderContainer(
      overrides: [
        liveRepositoryProvider.overrideWithValue(repo),
        liveClockProvider.overrideWithValue(() => phone),
      ],
    )..listen(liveControllerProvider('g1'), (_, _) {});
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  /// Saati ve zamanlayıcıları birlikte ilerletir.
  Future<void> pass(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 100) {
      phone = phone.add(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  List<String> advances() =>
      repo.calls.where((c) => c.startsWith('advance')).toList();

  /// `now` ilerlemezse eski yanıt sayılırdı.
  Map<String, dynamic> at(int second, [Map<String, dynamic> extra = const {}]) {
    String t(int s) =>
        DateTime.utc(2027, 1, 2, 10).add(Duration(seconds: s)).toString();
    return {'now': t(second), 'ends_at': t(second + 10), ...extra};
  }

  testWidgets('telefonun saati yanlışken sayaç sunucuya göre', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question));
    await open(tester);
    expect(state().remaining(phone), const Duration(seconds: 10));
    await pass(tester, 3000);
    expect(state().remaining(phone), const Duration(seconds: 7));
    expect(
      state().remaining(phone.add(const Duration(minutes: 1))),
      Duration.zero,
    );
    container.dispose();
  });

  testWidgets('canlı olay ve 10 saniyelik yenileme', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.lobby));
    await open(tester);
    expect(repo.views, 1);
    repo
      ..current = liveView(LiveKind.yarisma, LivePhase.countdown, at(1))
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().view!.phase, LivePhase.countdown);

    repo.current = liveView(LiveKind.yarisma, LivePhase.lobby, {
      'now': '2027-01-02T10:00:30Z',
    });
    final before = repo.views;
    await pass(tester, 9000);
    await pass(tester, 1500);
    expect(repo.views, greaterThan(before));
    expect(state().view!.phase, LivePhase.lobby);
    container.dispose();
  });

  testWidgets('geç dönen eski yanıt yenisini ezmez', (tester) async {
    repo = FakeLiveRepository(
      liveView(LiveKind.yarisma, LivePhase.reveal, at(5)),
    );
    await open(tester);
    repo
      ..current = liveView(LiveKind.yarisma, LivePhase.question, at(2))
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().view!.phase, LivePhase.reveal);
    container.dispose();
  });

  testWidgets('açıklama bitince en çok 500 ms içinde ilerletir', (
    tester,
  ) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.reveal));
    await open(tester);
    await pass(tester, 9900);
    expect(advances(), isEmpty);
    await pass(tester, 700);
    expect(advances(), ['advance 1 reveal 0']);
    container.dispose();
  });

  testWidgets('soruda 1 sn pay bekler, kaybolursa 2 sn sonra yineler', (
    tester,
  ) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question));
    await open(tester);
    await pass(tester, 10900);
    expect(advances(), isEmpty);
    await pass(tester, 700);
    expect(advances(), hasLength(1));
    await pass(tester, 2100);
    expect(advances(), hasLength(2));

    repo
      ..current = liveView(LiveKind.yarisma, LivePhase.reveal, at(14))
      ..events.add(null);
    await pass(tester, 4000);
    expect(advances(), hasLength(2), reason: 'adım değişince durur');
    container.dispose();
  });

  testWidgets('yöneten hocanın yenilemesi ilerletmeyi geciktirmez', (
    tester,
  ) async {
    repo = FakeLiveRepository(
      liveView(LiveKind.casus, LivePhase.vote, {
        'is_host': true,
        'plays': false,
      }),
    );
    await open(tester);
    await pass(tester, 4100);
    expect(repo.views, 3, reason: '2 saniyede bir');
    await pass(tester, 7500);
    expect(advances(), hasLength(1));
    await pass(tester, 2100);
    expect(advances(), hasLength(2));
    container.dispose();
  });

  testWidgets('yavaş gelen yanıt sayacı uzatmaz', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question));
    await open(tester);
    await pass(tester, 5000);
    // Sunucu 2. saniyede hazırladı, telefona 5. saniyede ulaştı.
    repo
      ..current = liveView(LiveKind.yarisma, LivePhase.question, {
        'now': '2027-01-02T10:00:02Z',
      })
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().view!.now.second, 2);
    expect(state().remaining(phone), const Duration(seconds: 5));
    container.dispose();
  });

  testWidgets('canlı yayın kapanırsa yeniden bağlanır, arada sık yenilenir', (
    tester,
  ) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.lobby));
    await open(tester);
    final old = repo.events;
    repo.events = StreamController<void>.broadcast();
    unawaited(old.close());
    await pass(tester, 2100);
    expect(repo.events.hasListener, isTrue);
    expect(repo.views, 2);
    await pass(tester, 2000);
    expect(repo.views, 3, reason: 'yayın konuşana kadar 2 saniyede bir');
    repo.events.add(null);
    await tester.pump();
    final before = repo.views;
    await pass(tester, 3000);
    expect(repo.views, before);
    container.dispose();
  });

  testWidgets('öğrenci soru sırasında sık yenilemez', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question));
    await open(tester);
    await pass(tester, 8000);
    expect(repo.views, 1);
    container.dispose();
  });

  testWidgets('bağlantı giderse son görünüm kalır, dönünce düzelir', (
    tester,
  ) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question));
    await open(tester);
    repo
      ..viewError = const UnexpectedFailure('SocketException')
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().offline, isTrue);
    expect(state().closed, isFalse);
    expect(state().view, isNotNull);
    repo.viewError = null;
    // Kopukken 2 saniyede bir denenir.
    await pass(tester, 2100);
    expect(state().offline, isFalse);
    container.dispose();
  });

  testWidgets('hoca kapatınca son görünüm kalır, istek durur', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.podium));
    await open(tester);
    repo
      ..viewError = const NotFoundFailure('yok')
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().closed, isTrue);
    expect(state().view!.phase, LivePhase.podium);
    final before = repo.views;
    await pass(tester, 12000);
    expect(repo.views, before);
    container.dispose();
  });

  testWidgets('öne gelince yenilenir', (tester) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.lobby));
    await open(tester);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(repo.views, 2);
    container.dispose();
  });

  testWidgets('cevap gitmezse seçim açılır, giderse kilitli kalır', (
    tester,
  ) async {
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.question))
      ..error = const ConnectionFailure();
    await open(tester);
    final c = container.read(liveControllerProvider('g1').notifier);
    final failed = c.answer('a');
    expect(state().sending, 'a');
    await c.answer('b');
    expect(await failed, isA<ConnectionFailure>());
    expect(state().sending, isNull);
    expect(repo.calls, ['answer 1 a'], reason: 'giderken ikinci seçim yok');

    repo.error = null;
    expect(await c.answer('a'), isNull);
    expect(state().sending, 'a', reason: 'görünüm gelene kadar kilitli');
    repo
      ..current = liveView(
        LiveKind.yarisma,
        LivePhase.question,
        at(1, {'my_choice': 'a'}),
      )
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(state().sending, isNull);
    expect(state().view!.myChoice, 'a');
    container.dispose();
  });
}
