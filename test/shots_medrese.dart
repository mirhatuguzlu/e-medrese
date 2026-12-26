import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/feed.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/announcements/announcements_page.dart';
import 'package:e_medrese/presentation/features/chat/chat_page.dart';
import 'package:e_medrese/presentation/features/chat/chats_page.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_page.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_part_page.dart';
import 'package:e_medrese/presentation/features/home/home_page.dart';
import 'package:e_medrese/presentation/features/homework/homework_page.dart';
import 'package:e_medrese/presentation/features/homework/homework_review_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:e_medrese/presentation/features/homework/new_homework_page.dart';
import 'package:e_medrese/presentation/features/medrese/invite_code_page.dart';
import 'package:e_medrese/presentation/features/medrese/join_medrese_page.dart';
import 'package:e_medrese/presentation/features/posts/post_page.dart';
import 'package:e_medrese/presentation/features/posts/posts_page.dart';
import 'package:e_medrese/presentation/features/report/report_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

const _student = Medrese(
  id: 'm1',
  name: 'Süleymaniye',
  description: '',
  inviteCode: 'AB12CD34',
  myRole: MemberRole.student,
);

Member _m(String id, String name, MemberRole role) =>
    Member(userId: id, name: name, role: role, joinedAt: DateTime(2026));

final _members = [
  _m('u2', 'Mehmet Yıldız', MemberRole.owner),
  _m('u5', 'Ayşe Hoca', MemberRole.teacher),
  _m('u1', 'Ali Veli', MemberRole.student),
  _m('u3', 'Hasan Çelik', MemberRole.student),
  _m('u4', 'Zeynep Şahin', MemberRole.student),
];

Homework _h(
  String id,
  String title,
  HomeworkKind kind, {
  DateTime? due,
  List<HomeworkSubmission> s = const [],
  String body = '',
}) => Homework(
  id: id,
  kind: kind,
  title: title,
  body: body,
  createdAt: DateTime(2026, 12, 20),
  dueOn: due,
  submissions: s,
);

HomeworkSubmission _s(String id, HomeworkState state, [String note = '']) =>
    HomeworkSubmission(studentId: id, state: state, feedback: note);

final _duha = _h(
  '1',
  'Duhâ suresini ezberle',
  HomeworkKind.ezber,
  due: DateTime(2026, 12, 27),
  body:
      'Önce üç kere yüzünden oku, sonra ayet ayet ezberle. Derste birlikte '
      'dinleyeceğiz.',
  s: [
    _s('u3', HomeworkState.submitted),
    _s('u4', HomeworkState.approved, 'Tecvidin çok güzel olmuş.'),
  ],
);

final _homeworks = [
  _duha,
  _h(
    '2',
    'Siyerden hicret bölümünü oku',
    HomeworkKind.okuma,
    due: DateTime(2026, 12, 23),
    s: [_s('u1', HomeworkState.waiting, 'Son iki sayfayı da oku.')],
  ),
  _h(
    '3',
    'Elif-ba harflerini yaz',
    HomeworkKind.yazi,
    due: DateTime(2026, 12, 22),
  ),
  _h(
    '4',
    'Abdestin farzlarını anlat',
    HomeworkKind.diger,
    s: [_s('u1', HomeworkState.submitted)],
  ),
  _h(
    '5',
    'İhlas, Felak ve Nas sureleri',
    HomeworkKind.ezber,
    s: [_s('u1', HomeworkState.approved, 'Maşallah, tertemiz okudun.')],
  ),
];

final _hatim = Hatim(
  id: 'k1',
  title: 'Aralık hatmi',
  createdAt: DateTime(2026, 12),
);

FakeHatimRepository _hatims() {
  final f = FakeHatimRepository()
    ..hatimList.addAll([
      _hatim,
      Hatim(
        id: 'k0',
        title: 'Kasım hatmi',
        createdAt: DateTime(2026, 11),
        finishedAt: DateTime(2026, 11, 27),
      ),
    ]);
  for (var i = 0; i < 21; i++) {
    f.partList[i] = HatimPart(
      part: i + 1,
      taken: true,
      done: i < 12,
      mine: i == 4 || i == 14,
      reader: 'Hasan Çelik',
    );
  }
  return f;
}

FakeChatRepository _chats() {
  ChatMessage msg(String id, String who, String body, int day, int h, int m) =>
      ChatMessage(
        id: id,
        senderId: who,
        body: body,
        createdAt: DateTime(2026, 12, day, h, m),
      );
  return FakeChatRepository()
    ..chatList.addAll([
      Chat(
        id: 'c1',
        otherId: 'u2',
        otherName: 'Mehmet Yıldız',
        lastBody: 'Yarın ikindiden sonra birlikte bakalım inşallah.',
        lastAt: DateTime(2026, 12, 26, 9, 41),
        lastMine: false,
        unread: 2,
      ),
      Chat(
        id: 'c2',
        otherId: 'u5',
        otherName: 'Ayşe Hoca',
        lastBody: 'Allah razı olsun hocam.',
        lastAt: DateTime(2026, 12, 22, 20),
        lastMine: true,
        unread: 0,
      ),
    ])
    ..messageList.addAll([
      msg(
        '5',
        'u2',
        'Yarın ikindiden sonra birlikte bakalım inşallah.',
        26,
        9,
        41,
      ),
      msg('4', 'u2', 'Aleyküm selam Ali, çok sevindim.', 26, 9, 40),
      msg(
        '3',
        'u1',
        'Hocam, Duhâ suresini ezberledim ama son iki ayette '
            'takılıyorum. Nasıl çalışayım?',
        26,
        9,
        12,
      ),
      msg('2', 'u1', 'Selamün aleyküm hocam.', 26, 9, 11),
      msg('1', 'u2', 'Ali, ders notlarını paylaştım.', 25, 18, 5),
    ]);
}

