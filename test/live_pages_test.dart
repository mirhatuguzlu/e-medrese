import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/discover/discover_page.dart';
import 'package:e_medrese/presentation/features/live/live_consent_page.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:e_medrese/presentation/features/live/live_join_page.dart';
import 'package:e_medrese/presentation/features/live/live_setup_page.dart';
import 'package:e_medrese/presentation/features/live/meydan_page.dart';
import 'package:e_medrese/presentation/features/settings/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Medrese _medrese(String id, String name, MemberRole role) =>
    Medrese(id: id, name: name, description: '', inviteCode: 'X', myRole: role);

void main() {
  late FakeLiveRepository repo;

  setUp(() {
    // Önceki testin yarım kalan metin yüklemesi bu testi bekletmesin.
    rootBundle.clear();
    repo = FakeLiveRepository(liveView(LiveKind.yarisma, LivePhase.lobby));
  });

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    List<Medrese>? medreses,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pushOverrides(),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
          liveRepositoryProvider.overrideWithValue(repo),
          myMedresesProvider.overrideWith(
            (ref) => Ok(medreses ?? const [testMedrese]),
          ),
        ],
        child: MaterialApp(key: UniqueKey(), home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Oyun sayfasında hiç durmayan hareketler var; beklenmez, kapatılır.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> shut(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('Keşfet’ten Meydan, Ayarlar’dan rıza açılır', (tester) async {
    await pump(tester, const DiscoverPage());
    await tester.tap(find.text('Meydan'));
    await tester.pumpAndSettle();
    expect(find.byType(MeydanPage), findsOneWidget);
    await pump(tester, const SettingsPage());
    await tester.scrollUntilVisible(find.text('Canlı oyun rızası'), 200);
    await tester.tap(find.text('Canlı oyun rızası'));
    await tester.pumpAndSettle();
    expect(find.byType(LiveConsentPage), findsOneWidget);
  });

  testWidgets('öğrenci yalnız kodla katılır', (tester) async {
    await pump(
      tester,
      const MeydanPage(),
      medreses: [_medrese('m1', 'A', MemberRole.student)],
    );
    expect(find.text('Kodla katıl'), findsOneWidget);
    expect(find.text('Casus'), findsNothing);
    expect(find.text('Oyuna dön'), findsNothing);
  });

  testWidgets('hoca üç oyunu görür, açık oyununa döner', (tester) async {
    repo.myGame = 'g1';
    await pump(tester, const MeydanPage());
    for (final k in LiveKind.values) {
      expect(find.text(k.label), findsOneWidget);
    }
    await tester.tap(find.text('Oyuna dön'));
    await settle(tester);
    expect(tester.widget<LiveGamePage>(find.byType(LiveGamePage)).gameId, 'g1');
    await shut(tester);
  });

  testWidgets('kod 5 karakter olunca katılır', (tester) async {
    await pump(tester, const LiveJoinPage());
    await tester.enterText(find.byType(TextField), 'k7rm');
    expect(repo.calls, isEmpty);
    await tester.enterText(find.byType(TextField), 'k7 rmp');
    await settle(tester);
    expect(repo.calls, contains('join K7RMP'));
    expect(find.byType(LiveGamePage), findsOneWidget);
    await shut(tester);
  });

  testWidgets('yanlış kodun hatası alanın altında yazar', (tester) async {
    repo.joinError = const NotFoundFailure('Bu kodla açık oyun yok.');
    await pump(tester, const LiveJoinPage());
    await tester.enterText(find.byType(TextField), 'AAAAA');
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.errorText, 'Bu kodla açık oyun yok.');
    await tester.enterText(find.byType(TextField), 'AAAA');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration!.errorText,
      isNull,
    );
  });

  testWidgets('rıza istenirse verilir ve aynı kodla girilir', (tester) async {
    repo.joinError = const ValidationFailure('rıza', field: 'consent');
    await pump(tester, const LiveJoinPage());
    await tester.enterText(find.byType(TextField), 'K7RMP');
    await tester.pumpAndSettle();
    expect(find.byType(LiveConsentPage), findsOneWidget);
    repo.joinError = null;
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Rıza ver'));
    await settle(tester);
    expect(repo.calls.take(3), ['join K7RMP', 'give', 'join K7RMP']);
    expect(find.byType(LiveGamePage), findsOneWidget);
    await shut(tester);
  });

  testWidgets('yarışma kurulur', (tester) async {
    await pump(tester, const LiveSetupPage(kind: LiveKind.yarisma));
    for (final t in ['15', '30 sn', 'Ben de oynuyorum']) {
      await tester.tap(find.text(t));
      await tester.pump();
    }
    await tester.tap(find.text('Oyunu aç'));
    await settle(tester);
    expect(repo.calls.first, 'create m1 yarisma plays=true 30 15');
    expect(find.byType(LiveGamePage), findsOneWidget);
    await shut(tester);
  });

  testWidgets('konu seçilmeden oyun açılmaz', (tester) async {
    await pump(tester, const LiveSetupPage(kind: LiveKind.sonKandil));
    expect(find.text('Soru sayısı'), findsNothing);
    for (final t in [
      'İman',
      'İbadet',
      'Siyer',
      'Kur’an',
      'Ahlak',
      'Genel kültür',
    ]) {
      await tester.tap(find.text(t));
      await tester.pump();
    }
    final button = find.widgetWithText(FilledButton, 'Oyunu aç');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(find.text('Siyer'));
    await tester.pump();
    await tester.tap(button);
    await settle(tester);
    expect(repo.calls.first, 'create m1 son_kandil plays=false 20 20');
    await shut(tester);
  });

  testWidgets('Casus yalnız tur ve rol sorar; medrese çoksa seçilir', (
    tester,
  ) async {
    await pump(
      tester,
      const LiveSetupPage(kind: LiveKind.casus),
      medreses: [
        _medrese('m1', 'Birinci', MemberRole.teacher),
        _medrese('m2', 'İkinci', MemberRole.owner),
        _medrese('m3', 'Öğrencisi olduğum', MemberRole.student),
      ],
    );
    expect(find.text('Konular'), findsNothing);
    expect(find.text('Öğrencisi olduğum'), findsNothing);
    await tester.tap(find.text('İkinci'));
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('Oyunu aç'));
    await settle(tester);
    expect(repo.calls.first, 'create m2 casus plays=false 0 5');
    await shut(tester);
  });

  testWidgets('tek medresede medrese sorulmaz', (tester) async {
    await pump(tester, const LiveSetupPage(kind: LiveKind.casus));
    expect(find.text('Medrese'), findsNothing);
  });

  testWidgets('rıza onayla geri alınır', (tester) async {
    repo.consent = 1;
    await pump(tester, const LiveConsentPage());
    await tester.tap(find.text('Rızamı geri al ve kayıtlarımı sil'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    await tester.tap(find.text('Geri al'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['revoke']);
  });
}
