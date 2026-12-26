/// Ödev türü; adları `homeworks.kind` ile aynı.
enum HomeworkKind {
  /// Ezber.
  ezber('Ezber'),

  /// Okuma.
  okuma('Okuma'),

  /// Yazı.
  yazi('Yazı'),

  /// Diğer.
  diger('Diğer');

  const HomeworkKind(this.label);

  /// Ekranda görünen ad.
  final String label;
}

/// Öğrencinin ödevdeki durumu.
enum HomeworkState {
  /// Yapılmadı ya da hoca geri çevirdi.
  waiting,

  /// Öğrenci "yaptım" dedi, hoca bakacak.
  submitted,

  /// Hoca onayladı.
  approved,
}

/// Bir öğrencinin ödev kaydı; satır yoksa öğrenci henüz yapmamıştır.
final class HomeworkSubmission {
  /// Kayıt.
  const HomeworkSubmission({
    required this.studentId,
    required this.state,
    this.doneAt,
    this.feedback = '',
  });

  /// `homework_submissions` satırından oluşturur.
  factory HomeworkSubmission.fromJson(Map<String, dynamic> json) =>
      HomeworkSubmission(
        studentId: json['student_id'] as String,
        state: json['approved_at'] != null
            ? HomeworkState.approved
            : json['done_at'] != null
            ? HomeworkState.submitted
            : HomeworkState.waiting,
        doneAt: DateTime.tryParse(json['done_at'] as String? ?? '')?.toLocal(),
        feedback: json['feedback'] as String? ?? '',
      );

  /// Öğrenci.
  final String studentId;

  /// Durum.
  final HomeworkState state;

  /// "Yaptım" dediği zaman.
  final DateTime? doneAt;

  /// Hocanın notu; yoksa boş. [HomeworkState.waiting] iken doluysa hoca
  /// ödevi bu notla geri çevirmiştir.
  final String feedback;
}

/// Hocanın verdiği ödev.
final class Homework {
  /// Ödev.
  const Homework({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.studentId,
    this.dueOn,
    this.submissions = const [],
  });

  /// `homeworks` satırından (`homework_submissions(...)` ile) oluşturur.
  factory Homework.fromJson(Map<String, dynamic> json) => Homework(
    id: json['id'] as String,
    kind: HomeworkKind.values.asNameMap()[json['kind']] ?? HomeworkKind.diger,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    studentId: json['student_id'] as String?,
    dueOn: DateTime.tryParse('${json['due_on'] ?? ''}'),
    submissions: [
      for (final s in json['homework_submissions'] as List<dynamic>? ?? [])
        HomeworkSubmission.fromJson(s as Map<String, dynamic>),
    ],
  );

  /// Kimlik.
  final String id;

  /// Tür.
  final HomeworkKind kind;

  /// Başlık.
  final String title;

  /// Açıklama; boş olabilir.
  final String body;

  /// Verildiği zaman.
  final DateTime createdAt;

  /// Tek öğrenciye verildiyse onun kimliği; `null` ise bütün öğrenciler.
  final String? studentId;

  /// Son gün (saatsiz); yoksa `null`.
  final DateTime? dueOn;

  /// Öğrenci yalnız kendi kaydını, hoca herkesinkini alır.
  final List<HomeworkSubmission> submissions;

  /// [student]'in durumu.
  HomeworkState stateOf(String student) =>
      submissions.where((s) => s.studentId == student).firstOrNull?.state ??
      HomeworkState.waiting;
}
