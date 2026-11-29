import 'dart:math' as math;

const departments = [
  'Engineering',
  'Human Resources',
  'Marketing',
  'Operations',
  'Finance',
];
const competencies = [
  'Analisis Data',
  'Komunikasi',
  'Kepemimpinan',
  'Manajemen Proyek',
  'Literasi Digital',
  'Pelayanan Pelanggan',
];

enum Priority {
  high('Tinggi'),
  medium('Sedang'),
  low('Rendah');

  const Priority(this.label);
  final String label;
}

class SkillRating {
  const SkillRating({
    required this.name,
    required this.current,
    required this.target,
    required this.importance,
  }) : assert(current >= 1 && current <= 5),
       assert(target >= 1 && target <= 5),
       assert(importance >= 1 && importance <= 5);
  final String name;
  final int current, target, importance;
  int get gap => math.max(0, target - current);
  double get score => gap / 4 * importance / 5 * 100;
  Priority get priority => priorityFor(score);
  Map<String, dynamic> toJson() => {
    'name': name,
    'current': current,
    'target': target,
    'importance': importance,
  };
  factory SkillRating.fromJson(Map<String, dynamic> j) => SkillRating(
    name: j['name'],
    current: j['current'],
    target: j['target'],
    importance: j['importance'],
  );
}

Priority priorityFor(double score) => score >= 50
    ? Priority.high
    : score >= 25
    ? Priority.medium
    : Priority.low;

class Assessment {
  Assessment({
    required this.ratings,
    required this.objective,
    required this.evidence,
    required this.date,
  });
  final List<SkillRating> ratings;
  final String objective, evidence;
  final DateTime date;
  double get score {
    final weights = ratings.fold<int>(0, (v, r) => v + r.importance);
    if (weights == 0) return 0;
    return ratings.fold<double>(0, (v, r) => v + r.gap * r.importance) /
        (4 * weights) *
        100;
  }

  Priority get priority => priorityFor(score);
  List<SkillRating> get gaps =>
      ratings.where((r) => r.gap > 0).toList()
        ..sort((a, b) => b.score.compareTo(a.score));
  Map<String, dynamic> toJson() => {
    'ratings': ratings.map((r) => r.toJson()).toList(),
    'objective': objective,
    'evidence': evidence,
    'date': date.toIso8601String(),
  };
  factory Assessment.fromJson(Map<String, dynamic> j) => Assessment(
    ratings: (j['ratings'] as List)
        .map((r) => SkillRating.fromJson(Map<String, dynamic>.from(r)))
        .toList(),
    objective: j['objective'],
    evidence: j['evidence'],
    date: modelDate(j['date']),
  );
}

class Employee {
  Employee({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.email,
    this.assessment,
    this.revision = 0,
  });
  final String id, name, role, department, email;
  final Assessment? assessment;
  final int revision;
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((s) => s[0])
      .join()
      .toUpperCase();
  Employee copyWith({
    String? name,
    String? role,
    String? department,
    String? email,
    Assessment? assessment,
    int? revision,
  }) => Employee(
    id: id,
    name: name ?? this.name,
    role: role ?? this.role,
    department: department ?? this.department,
    email: email ?? this.email,
    assessment: assessment ?? this.assessment,
    revision: revision ?? this.revision,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    'department': department,
    'email': email,
    'assessment': assessment?.toJson(),
    'revision': revision,
  };
  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
    id: j['id'],
    name: j['name'],
    role: j['role'],
    department: j['department'],
    email: j['email'],
    revision: (j['revision'] as num?)?.toInt() ?? 0,
    assessment: j['assessment'] == null
        ? null
        : Assessment.fromJson(Map<String, dynamic>.from(j['assessment'])),
  );
}

enum TrainingStatus {
  draft('Draf'),
  scheduled('Terjadwal'),
  ongoing('Berlangsung'),
  completed('Selesai');

  const TrainingStatus(this.label);
  final String label;
}

class LearningResult {
  const LearningResult({required this.attended, this.before, this.after});
  final bool attended;
  final double? before, after;
  bool get complete => !attended || (before != null && after != null);
  double? get improvement =>
      before == null || after == null ? null : after! - before!;
  Map<String, dynamic> toJson() => {
    'attended': attended,
    'before': before,
    'after': after,
  };
  factory LearningResult.fromJson(Map<String, dynamic> j) => LearningResult(
    attended: j['attended'],
    before: (j['before'] as num?)?.toDouble(),
    after: (j['after'] as num?)?.toDouble(),
  );
}

class Training {
  Training({
    required this.id,
    required this.title,
    required this.competency,
    required this.provider,
    required this.location,
    required this.mode,
    required this.description,
    required this.start,
    required this.end,
    required this.budget,
    required this.capacity,
    required this.participantIds,
    this.status = TrainingStatus.draft,
    this.revision = 0,
    Map<String, LearningResult>? results,
  }) : results = results ?? {};
  final String id, title, competency, provider, location, mode, description;
  final DateTime start, end;
  final double budget;
  final int capacity, revision;
  final List<String> participantIds;
  final TrainingStatus status;
  final Map<String, LearningResult> results;
  bool get canComplete =>
      participantIds.isNotEmpty &&
      participantIds.every((id) => results[id]?.complete ?? false);
  Training copyWith({
    TrainingStatus? status,
    int? revision,
    Map<String, LearningResult>? results,
  }) => Training(
    id: id,
    title: title,
    competency: competency,
    provider: provider,
    location: location,
    mode: mode,
    description: description,
    start: start,
    end: end,
    budget: budget,
    capacity: capacity,
    participantIds: participantIds,
    status: status ?? this.status,
    revision: revision ?? this.revision,
    results: results ?? this.results,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'competency': competency,
    'provider': provider,
    'location': location,
    'mode': mode,
    'description': description,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'budget': budget,
    'capacity': capacity,
    'participantIds': participantIds,
    'status': status.name,
    'revision': revision,
    'results': results.map((k, v) => MapEntry(k, v.toJson())),
  };
  factory Training.fromJson(Map<String, dynamic> j) => Training(
    id: j['id'],
    title: j['title'],
    competency: j['competency'],
    provider: j['provider'],
    location: j['location'],
    mode: j['mode'],
    description: j['description'],
    start: modelDate(j['start']),
    end: modelDate(j['end']),
    budget: (j['budget'] as num).toDouble(),
    capacity: j['capacity'],
    participantIds: List<String>.from(j['participantIds']),
    status: TrainingStatus.values.byName(j['status']),
    revision: (j['revision'] as num?)?.toInt() ?? 0,
    results: (j['results'] as Map<String, dynamic>).map(
      (k, v) =>
          MapEntry(k, LearningResult.fromJson(Map<String, dynamic>.from(v))),
    ),
  );
}

/// Model tidak bergantung pada Firebase; adapter mengubah Timestamp ke DateTime.
DateTime modelDate(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.parse(value);
  throw const FormatException('Format tanggal tidak didukung.');
}
