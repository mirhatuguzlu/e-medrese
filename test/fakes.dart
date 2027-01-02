import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/consent_repository.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/data/repositories/hatim_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/journey_repository.dart';
import 'package:e_medrese/data/repositories/legacy_saved_courses.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/notification_repository.dart';
import 'package:e_medrese/data/repositories/profile_repository.dart';
import 'package:e_medrese/data/repositories/reward_repository.dart';
import 'package:e_medrese/data/repositories/settings_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:e_medrese/domain/entities/app_notification.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/domain/entities/feed.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/profile.dart';
import 'package:e_medrese/domain/entities/reward.dart';
import 'package:e_medrese/domain/entities/student_insight.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/domain/entities/teacher_rank.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:e_medrese/services/push_service.dart';
import 'package:e_medrese/services/update_service.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const testMedrese = Medrese(
  id: 'm1',
  name: 'Süleymaniye',
  description: '',
  inviteCode: 'AB12CD34',
  myRole: MemberRole.owner,
);

class FakeMedreseRepository implements MedreseRepository {
  final medreses = <Medrese>[];
  final memberList = <Member>[];
  final calls = <String>[];

  @override
  Future<Result<List<Member>, AppFailure>> members(String medreseId) async =>
      Ok(List.of(memberList));

  @override
  Future<Result<void, AppFailure>> addMemberByEmail({
    required String medreseId,
    required String email,
    required MemberRole role,
  }) async {
    calls.add('add $email ${role.name}');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> removeMember({
    required String medreseId,
    required String userId,
  }) async {
    calls.add('remove $userId');
    memberList.removeWhere((m) => m.userId == userId);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> changeRole({
    required String medreseId,
    required String userId,
    required MemberRole role,
  }) async {
    calls.add('role $userId ${role.name}');
    final i = memberList.indexWhere((m) => m.userId == userId);
    final m = memberList[i];
    memberList[i] = Member(
      userId: m.userId,
      name: m.name,
      role: role,
      joinedAt: m.joinedAt,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> transferOwnership({
    required String medreseId,
    required String userId,
  }) async {
    calls.add('owner $userId');
    return const Ok(null);
  }

  @override
  Future<Result<List<Medrese>, AppFailure>> myMedreses(String userId) async =>
      Ok(List.of(medreses));

  @override
  Future<Result<Medrese, AppFailure>> create({
    required String name,
    required String description,
  }) async {
    medreses.add(testMedrese);
    return const Ok(testMedrese);
  }

  @override
  Future<Result<String, AppFailure>> join(String code) async {
    if (code.trim() != 'AB12CD34') {
      return const Err(ValidationFailure('Bu kodla bir medrese bulunamadı.'));
    }
    medreses.add(testMedrese);
    return const Ok('m1');
  }
}

final testSession = Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: const User(
    id: 'u1',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '',
  ),
);

class FakeFeedRepository implements FeedRepository {
  final announcementList = <Announcement>[];
  final postList = <Post>[];
  final commentList = <Comment>[];
  final calls = <String>[];

  @override
  Future<Result<List<Announcement>, AppFailure>> announcements(
    String medreseId,
  ) async => Ok(List.of(announcementList));

  @override
  Future<Result<void, AppFailure>> createAnnouncement({
    required String medreseId,
    required String title,
    required String body,
  }) async {
    calls.add('announcement $title');
    announcementList.insert(
      0,
      Announcement(
        id: 'a${announcementList.length}',
        title: title,
        body: body,
        authorId: 'u1',
        authorName: 'Hoca',
        createdAt: DateTime(2026),
        edited: false,
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<Post>, AppFailure>> posts(String medreseId) async =>
      Ok(List.of(postList));

  @override
  Future<Result<Post?, AppFailure>> post(String id) async =>
      Ok(postList.where((p) => p.id == id).firstOrNull);

  @override
  Future<Result<void, AppFailure>> createPost({
    required String medreseId,
    required String body,
    List<PostFileDraft> files = const [],
  }) async {
    calls.add('post $body');
    for (final f in files) {
      calls.add('file ${f.name}');
    }
    postList.insert(
      0,
      Post(
        id: 'p${postList.length}',
        body: body,
        authorId: 'u1',
        authorName: 'Ali',
        createdAt: DateTime(2026),
        edited: false,
        commentCount: 0,
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> updateAnnouncement({
    required String id,
    required String title,
    required String body,
  }) async {
    calls.add('edit announcement $title');
    final i = announcementList.indexWhere((a) => a.id == id);
    final a = announcementList[i];
    announcementList[i] = Announcement(
      id: a.id,
      title: title,
      body: body,
      authorId: a.authorId,
      authorName: a.authorName,
      createdAt: a.createdAt,
      edited: true,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteAnnouncement(String id) async {
    calls.add('delete announcement $id');
    announcementList.removeWhere((a) => a.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> updatePost({
    required String id,
    required String body,
  }) async {
    calls.add('edit post $body');
    final i = postList.indexWhere((p) => p.id == id);
    postList[i] = postList[i].withBody(body);
    return const Ok(null);
  }

  @override
  String fileUrl(PostFile f) => 'https://files/${f.path}';

  @override
  Map<String, String> get fileHeaders => const {};

  @override
  Future<Result<void, AppFailure>> recordDownload(PostFile f) async {
    calls.add('download ${f.id}');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deletePost(String id) async {
    calls.add('delete post $id');
    postList.removeWhere((p) => p.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<int, AppFailure>> postCount({
    required String medreseId,
    required String userId,
  }) async => Ok(postList.where((p) => p.authorId == userId).length);

  @override
  Future<Result<List<Comment>, AppFailure>> comments(String postId) async =>
      Ok(List.of(commentList));

  @override
  Future<Result<void, AppFailure>> deleteComment(String id) async {
    calls.add('delete comment $id');
    commentList.removeWhere((c) => c.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> report({
    required ReportReason reason,
    required String note,
    String? postId,
    String? commentId,
  }) async {
    calls.add('report ${postId ?? commentId} ${reason.name} $note');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> createComment({
    required String postId,
    required String body,
  }) async {
    calls.add('comment $body');
    commentList.add(
      Comment(
        id: 'c${commentList.length}',
        body: body,
        authorId: 'u1',
        authorName: 'Ali',
        createdAt: DateTime(2026),
      ),
    );
    return const Ok(null);
  }
}

/// Migration'daki görev tanımlarının aynısı (JSON ayrıştırmasını da sınar).
final List<TaskDefinition> testTasks = [
  for (final json in [
    {
      'id': 'namaz',
      'title': 'Namaz',
      'description': 'Her vakit için işaretle.',
      'config': {
        'kind': 'checks',
        'items': ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'],
        'target': 35,
        'points': 25,
        'cap': 35,
      },
    },
    {
      'id': 'risale',
      'title': 'Risale-i Nur okuma',
      'description': 'Günde 3 sayfa.',
      'config': {
        'kind': 'pages',
        'presets': [
          {'label': 'Okudum (3 sayfa)', 'pages': 3},
        ],
        'target': 21,
        'points': 25,
        'cap': 63,
      },
    },
    {
      'id': 'ders',
      'title': 'Derse katılım',
      'description': 'Salı ve Perşembe dersleri.',
      'config': {
        'kind': 'checks',
        'items': ['Derse katıldım'],
        'weekdays': [2, 4],
        'target': 2,
        'points': 30,
        'cap': 2,
      },
    },
    {
      'id': 'cuz',
      'title': "Kur'an-ı Kerim (cüz)",
      'description': 'Haftada 1 cüz.',
      'config': {
        'kind': 'pages',
        'presets': [
          {'label': '1 cüz', 'pages': 20},
          {'label': '2 cüz', 'pages': 40},
          {'label': '3 cüz', 'pages': 60},
        ],
        'target': 20,
        'points': 20,
        'cap': 60,
      },
    },
    {
      'id': 'kitap',
      'title': 'İslami kitap okuma',
      'description': 'Günde 10 sayfa.',
      'config': {
        'kind': 'pages',
        'presets': <Map<String, dynamic>>[],
        'target': 70,
        'points': 25,
        'cap': 210,
      },
    },
    {
      'id': 'cevsen',
      'title': 'Cevşen okuma',
      'description': 'Haftada kaç kez bitirdiğini işaretle.',
      'config': {'kind': 'weekly', 'target': 1, 'points': 25, 'cap': 3},
    },
    {
      'id': 'uyum',
      'title': 'Uyum',
      'description': 'Hocanın haftalık değerlendirmesi.',
      'config': {'kind': 'teacher', 'target': 25, 'points': 25, 'cap': 25},
    },
    {
      'id': 'kurs',
      'title': 'Online kurs',
      'description': 'Hocanın verdiği kurslarda bitirdiğin her ders 5 puan.',
      'config': {'kind': 'course', 'target': 1, 'points': 5, 'cap': 10},
    },
  ])
    TaskDefinition.fromJson(json),
];

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({this.taskProgram});

  TaskProgram? taskProgram;
  final entryList = <TaskEntry>[];
  final scoreList = <WeeklyScore>[];
  final grades = <String, UyumGrade>{};
  final calls = <String>[];

  @override
  Future<Result<Map<String, UyumGrade>, AppFailure>> uyumGrades({
    required String medreseId,
    required DateTime periodStart,
  }) async => Ok(Map.of(grades));

  @override
  Future<Result<void, AppFailure>> setUyum({
    required String medreseId,
    required String studentId,
    required num points,
    required String note,
  }) async {
    calls.add('uyum $studentId $points $note');
    grades[studentId] = UyumGrade(
      studentId: studentId,
      points: points,
      note: note,
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<WeeklyScore>, AppFailure>> weeklyScores(
    String medreseId,
  ) async => Ok(List.of(scoreList));

  @override
  Future<Result<WeeklyScore, AppFailure>> openChest({
    required String medreseId,
    required DateTime periodStart,
  }) async {
    calls.add('open ${periodStart.day}');
    final i = scoreList.indexWhere((s) => s.periodStart == periodStart);
    final s = scoreList[i];
    scoreList[i] = WeeklyScore(
      studentId: s.studentId,
      studentName: s.studentName,
      periodStart: s.periodStart,
      total: s.total,
      details: s.details,
      opened: true,
      note: s.note,
    );
    return Ok(scoreList[i]);
  }

  @override
  Future<Result<List<TaskDefinition>, AppFailure>> definitions() async =>
      Ok(testTasks);

  @override
  Future<Result<TaskProgram?, AppFailure>> program(String medreseId) async =>
      Ok(taskProgram);

  @override
  Future<Result<void, AppFailure>> start(
    String medreseId,
    DateTime today,
  ) async {
    calls.add('start');
    taskProgram = TaskProgram(startDate: today, active: true);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> setPaused(
    String medreseId, {
    required bool paused,
  }) async {
    calls.add(paused ? 'pause' : 'resume');
    taskProgram = TaskProgram(
      startDate: taskProgram!.startDate,
      active: true,
      paused: paused,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> finish(String medreseId) async {
    calls.add('finish');
    taskProgram = TaskProgram(startDate: taskProgram!.startDate, active: false);
    return const Ok(null);
  }

  @override
  Future<Result<List<TaskEntry>, AppFailure>> entries({
    required String medreseId,
    required DateTime periodStart,
  }) async => Ok(List.of(entryList));

  @override
  Future<Result<void, AppFailure>> setEntry({
    required String medreseId,
    required String studentId,
    required String taskId,
    required DateTime day,
    required int item,
    required num? value,
  }) async {
    calls.add('$taskId ${day.day} $item $value');
    entryList.removeWhere(
      (e) =>
          e.studentId == studentId &&
          e.taskId == taskId &&
          e.day == day &&
          e.item == item,
    );
    if (value != null) {
      entryList.add(
        TaskEntry(
          studentId: studentId,
          taskId: taskId,
          day: day,
          item: item,
          value: value,
        ),
      );
    }
    return const Ok(null);
  }
}

class FakeNotificationRepository implements NotificationRepository {
  final list = <AppNotification>[];
  final calls = <String>[];

  @override
  Future<Result<List<AppNotification>, AppFailure>> notifications() async =>
      Ok(List.of(list));

  @override
  Future<Result<int, AppFailure>> unreadCount() async =>
      Ok(list.where((n) => !n.read).length);

  @override
  Future<Result<void, AppFailure>> markAllRead() async {
    calls.add('markAllRead');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> registerToken(String token) async =>
      const Ok(null);

  @override
  Future<Result<void, AppFailure>> deleteToken(String token) async =>
      const Ok(null);
}

class FakeConsentRepository implements ConsentRepository {
  FakeConsentRepository({this.given = true});

  bool given;
  final calls = <String>[];

  @override
  Future<Result<int, AppFailure>> taskConsentVersion() async =>
      Ok(given ? 2 : 0);

  @override
  Future<Result<void, AppFailure>> giveTaskConsent() async {
    calls.add('give');
    given = true;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> revokeTaskConsent() async {
    calls.add('revoke');
    given = false;
    return const Ok(null);
  }
}

/// Firebase'e dokunmayan push servisi.
class FakePushService implements PushService {
  final calls = <String>[];

  /// Telefondaki bildirime dokunmayı taklit eder.
  final taps = StreamController<AppNotification>.broadcast();

  @override
  Future<void> register() async => calls.add('register');

  @override
  Future<void> unregister() async => calls.add('unregister');

  @override
  Future<void> showLocal(String title, String body) async =>
      calls.add('local $title');

  @override
  Stream<void> get received => const Stream.empty();

  @override
  Stream<AppNotification> get opened => taps.stream;
}

/// Telefona hatırlatma kurmayan servis.
class FakePrayerAlertService implements PrayerAlertService {
  @override
  Future<bool> canBeExact() async => true;

  @override
  Future<void> askExact() async {}

  @override
  Future<void> sync() async {}
}

/// 2.9'un telefondaki kurs kayıtları; anahtar `<kullanıcı>:<kurs>`.
class FakeLegacySavedCourses implements LegacySavedCourses {
  final entries = <String, DateTime>{};

  @override
  Future<Map<String, DateTime>> read(String user) async => {
    for (final e in entries.entries)
      if (e.key.startsWith('$user:')) e.key.substring(user.length + 1): e.value,
  };

  @override
  Future<void> remove(String user) async =>
      entries.removeWhere((k, _) => k.startsWith('$user:'));
}

/// Ana ekranı açan testler için bildirim ve rıza sağlayıcıları.
List<Override> pushOverrides({
  FakeNotificationRepository? notifications,
  FakePushService? push,
  FakeConsentRepository? consent,
  FakeRewardRepository? rewards,
  FakeCourseRepository? courses,
  FakeLegacySavedCourses? legacy,
  FakeProfileRepository? profile,
  FakeHomeworkRepository? homework,
  FakeHatimRepository? hatim,
  FakeChatRepository? chat,
  FakeInsightRepository? insight,
  FakeTeacherRankRepository? rank,
  FakeJourneyRepository? journey,
}) => [
  // Telefondaki kayıtlara bakan test bunu prefsOverride ile değiştirir.
  sharedPreferencesProvider.overrideWithValue(FakePrefs()),
  profileRepositoryProvider.overrideWithValue(
    profile ?? FakeProfileRepository(),
  ),
  rewardRepositoryProvider.overrideWithValue(rewards ?? FakeRewardRepository()),
  courseRepositoryProvider.overrideWithValue(courses ?? FakeCourseRepository()),
  legacySavedCoursesProvider.overrideWithValue(
    legacy ?? FakeLegacySavedCourses(),
  ),
  // Testler GitHub'a sürüm sormasın.
  updateRequiredProvider.overrideWith((ref) async => false),
  consentRepositoryProvider.overrideWithValue(
    consent ?? FakeConsentRepository(),
  ),
  pushServiceProvider.overrideWithValue(push ?? FakePushService()),
  prayerAlertServiceProvider.overrideWithValue(FakePrayerAlertService()),
  homeworkRepositoryProvider.overrideWithValue(
    homework ?? FakeHomeworkRepository(),
  ),
  hatimRepositoryProvider.overrideWithValue(hatim ?? FakeHatimRepository()),
  chatRepositoryProvider.overrideWithValue(chat ?? FakeChatRepository()),
  insightRepositoryProvider.overrideWithValue(
    insight ?? FakeInsightRepository(),
  ),
  teacherRankRepositoryProvider.overrideWithValue(
    rank ?? FakeTeacherRankRepository(),
  ),
  journeyRepositoryProvider.overrideWithValue(
    journey ?? FakeJourneyRepository(),
  ),
  notificationRepositoryProvider.overrideWithValue(
    notifications ?? FakeNotificationRepository(),
  ),
];

class FakeRewardRepository implements RewardRepository {
  final rewardList = <Reward>[];
  final claimList = <RewardClaim>[];
  RewardGoal? myGoal;

  @override
  Future<Result<List<RewardClaim>, AppFailure>> claims(
    String medreseId,
  ) async => Ok(List.of(claimList));

  @override
  Future<Result<void, AppFailure>> requestReward(String rewardId) async {
    final r = rewardList.firstWhere((r) => r.id == rewardId);
    claimList.add(
      RewardClaim(
        id: 'c${claimList.length + 1}',
        rewardId: r.id,
        studentId: 'u1',
        studentName: 'Ali',
        title: r.title,
        points: r.points,
        requestedAt: DateTime(2026, 11, 4),
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deliver(String claimId) async {
    final i = claimList.indexWhere((c) => c.id == claimId);
    final c = claimList[i];
    claimList[i] = RewardClaim(
      id: c.id,
      rewardId: c.rewardId,
      studentId: c.studentId,
      studentName: c.studentName,
      title: c.title,
      points: c.points,
      requestedAt: c.requestedAt,
      deliveredAt: DateTime(2026, 11, 5),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> reject(String claimId, String reason) async {
    final i = claimList.indexWhere((c) => c.id == claimId);
    final c = claimList[i];
    claimList[i] = RewardClaim(
      id: c.id,
      rewardId: c.rewardId,
      studentId: c.studentId,
      studentName: c.studentName,
      title: c.title,
      points: c.points,
      requestedAt: c.requestedAt,
      rejectedAt: DateTime(2026, 11, 5),
      rejectReason: reason.trim(),
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<Reward>, AppFailure>> rewards(String medreseId) async =>
      Ok(List.of(rewardList));

  @override
  Future<Result<void, AppFailure>> addReward({
    required String medreseId,
    required String title,
    required String description,
    required num points,
  }) async {
    rewardList.add(
      Reward(
        id: 'r${rewardList.length + 1}',
        title: title,
        description: description,
        points: points,
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteReward(String id) async {
    rewardList.removeWhere((r) => r.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<RewardGoal?, AppFailure>> goal(String medreseId) async =>
      Ok(myGoal);

  @override
  Future<Result<void, AppFailure>> setGoal({
    required String medreseId,
    required String rewardId,
    required DateTime deadline,
  }) async {
    myGoal = RewardGoal(rewardId: rewardId, deadline: deadline);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> clearGoal(String medreseId) async {
    myGoal = null;
    return const Ok(null);
  }
}

class FakeCourseRepository implements CourseRepository {
  FakeCourseRepository({this.consent = true});

  final courseList = <Course>[];
  final progressMap = <String, LessonProgress>{};
  bool consent;
  final calls = <String>[];

  @override
  Future<Result<List<Course>, AppFailure>> courses() async =>
      Ok(List.of(courseList));

  @override
  Future<Result<Map<String, LessonProgress>, AppFailure>> progress() async =>
      Ok(Map.of(progressMap));

  @override
  Future<Result<bool, AppFailure>> saveProgress({
    required String lessonId,
    required int positionSeconds,
    required int watchedSeconds,
    required bool completed,
  }) async {
    calls.add('save $lessonId $positionSeconds $watchedSeconds $completed');
    return Ok(completed);
  }

  final assignmentList = <CourseAssignment>[];
  final studentProgress = <StudentCourseProgress>[];
  final noteList = <LessonNote>[];

  @override
  Future<Result<List<CourseAssignment>, AppFailure>> assignments() async =>
      Ok(List.of(assignmentList));

  @override
  Future<Result<void, AppFailure>> assign({
    required String medreseId,
    required String courseId,
    required DateTime? dueOn,
  }) async {
    calls.add('assign $medreseId $courseId $dueOn');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> unassign({
    required String medreseId,
    required String courseId,
  }) async {
    calls.add('unassign $medreseId $courseId');
    return const Ok(null);
  }

  @override
  Future<Result<List<StudentCourseProgress>, AppFailure>> assignmentProgress({
    required String medreseId,
    required String courseId,
  }) async => Ok(List.of(studentProgress));

  @override
  Future<Result<List<LessonNote>, AppFailure>> notes(String lessonId) async =>
      Ok(noteList.where((n) => n.lessonId == lessonId).toList());

  @override
  Future<Result<void, AppFailure>> addNote({
    required String lessonId,
    required int seconds,
    required String body,
  }) async {
    calls.add('note $lessonId $seconds $body');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteNote(String id) async {
    calls.add('delete note $id');
    return const Ok(null);
  }

  @override
  Future<Result<bool, AppFailure>> hasConsent() async => Ok(consent);

  @override
  Future<Result<void, AppFailure>> giveConsent() async {
    calls.add('give');
    consent = true;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> revokeConsent() async {
    calls.add('revoke');
    consent = false;
    progressMap.clear();
    savedList.clear();
    return const Ok(null);
  }

  final savedList = <String>[];

  @override
  Future<Result<List<String>, AppFailure>> savedCourses() async =>
      Ok(List.of(savedList));

  bool importFails = false;

  @override
  Future<Result<void, AppFailure>> importSaved(
    Map<String, DateTime> saved,
  ) async {
    calls.add('import ${saved.keys.join(',')}');
    if (importFails) return const Err(NetworkFailure('Bağlantı yok.'));
    for (final id in saved.keys) {
      if (!savedList.contains(id)) savedList.add(id);
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> setSaved(
    String courseId, {
    required bool saved,
  }) async {
    calls.add('saved $courseId $saved');
    savedList.remove(courseId);
    if (saved) savedList.insert(0, courseId);
    return const Ok(null);
  }

  bool admin = false;
  String? title;

  @override
  Future<Result<List<Course>, AppFailure>> allCourses() async =>
      Ok(List.of(courseList));

  @override
  Future<Result<bool, AppFailure>> isAdmin() async => Ok(admin);

  @override
  Future<Result<String, AppFailure>> saveCourse({
    required String? id,
    required String title,
    required String subtitle,
    required String description,
    required String teacher,
    required CourseCategory category,
    required bool published,
    CourseLevel? level,
    String outcomes = '',
  }) async {
    calls.add(
      [
        'course $id $title ${category.name} $published',
        ?level?.name,
        if (outcomes.isNotEmpty) outcomes,
      ].join(' '),
    );
    final newId = id ?? 'new';
    courseList
      ..removeWhere((c) => c.id == newId)
      ..add(
        Course(
          id: newId,
          title: title,
          subtitle: subtitle,
          description: description,
          teacher: teacher,
          category: category,
          coverUrl: '',
          lessons: const [],
          published: published,
        ),
      );
    return Ok(newId);
  }

  @override
  Future<Result<void, AppFailure>> deleteCourse(String id) async {
    calls.add('delete course $id');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> saveLesson({
    required String? id,
    required String courseId,
    required int position,
    required String section,
    required String title,
    required String description,
    required String youtubeId,
    required int durationSeconds,
  }) async {
    calls.add(
      'lesson $id $courseId $position $title $youtubeId '
      '$durationSeconds',
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> reorderLessons(
    String courseId,
    List<String> lessonIds,
  ) async {
    calls.add('reorder ${lessonIds.join(',')}');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteLesson(String id) async {
    calls.add('delete lesson $id');
    return const Ok(null);
  }

  @override
  Future<String?> videoTitle(String youtubeId) async => title;

  final questionResultMap = <String, bool>{};

  @override
  Future<Result<QuestionResults, AppFailure>> questionResults() async =>
      Ok(Map.of(questionResultMap));

  @override
  Future<Result<void, AppFailure>> answerQuestion({
    required String questionId,
    required int choice,
  }) async {
    calls.add('answer $questionId $choice');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> saveQuestion({
    required String? id,
    required String lessonId,
    required int position,
    required String question,
    required List<String> options,
    required int answer,
    required String explanation,
  }) async {
    calls.add(
      'question $id $lessonId $position $question '
      '${options.join('|')} $answer $explanation',
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteQuestion(String id) async {
    calls.add('delete question $id');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> addResource({
    required String lessonId,
    required int position,
    required String title,
    required File file,
  }) async {
    calls.add('resource $lessonId $position $title ${file.path}');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteResource(LessonResource r) async {
    calls.add('delete resource ${r.id}');
    return const Ok(null);
  }

  @override
  Future<Result<String, AppFailure>> resourceUrl(LessonResource r) async =>
      Ok('https://files/${r.path}');

  final commentList = <LessonComment>[];

  @override
  Future<Result<List<LessonComment>, AppFailure>> lessonComments({
    required String medreseId,
    required String lessonId,
  }) async => Ok(commentList.where((c) => c.lessonId == lessonId).toList());

  @override
  Future<Result<List<LessonComment>, AppFailure>> courseComments({
    required String medreseId,
    required List<String> lessonIds,
  }) async =>
      Ok(commentList.where((c) => lessonIds.contains(c.lessonId)).toList());

  @override
  Future<Result<void, AppFailure>> addLessonComment({
    required String medreseId,
    required String lessonId,
    required String body,
    int? seconds,
  }) async {
    calls.add('comment $medreseId $lessonId $seconds $body');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteLessonComment(String id) async {
    calls.add('delete comment $id');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> report({
    required ReportReason reason,
    required String note,
    String? lessonCommentId,
    String? reviewId,
  }) async {
    calls.add('report $lessonCommentId $reviewId ${reason.name}');
    return const Ok(null);
  }

  final icazetList = <IcazetRequest>[];

  @override
  Future<Result<List<IcazetRequest>, AppFailure>> icazetRequests() async =>
      Ok(List.of(icazetList));

  @override
  Future<Result<void, AppFailure>> requestIcazet({
    required String medreseId,
    required String courseId,
  }) async {
    calls.add('icazet $medreseId $courseId');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> decideIcazet({
    required String id,
    required bool approve,
    required String note,
  }) async {
    calls.add('decide $id $approve $note');
    return const Ok(null);
  }

  final ratingMap = <String, CourseRating>{};
  final reviewList = <CourseReview>[];

  @override
  Future<Result<Map<String, CourseRating>, AppFailure>> ratings() async =>
      Ok(Map.of(ratingMap));

  @override
  Future<Result<List<CourseReview>, AppFailure>> reviews(
    String courseId,
  ) async => Ok(List.of(reviewList));

  @override
  Future<Result<void, AppFailure>> saveReview({
    required String courseId,
    required int rating,
    required String body,
  }) async {
    calls.add('review $courseId $rating $body');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteReview(String id) async {
    calls.add('delete review $id');
    return const Ok(null);
  }
}

/// Telefonda tutulan ayarlar için boş [SharedPreferences].
Future<Override> prefsOverride([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return sharedPreferencesProvider.overrideWithValue(
    await SharedPreferences.getInstance(),
  );
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.name = 'Ali Veli', this.photoPath});

  String name;
  String? photoPath;
  final calls = <String>[];

  @override
  Future<Result<Profile, AppFailure>> profile(String userId) async => Ok(
    Profile(
      name: name,
      photoPath: photoPath,
      createdAt: DateTime(2026, 10, 28),
    ),
  );

  @override
  Future<Result<void, AppFailure>> updateName(String name) async {
    calls.add('name $name');
    this.name = name;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> uploadPhoto(
    Uint8List bytes, {
    required String extension,
  }) async {
    calls.add('upload');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> removePhoto() async {
    calls.add('removePhoto');
    photoPath = null;
    return const Ok(null);
  }

  @override
  ImageProvider photo(String path) => MemoryImage(_pixel);
}

/// 1x1 saydam PNG.
final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42m'
  'NkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class FakeHomeworkRepository implements HomeworkRepository {
  final homeworkList = <Homework>[];
  final calls = <String>[];

  @override
  Future<Result<List<Homework>, AppFailure>> list(String medreseId) async =>
      Ok(List.of(homeworkList));

  @override
  Future<Result<void, AppFailure>> create({
    required String medreseId,
    required HomeworkKind kind,
    required String title,
    required String body,
    String? studentId,
    DateTime? dueOn,
  }) async {
    calls.add('create ${kind.name} $title $studentId $dueOn');
    homeworkList.insert(
      0,
      Homework(
        id: 'h${homeworkList.length + 1}',
        kind: kind,
        title: title,
        body: body,
        createdAt: DateTime(2026, 12, 26),
        studentId: studentId,
        dueOn: dueOn,
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> delete(String id) async {
    calls.add('delete $id');
    homeworkList.removeWhere((h) => h.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> submit(String id) async {
    calls.add('submit $id');
    _set(id, 'u1', HomeworkState.submitted, '');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> review({
    required String id,
    required String studentId,
    required bool approve,
    required String feedback,
  }) async {
    calls.add('review $id $studentId $approve $feedback');
    _set(
      id,
      studentId,
      approve ? HomeworkState.approved : HomeworkState.waiting,
      feedback,
    );
    return const Ok(null);
  }

  void _set(String id, String student, HomeworkState state, String feedback) {
    final i = homeworkList.indexWhere((h) => h.id == id);
    final h = homeworkList[i];
    homeworkList[i] = Homework(
      id: h.id,
      kind: h.kind,
      title: h.title,
      body: h.body,
      createdAt: h.createdAt,
      studentId: h.studentId,
      dueOn: h.dueOn,
      submissions: [
        ...h.submissions.where((s) => s.studentId != student),
        HomeworkSubmission(
          studentId: student,
          state: state,
          doneAt: state == HomeworkState.waiting ? null : DateTime(2026, 12),
          feedback: feedback,
        ),
      ],
    );
  }
}

class FakeHatimRepository implements HatimRepository {
  final hatimList = <Hatim>[];
  final List<HatimPart> partList = [
    for (var i = 1; i <= 30; i++)
      HatimPart(part: i, taken: false, done: false, mine: false),
  ];
  final calls = <String>[];

  @override
  Future<Result<List<Hatim>, AppFailure>> list(String medreseId) async =>
      Ok(List.of(hatimList));

  @override
  Future<Result<void, AppFailure>> open({
    required String medreseId,
    required String title,
  }) async {
    calls.add('open $title');
    hatimList.insert(
      0,
      Hatim(id: 'k1', title: title, createdAt: DateTime(2026, 12, 26)),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> delete(String id) async {
    calls.add('delete $id');
    hatimList.removeWhere((h) => h.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<List<HatimPart>, AppFailure>> parts(String hatimId) async =>
      Ok(List.of(partList));

  @override
  Future<Result<void, AppFailure>> take(String hatimId, int part) async =>
      _set('take', part, taken: true, done: false);

  @override
  Future<Result<void, AppFailure>> release(String hatimId, int part) async =>
      _set('release', part, taken: false, done: false);

  @override
  Future<Result<void, AppFailure>> complete(String hatimId, int part) async =>
      _set('complete', part, taken: true, done: true);

  Result<void, AppFailure> _set(
    String call,
    int part, {
    required bool taken,
    required bool done,
  }) {
    calls.add('$call $part');
    partList[part - 1] = HatimPart(
      part: part,
      taken: taken,
      done: done,
      mine: taken,
    );
    return const Ok(null);
  }
}

class FakeChatRepository implements ChatRepository {
  final chatList = <Chat>[];
  final messageList = <ChatMessage>[];
  final calls = <String>[];
  final _changes = StreamController<void>.broadcast();

  @override
  Future<Result<List<Chat>, AppFailure>> chats(String medreseId) async =>
      Ok(List.of(chatList));

  @override
  Future<Result<String, AppFailure>> open({
    required String medreseId,
    required String otherId,
  }) async {
    calls.add('open $otherId');
    return const Ok('chat1');
  }

  @override
  Stream<List<ChatMessage>> messages(String chatId) async* {
    yield List.of(messageList);
    yield* _changes.stream.map((_) => List.of(messageList));
  }

  @override
  Future<Result<void, AppFailure>> send(String chatId, String body) async {
    calls.add('send $body');
    messageList.insert(
      0,
      ChatMessage(
        id: 'msg${messageList.length + 1}',
        senderId: 'u1',
        body: body,
        createdAt: DateTime(2026, 12, 26, 10),
      ),
    );
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteMessage(String id) async {
    calls.add('delete $id');
    messageList.removeWhere((m) => m.id == id);
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> markRead(String chatId) async {
    calls.add('read $chatId');
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> report({
    required String messageId,
    required ReportReason reason,
    required String note,
  }) async {
    calls.add('report $messageId ${reason.name}');
    return const Ok(null);
  }
}

class FakeInsightRepository implements InsightRepository {
  FakeInsightRepository({this.given = false});

  bool given;
  final insightMap = <String, StudentInsight?>{};
  final calls = <String>[];

  @override
  Future<Result<int, AppFailure>> consentState() async => Ok(given ? 2 : 0);

  @override
  Future<Result<void, AppFailure>> giveConsent() async {
    calls.add('give');
    given = true;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> revokeConsent() async {
    calls.add('revoke');
    given = false;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> logVisit() async {
    calls.add('visit');
    return const Ok(null);
  }

  @override
  Future<Result<Map<String, StudentInsight?>, AppFailure>> insights(
    String medreseId,
  ) async => Ok(Map.of(insightMap));
}

/// Sunucunun `live_view` cevabı gibi bir görünüm. Sunucu saati 10:00:00.
LiveView liveView(
  LiveKind kind,
  LivePhase phase, [
  Map<String, dynamic> extra = const {},
]) => LiveView.fromJson({
  'id': 'g1',
  'kind': kind.id,
  'code': 'K7RMP',
  'phase': phase.name,
  'round': phase == LivePhase.lobby ? 0 : 1,
  'rounds': 10,
  'speaker': 0,
  'seconds': 20,
  'held': false,
  'ends_at': phase == LivePhase.lobby || phase == LivePhase.podium
      ? null
      : '2027-01-02T10:00:10Z',
  'now': '2027-01-02T10:00:00Z',
  'me': 'u1',
  'is_host': false,
  'plays': true,
  'player_count': 5,
  ...extra,
});

class FakeLiveRepository implements LiveRepository {
  FakeLiveRepository([this.current]);

  /// `live_view`'ın döneceği hâl.
  LiveView? current;
  AppFailure? viewError;
  AppFailure? error;
  AppFailure? joinError;
  String? myGame;
  int consent = 0;
  int views = 0;
  final calls = <String>[];
  StreamController<void> events = StreamController<void>.broadcast();

  /// Son kurulan oyunun içeriği.
  List<Map<String, dynamic>> content = const [];

  Result<void, AppFailure> _done(String call) {
    calls.add(call);
    return error == null ? const Ok(null) : Err(error!);
  }

  @override
  Future<Result<String, AppFailure>> create({
    required String medreseId,
    required LiveKind kind,
    required bool plays,
    required int seconds,
    required List<Map<String, dynamic>> content,
  }) async {
    this.content = content;
    calls.add(
      'create $medreseId ${kind.id} plays=$plays $seconds ${content.length}',
    );
    return error == null ? const Ok('g1') : Err(error!);
  }

  @override
  Future<Result<String, AppFailure>> join(String code) async {
    calls.add('join $code');
    return joinError == null ? const Ok('g1') : Err(joinError!);
  }

  @override
  Future<Result<String?, AppFailure>> mine() async => Ok(myGame);

  @override
  Future<Result<LiveView, AppFailure>> view(String id) async {
    views++;
    final e = viewError;
    return e == null ? Ok(current!) : Err(e);
  }

  @override
  Stream<void> changes(String id) => events.stream;

  @override
  Future<Result<void, AppFailure>> start(String id) async => _done('start');

  @override
  Future<Result<void, AppFailure>> leave(String id) async => _done('leave');

  @override
  Future<Result<void, AppFailure>> hold(String id) async => _done('hold');

  @override
  Future<Result<void, AppFailure>> finish(String id) async => _done('finish');

  @override
  Future<Result<void, AppFailure>> close(String id) async => _done('close');

  @override
  Future<Result<void, AppFailure>> kick(String id, String userId) async =>
      _done('kick $userId');

  @override
  Future<Result<void, AppFailure>> answer(
    String id,
    int round,
    String choice,
  ) async => _done('answer $round $choice');

  @override
  Future<Result<void, AppFailure>> advance(String id, LiveView at) async =>
      _done('advance ${at.round} ${at.phase.name} ${at.speaker}');

  @override
  Future<Result<int, AppFailure>> consentVersion() async => Ok(consent);

  @override
  Future<Result<void, AppFailure>> giveConsent() async {
    consent = 1;
    return _done('give');
  }

  @override
  Future<Result<void, AppFailure>> revokeConsent() async {
    consent = 0;
    return _done('revoke');
  }
}

class FakeTeacherRankRepository implements TeacherRankRepository {
  final rankMap = <String, TeacherRank>{};
  TeacherProgress progress = const TeacherProgress(
    points: 0,
    rank: TeacherRank.mulazim,
    levelAt: 0,
    nextAt: 100,
    week: 0,
    sources: {},
  );

  @override
  Future<Result<Map<String, TeacherRank>, AppFailure>> ranks(
    String medreseId,
  ) async => Ok(Map.of(rankMap));

  @override
  Future<Result<TeacherProgress, AppFailure>> myProgress(
    String medreseId,
  ) async => Ok(progress);
}

class FakeJourneyRepository implements JourneyRepository {
  final entryList = <TaskEntry>[];

  @override
  Future<Result<List<TaskEntry>, AppFailure>> entries(String userId) async =>
      Ok(List.of(entryList));
}

/// Bellekte duran telefon kaydı.
class FakePrefs implements SharedPreferences {
  final _values = <String, Object>{};

  @override
  Set<String> getKeys() => _values.keys.toSet();

  @override
  String? getString(String key) => _values[key] as String?;

  @override
  double? getDouble(String key) => _values[key] as double?;

  @override
  List<String>? getStringList(String key) => _values[key] as List<String>?;

  @override
  Future<bool> setString(String key, String value) async => _set(key, value);

  @override
  Future<bool> setDouble(String key, double value) async => _set(key, value);

  @override
  Future<bool> setStringList(String key, List<String> value) async =>
      _set(key, value);

  @override
  Future<bool> remove(String key) async => _values.remove(key) != null;

  bool _set(String key, Object value) {
    _values[key] = value;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
