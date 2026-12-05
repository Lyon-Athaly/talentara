import 'package:flutter_test/flutter_test.dart';

import 'package:talentara/data/models.dart';
import 'package:talentara/domain/app_failure.dart';
import 'package:talentara/repositories/demo_hr_repository.dart';

Employee person({String id = 'E1', String email = 'person@example.com'}) =>
    Employee(
      id: id,
      name: 'Karyawan Uji',
      role: 'Analyst',
      department: 'Engineering',
      email: email,
    );
Training draft({
  String id = 'T1',
  List<String> participants = const ['E1'],
  int revision = 0,
}) => Training(
  id: id,
  title: 'Analisis Data',
  competency: 'Analisis Data',
  provider: 'Trainer',
  location: 'Ruang A',
  mode: 'Offline',
  description: 'Latihan keputusan berbasis data',
  start: DateTime(2027, 1, 1),
  end: DateTime(2027, 1, 2),
  budget: 1000000,
  capacity: 2,
  participantIds: participants,
  revision: revision,
);

void main() {
  late DemoHrRepository repo;
  setUp(() => repo = DemoHrRepository(withDemoData: false));
  tearDown(() => repo.dispose());
  Future<Employee> employee([String uid = 'A']) async =>
      (await repo.watchEmployees(uid).first).items.first;
  Future<Training> training() async =>
      (await repo.watchTrainings('A').first).items.first;

  test(
    'TNA menggunakan gap non-negatif dan bobot; JSON mempertahankan revisi',
    () {
      final assessment = Assessment(
        ratings: const [
          SkillRating(
            name: 'Analisis Data',
            current: 1,
            target: 5,
            importance: 5,
          ),
          SkillRating(name: 'Komunikasi', current: 5, target: 3, importance: 3),
        ],
        objective: 'Tujuan',
        evidence: 'Bukti',
        date: DateTime(2026, 11, 29),
      );
      expect(assessment.score, 62.5);
      expect(assessment.priority, Priority.high);
      expect(assessment.gaps.length, 1);
      final original = person().copyWith(assessment: assessment, revision: 7);
      final copy = Employee.fromJson(original.toJson());
      expect(copy.revision, 7);
      expect(copy.assessment!.date, assessment.date);
      expect(copy.assessment!.score, 62.5);
    },
  );

  test(
    'Karyawan bertahan pada sesi repository dan dipisahkan antar UID',
    () async {
      await repo.saveEmployee('A', person());
      expect((await repo.watchEmployees('A').first).items.length, 1);
      expect((await repo.watchEmployees('B').first).items, isEmpty);
      expect((await employee()).revision, 1);
    },
  );

  test('Email sama ditolak tanpa membedakan huruf besar/kecil', () async {
    await repo.saveEmployee('A', person());
    await expectLater(
      repo.saveEmployee('A', person(id: 'E2', email: 'PERSON@example.com')),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'duplicate-email'),
      ),
    );
    expect((await repo.watchEmployees('A').first).items.length, 1);
  });

  test('Formulir dengan revisi lama tidak menimpa perubahan terbaru', () async {
    await repo.saveEmployee('A', person());
    final original = await employee();
    await repo.saveEmployee('A', original.copyWith(name: 'Nama terbaru'));
    await expectLater(
      repo.saveEmployee('A', original.copyWith(name: 'Nama lama')),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'conflict')),
    );
    expect((await employee()).name, 'Nama terbaru');
  });

  test('Kapasitas dan peserta yang tidak terdaftar ditolak', () async {
    await expectLater(
      repo.saveTrainingDraft('A', draft()),
      throwsA(isA<AppFailure>()),
    );
    await repo.saveEmployee('A', person());
    await expectLater(
      repo.saveTrainingDraft('A', draft(participants: ['E1', 'E1'])),
      throwsA(isA<AppFailure>()),
    );
  });

  test(
    'Siklus pelatihan mengunci hasil, memerlukan peserta dan evaluasi',
    () async {
      await repo.saveEmployee('A', person());
      await repo.saveTrainingDraft('A', draft(participants: []));
      await expectLater(
        repo.advanceTraining('A', 'T1', 1),
        throwsA(isA<AppFailure>()),
      );
      await repo.saveTrainingDraft('A', draft(revision: 1));
      await repo.advanceTraining('A', 'T1', 2);
      expect((await training()).status, TrainingStatus.scheduled);
      await expectLater(
        repo.saveTrainingDraft('A', draft(revision: 3)),
        throwsA(isA<AppFailure>()),
      );
      await repo.advanceTraining('A', 'T1', 3);
      await expectLater(
        repo.advanceTraining('A', 'T1', 4),
        throwsA(isA<AppFailure>()),
      );
      await expectLater(
        repo.saveResult(
          'A',
          'T1',
          'E1',
          const LearningResult(attended: true, before: 50, after: 101),
          4,
        ),
        throwsA(isA<AppFailure>()),
      );
      await repo.saveResult(
        'A',
        'T1',
        'E1',
        const LearningResult(attended: true, before: 50, after: 85),
        4,
      );
      await repo.advanceTraining('A', 'T1', 5);
      final completed = await training();
      expect(completed.status, TrainingStatus.completed);
      expect(completed.results['E1']!.improvement, 35);
      await expectLater(
        repo.deleteDraft('A', 'T1', 6),
        throwsA(isA<AppFailure>()),
      );
      await expectLater(
        repo.saveResult(
          'A',
          'T1',
          'E1',
          const LearningResult(attended: false),
          6,
        ),
        throwsA(isA<AppFailure>()),
      );
    },
  );

  test('Peserta absen tidak memerlukan nilai dan draf dapat dihapus', () async {
    await repo.saveEmployee('A', person());
    await repo.saveTrainingDraft('A', draft());
    await repo.advanceTraining('A', 'T1', 1);
    await repo.advanceTraining('A', 'T1', 2);
    await repo.saveResult(
      'A',
      'T1',
      'E1',
      const LearningResult(attended: false),
      3,
    );
    await repo.advanceTraining('A', 'T1', 4);
    expect((await training()).canComplete, isTrue);
    await repo.saveTrainingDraft('A', draft(id: 'T2'));
    await repo.deleteDraft('A', 'T2', 1);
    expect((await repo.watchTrainings('A').first).items.map((t) => t.id), [
      'T1',
    ]);
  });
}
