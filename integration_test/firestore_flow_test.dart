// Uji opt-in pada akun Firebase khusus pengujian. Tidak dijalankan otomatis.
// Membuat karyawan dan pelatihan berawalan UJI_; hasil selesai tetap tersimpan.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:talentara/backend/firebase_bootstrap.dart';
import 'package:talentara/backend/firestore_hr_repository.dart';
import 'package:talentara/backend/firestore_codec.dart';
import 'package:talentara/data/models.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('RUN_FIREBASE_INTEGRATION');
  testWidgets('Sepuluh skenario backend Firebase nyata', (tester) async {
    const email = String.fromEnvironment('TEST_EMAIL');
    const password = String.fromEnvironment('TEST_PASSWORD');
    expect(email, isNotEmpty, reason: 'Isi TEST_EMAIL akun khusus pengujian.');
    expect(
      password,
      isNotEmpty,
      reason: 'Isi TEST_PASSWORD untuk akun pengujian.',
    );
    await FirebaseBootstrap.initialize();
    final auth = FirebaseAuth.instance;
    final db = FirebaseFirestore.instance;
    final repo = FirestoreHrRepository(firestore: db);
    final prefix = 'UJI_${DateTime.now().microsecondsSinceEpoch}';
    var passed = 0;
    Future<void> scenario(String label, Future<void> Function() action) async {
      await action();
      passed++;
      debugPrint('LULUS $passed/10: $label');
    }

    late String uid;
    late Employee employee;
    late Training training;
    DocumentReference<Map<String, dynamic>> employeeRef() => db
        .collection('workspaces')
        .doc(uid)
        .collection('employees')
        .doc('${prefix}_E');
    DocumentReference<Map<String, dynamic>> trainingRef() => db
        .collection('workspaces')
        .doc(uid)
        .collection('trainings')
        .doc('${prefix}_T');
    Future<Employee> loadEmployee() async => FirestoreCodec.employee(
      await employeeRef().get(const GetOptions(source: Source.server)),
    );
    Future<Training> loadTraining() async => FirestoreCodec.training(
      await trainingRef().get(const GetOptions(source: Source.server)),
    );
    try {
      await scenario('Login akun HR', () async {
        final credential = await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        uid = credential.user!.uid;
        expect(uid, isNotEmpty);
        await repo.verifyConnection(uid);
      });
      await scenario('Tambah karyawan dan baca dari server', () async {
        employee = Employee(
          id: '${prefix}_E',
          name: '$prefix Karyawan',
          role: 'Analyst',
          department: 'Engineering',
          email: '${prefix.toLowerCase()}@example.com',
        );
        await repo.saveEmployee(uid, employee);
        employee = await loadEmployee();
        expect(employee.revision, 1);
      });
      await scenario('Edit profil karyawan', () async {
        await repo.saveEmployee(uid, employee.copyWith(role: 'Senior Analyst'));
        employee = await loadEmployee();
        expect(employee.role, 'Senior Analyst');
      });
      await scenario('Simpan dan baca asesmen TNA', () async {
        final assessment = Assessment(
          ratings: const [
            SkillRating(
              name: 'Analisis Data',
              current: 1,
              target: 5,
              importance: 5,
            ),
          ],
          objective: 'Meningkatkan akurasi analisis',
          evidence: 'Sampel pekerjaan uji',
          date: DateTime.now(),
        );
        await repo.saveEmployee(uid, employee.copyWith(assessment: assessment));
        employee = await loadEmployee();
        expect(employee.assessment!.score, 100);
      });
      await scenario('Buat draf beserta peserta', () async {
        training = Training(
          id: '${prefix}_T',
          title: '$prefix Pelatihan',
          competency: 'Analisis Data',
          provider: 'Trainer Uji',
          location: 'Ruang Uji',
          mode: 'Offline',
          description: 'Skenario pengujian integrasi',
          start: DateTime(2027, 1, 1),
          end: DateTime(2027, 1, 2),
          budget: 1000000,
          capacity: 2,
          participantIds: [employee.id],
        );
        await repo.saveTrainingDraft(uid, training);
        training = await loadTraining();
        expect(training.participantIds, [employee.id]);
      });
      await scenario('Edit draf pelatihan', () async {
        final data = training.toJson()..['budget'] = 1500000;
        await repo.saveTrainingDraft(uid, Training.fromJson(data));
        training = await loadTraining();
        expect(training.budget, 1500000);
      });
      await scenario('Jadwalkan dan mulai pelatihan', () async {
        await repo.advanceTraining(uid, training.id, training.revision);
        training = await loadTraining();
        expect(training.status, TrainingStatus.scheduled);
        await repo.advanceTraining(uid, training.id, training.revision);
        training = await loadTraining();
        expect(training.status, TrainingStatus.ongoing);
      });
      await scenario(
        'Evaluasi, penyelesaian, dan data untuk laporan',
        () async {
          await repo.saveResult(
            uid,
            training.id,
            employee.id,
            const LearningResult(attended: true, before: 50, after: 85),
            training.revision,
          );
          training = await loadTraining();
          await repo.advanceTraining(uid, training.id, training.revision);
          training = await loadTraining();
          expect(training.status, TrainingStatus.completed);
          expect(training.results[employee.id]!.improvement, 35);
        },
      );
      await scenario('Hapus draf terpisah', () async {
        final data = training.toJson()
          ..['id'] = '${prefix}_DELETE'
          ..['status'] = 'draft'
          ..['results'] = <String, dynamic>{}
          ..['revision'] = 0;
        final temporary = Training.fromJson(data);
        await repo.saveTrainingDraft(uid, temporary);
        await repo.deleteDraft(uid, temporary.id, 1);
        final deleted = await db
            .collection('workspaces')
            .doc(uid)
            .collection('trainings')
            .doc(temporary.id)
            .get(const GetOptions(source: Source.server));
        expect(deleted.exists, isFalse);
      });
      await scenario('Persistensi server dan isolasi workspace', () async {
        final otherRepo = FirestoreHrRepository(firestore: db);
        await otherRepo.verifyConnection(uid);
        expect((await loadEmployee()).assessment, isNotNull);
        expect((await loadTraining()).status, TrainingStatus.completed);
        await expectLater(
          db
              .collection('workspaces')
              .doc('other_$uid')
              .collection('employees')
              .get(const GetOptions(source: Source.server)),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );
      });
    } finally {
      debugPrint('HASIL FIREBASE NYATA: $passed/10. Rekaman uji: $prefix');
      debugPrint(
        'Hapus rekaman UJI_ melalui Console setelah bukti pengujian diperiksa.',
      );
      await auth.signOut();
    }
  }, skip: !enabled);
}
