import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/chat/chat_page.dart';
import 'package:e_medrese/presentation/features/chat/new_chat_page.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _asStudent = Medrese(
  id: 'm1',
  name: 'Süleymaniye',
  description: '',
  inviteCode: 'AB12CD34',
  myRole: MemberRole.student,
);

final _today = DateTime.utc(2026, 12, 26);

Homework _homework(
  String id, {
  DateTime? due,
  HomeworkState? state,
  String student = 'u1',
}) => Homework(
  id: id,
  kind: HomeworkKind.ezber,
  title: 'Ödev $id',
  body: '',
  createdAt: DateTime(2026, 12, 20),
  dueOn: due,
  submissions: [
    if (state != null) HomeworkSubmission(studentId: student, state: state),
  ],
);

Member _member(String id, String name, MemberRole role) =>
    Member(userId: id, name: name, role: role, joinedAt: DateTime(2026));

class _FailingChat extends FakeChatRepository {
  bool fails = true;

  @override
  Future<Result<void, AppFailure>> send(String chatId, String body) async =>
      fails
      ? const Err(NetworkFailure('Bağlantı yok.'))
      : super.send(chatId, body);
}

void main() {
  late FakeHomeworkRepository homework;
  late FakeHatimRepository hatim;
  late FakeMedreseRepository medreses;

  setUp(() {
    homework = FakeHomeworkRepository();
    hatim = FakeHatimRepository();
    medreses = FakeMedreseRepository();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    FakeChatRepository? chat,
    FakeConsentRepository? consent,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pushOverrides(
            homework: homework,
            hatim: hatim,
            chat: chat,
            consent: consent,
          ),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
          medreseRepositoryProvider.overrideWithValue(medreses),
          todayProvider.overrideWithValue(_today),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('öğrencinin ödevleri: yakın son gün başta, günü olmayan sonda', () {
    final groups = studentGroups([
      _homework('a'),
      _homework('b', due: DateTime(2026, 12, 30)),
      _homework('c', state: HomeworkState.approved),
      _homework('d', due: DateTime(2026, 12, 24)),
      _homework('e', state: HomeworkState.submitted),
    ], 'u1');
    expect(
      [for (final g in groups) g.$2.map((h) => h.id).join()],
      ['dba', 'e', 'c'],
    );
  });

  test('son gün sözleri yerel tarihle doğru', () {
    expect(dueLabel(DateTime(2026, 12, 26), _today), 'Son gün bugün');
    expect(dueLabel(DateTime(2026, 12, 27), _today), 'Son gün yarın');
    expect(
      dueLabel(DateTime(2026, 12, 25), _today),
      'Günü geçti, hâlâ yapabilirsin',
    );
    expect(dueLabel(DateTime(2026, 12, 28), _today), 'Son gün 28.12 Pazartesi');
    expect(dueLabel(null, _today), 'Son günü yok');
  });

  test('hatim cümlesi ve sayı ekleri', () {
    expect(
      [1, 2, 3, 6, 9, 10, 12, 20, 24, 29].map(countOf).join(' '),
      "1'i 2'si 3'ü 6'sı 9'u 10'u 12'si 20'si 24'ü 29'u",
    );
    List<HatimPart> parts(int done, int taken) => [
      for (var i = 1; i <= 30; i++)
        HatimPart(
          part: i,
          taken: i <= done + taken,
          done: i <= done,
          mine: false,
        ),
    ];
    expect(
      hatimSentence(parts(12, 9)),
      "30 cüzden 12'si okundu, 9 cüz seni bekliyor.",
    );
    expect(
      hatimSentence(parts(0, 0)),
      'Hatim yeni başladı, 30 cüz seni bekliyor.',
    );
    expect(
      hatimSentence(parts(28, 2)),
      "30 cüzden 28'i okundu, kalan 2 cüz okunuyor.",
    );
    expect(
      hatimSentence(parts(30, 0)),
      '30 cüzün hepsi okundu. Allah kabul etsin.',
    );
  });

  testWidgets('öğrenci ödevini yapar, hocaya geçer', (tester) async {
    homework.homeworkList.add(_homework('h1', due: DateTime(2026, 12, 26)));
    await pump(tester, const HomeworksPage(medrese: _asStudent));
    expect(find.text('Seni bekleyenler'), findsOneWidget);
    await tester.tap(find.text('Ödev h1'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yaptım'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Eline sağlık'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(homework.calls, ['submit h1']);
    expect(find.text('Yaptım'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Hocan bakacak'), findsOneWidget);
  });

  testWidgets('rıza yoksa ödev gönderilemez', (tester) async {
    homework.homeworkList.add(_homework('h1'));
    await pump(
      tester,
      const HomeworksPage(medrese: _asStudent),
      consent: FakeConsentRepository(given: false),
    );
    await tester.tap(find.text('Ödev h1'));
    await tester.pumpAndSettle();
    expect(find.text('Yaptım'), findsNothing);
    expect(find.text('Rıza sayfasını aç'), findsOneWidget);
  });

  testWidgets('hoca notsuz geri gönderemez, sonra onaylar', (tester) async {
    medreses.memberList.addAll([
      _member('u2', 'Bekleyen Ali', MemberRole.student),
      _member('u3', 'Yapan Veli', MemberRole.student),
    ]);
    homework.homeworkList.add(
      _homework('h1', state: HomeworkState.submitted, student: 'u3'),
    );
    await pump(tester, const HomeworksPage(medrese: testMedrese));
    await tester.tap(find.text('Ödev h1'));
    await tester.pumpAndSettle();
    // Bakılacak olan başta.
    expect(
      tester.getTopLeft(find.text('Yapan Veli')).dy,
      lessThan(tester.getTopLeft(find.text('Bekleyen Ali')).dy),
    );

    await tester.tap(find.text('Yapan Veli'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Notumla geri gönder'));
    await tester.tap(find.text('Notumla geri gönder'));
    await tester.pumpAndSettle();
    expect(homework.calls, isEmpty);

    await tester.tap(find.text('Onayla'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Rütbene işlendi'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(homework.calls, ['review h1 u3 true ']);
    // Kutlamadan sonra ödevin sayfasına dönülür.
    expect(find.text('Tamamladı'), findsOneWidget);
  });

  testWidgets('cüz alınır, okunur; son cüzde hatim tamamlanır', (tester) async {
    hatim.hatimList.add(
      Hatim(id: 'k1', title: 'Aralık hatmi', createdAt: DateTime(2026, 12)),
    );
    for (var i = 1; i < 30; i++) {
      hatim.partList[i] = HatimPart(
        part: i + 1,
        taken: true,
        done: true,
        mine: false,
      );
    }
    await pump(tester, const HatimPage(medrese: _asStudent));
    await tester.tap(find.text('Boş'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu cüzü al'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Okudum'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Hatim tamamlandı'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(hatim.calls, ['take 1', 'complete 1']);
    expect(find.text('Okudun'), findsOneWidget);
  });

  const chatPage = ChatPage(
    medrese: testMedrese,
    otherId: 'u3',
    otherName: 'Veli',
    draft: 'Selamün aleyküm Veli',
  );

  testWidgets('taslak gönderilir; gönderilemezse yazı durur', (tester) async {
    final chat = _FailingChat();
    await pump(tester, chatPage, chat: chat);
    expect(find.text('Selamün aleyküm Veli'), findsOneWidget);

    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı yok.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Selamün aleyküm Veli',
    );

    chat.fails = false;
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    expect(chat.calls, ['open u3', 'send Selamün aleyküm Veli']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.text('Selamün aleyküm Veli'), findsOneWidget);
  });

  testWidgets('açılınca okundu sayılır; mesaj silinir ve şikayet edilir', (
    tester,
  ) async {
    final chat = FakeChatRepository()
      ..messageList.addAll([
        ChatMessage(
          id: 'x2',
          senderId: 'u1',
          body: 'Benim mesajım',
          createdAt: DateTime(2026, 12, 26, 9),
        ),
        ChatMessage(
          id: 'x1',
          senderId: 'u3',
          body: 'Onun mesajı',
          createdAt: DateTime(2026, 12, 25, 9),
        ),
      ]);
    await pump(tester, chatPage, chat: chat);
    expect(chat.calls, ['open u3', 'read chat1']);
    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('Dün'), findsOneWidget);

    await tester.tap(find.text('Benim mesajım'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('delete x2'));
    expect(find.text('Benim mesajım'), findsNothing);

    await tester.tap(find.byTooltip('Şikayet et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hakaret ya da taciz'));
    await tester.scrollUntilVisible(
      find.text('Gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();
    expect(chat.calls.last, 'report x1 insult');
  });

  testWidgets('öğrenci yalnız hocalara, hoca yalnız öğrencilere yazar', (
    tester,
  ) async {
    medreses.memberList.addAll([
      _member('u1', 'Kurucu', MemberRole.owner),
      _member('u2', 'Yardımcı', MemberRole.teacher),
      _member('u3', 'Talebe', MemberRole.student),
    ]);
    await pump(tester, const NewChatPage(medrese: testMedrese));
    expect(find.text('Talebe'), findsOneWidget);
    expect(find.text('Yardımcı'), findsNothing);

    await pump(tester, const NewChatPage(medrese: _asStudent));
    expect(find.text('Talebe'), findsNothing);
    expect(find.text('Yardımcı'), findsOneWidget);
  });
}