final _posts = [
  Post(
    id: 'p1',
    body:
        'Bugünkü dersin özetini ekledim. Kaçıran arkadaşlar buradan '
        'bakabilir.',
    authorId: 'u2',
    authorName: 'Mehmet Yıldız',
    createdAt: DateTime(2026, 12, 25, 18, 5),
    edited: true,
    commentCount: 2,
    files: const [
      PostFile(
        id: 'f1',
        position: 1,
        kind: PostFileKind.pdf,
        name: 'siyer-ders-notu.pdf',
        path: 'm1/x.pdf',
        size: 1300000,
      ),
    ],
  ),
  Post(
    id: 'p2',
    body: 'Cuma günü sabah namazında buluşalım mı?',
    authorId: 'u3',
    authorName: 'Hasan Çelik',
    createdAt: DateTime(2026, 12, 24, 21),
    edited: false,
    commentCount: 0,
  ),
];

FakeFeedRepository _feed() => FakeFeedRepository()
  ..postList.addAll(_posts)
  ..announcementList.addAll([
    Announcement(
      id: 'a1',
      title: 'Salı dersi bir saat erken',
      body:
          'Bu hafta salı dersimiz akşam namazından hemen sonra. Defterini '
          'getirmeyi unutma.',
      authorId: 'u2',
      authorName: 'Mehmet Yıldız',
      createdAt: DateTime(2026, 12, 25, 12),
      edited: true,
    ),
    Announcement(
      id: 'a2',
      title: 'Regaib gecesi programı',
      body: '',
      authorId: 'u1',
      authorName: 'Ali Veli',
      createdAt: DateTime(2026, 12, 21, 15),
      edited: false,
    ),
  ])
  ..commentList.addAll([
    Comment(
      id: 'c1',
      body: 'Allah razı olsun hocam, çok işime yaradı.',
      authorId: 'u1',
      authorName: 'Ali Veli',
      createdAt: DateTime(2026, 12, 25, 19),
    ),
    Comment(
      id: 'c2',
      body: 'İkinci sayfadaki hadisin kaynağı neydi?',
      authorId: 'u4',
      authorName: 'Zeynep Şahin',
      createdAt: DateTime(2026, 12, 25, 20),
    ),
  ]);

void main() {
  final pages = <String, Widget>{
    'odevler': const HomeworksPage(medrese: _student),
    'odevler_hoca': const HomeworksPage(medrese: testMedrese),
    'odev': HomeworkPage(medrese: _student, homework: _duha),
    'odev_not': HomeworkPage(medrese: _student, homework: _homeworks[1]),
    'odev_hoca': HomeworkPage(medrese: testMedrese, homework: _duha),
    'odev_bak': HomeworkReviewPage(
      medrese: testMedrese,
      homework: _duha,
      student: _members[3],
    ),
    'odev_ver': const NewHomeworkPage(medrese: testMedrese),
    'hatim': const HatimPage(medrese: _student),
    'cuz': HatimPartPage(medrese: _student, hatim: _hatim, part: 15),
    'mesajlar': const ChatsPage(medrese: _student),
    'sohbet': const ChatPage(
      medrese: _student,
      otherId: 'u2',
      otherName: 'Mehmet Yıldız',
    ),
    'duyurular': const AnnouncementsPage(medrese: testMedrese),
    'paylasimlar': const PostsPage(medrese: _student),
    'paylasim': PostPage(medrese: _student, post: _posts.first),
    'sikayet': const ReportPage(postId: 'p1'),
    'davet': const InviteCodePage(medrese: testMedrese),
    'katil': const JoinMedresePage(),
    'medreselerim': const HomePage(),
  };

  Future<void> all(
    WidgetTester tester,
    String suffix, {
    bool dark = false,
    Size size = const Size(392, 850),
    double textScale = 1,
  }) async {
    for (final e in pages.entries) {
      await shot(
        tester,
        'm_${e.key}$suffix',
        e.value,
        dark: dark,
        size: size,
        textScale: textScale,
        overrides: [
          ...pushOverrides(
            homework: FakeHomeworkRepository()..homeworkList.addAll(_homeworks),
            hatim: _hatims(),
            chat: _chats(),
          ),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
          feedRepositoryProvider.overrideWithValue(_feed()),
          medreseRepositoryProvider.overrideWithValue(
            FakeMedreseRepository()
              ..memberList.addAll(_members)
              ..medreses.addAll([
                testMedrese,
                const Medrese(
                  id: 'm2',
                  name: 'Fatih Kız Medresesi',
                  description: '',
                  inviteCode: 'X',
                  myRole: MemberRole.student,
                ),
              ]),
          ),
          todayProvider.overrideWithValue(DateTime.utc(2026, 12, 26)),
        ],
      );
    }
  }

  testWidgets('açık', (tester) => all(tester, ''));
  testWidgets('koyu', (tester) => all(tester, '_koyu', dark: true));
  testWidgets(
    'küçük ekran, büyük yazı',
    (tester) =>
        all(tester, '_kucuk', size: const Size(360, 740), textScale: 1.3),
  );
  testWidgets('boş haller', (tester) async {
    final o = [
      ...pushOverrides(),
      sessionProvider.overrideWith((ref) => Stream.value(testSession)),
      medreseRepositoryProvider.overrideWithValue(FakeMedreseRepository()),
    ];
    await shot(
      tester,
      'm_bos_hatim',
      const HatimPage(medrese: testMedrese),
      overrides: o,
    );
    await shot(
      tester,
      'm_bos_medrese',
      const HomePage(),
      overrides: o,
      size: const Size(360, 740),
      textScale: 1.3,
    );
  });
}
