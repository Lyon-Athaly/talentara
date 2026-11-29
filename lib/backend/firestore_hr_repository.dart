import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/models.dart';
import '../domain/app_failure.dart';
import '../domain/validation.dart';
import '../repositories/hr_repository.dart';
import 'firebase_errors.dart';
import 'firestore_codec.dart';

/// Backend-as-a-Service: write menunggu transaksi server, read memakai listener.
/// Rules membatasi setiap workspace ke pemilik UID-nya.
class FirestoreHrRepository implements HrRepository {
  FirestoreHrRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) {
    if (uid.isEmpty || uid.contains('/')) {
      throw const AppFailure('Sesi pengguna tidak valid.');
    }
    return _db.collection('workspaces').doc(uid).collection(name);
  }

  @override
  Stream<DataPage<Employee>> watchEmployees(String uid) =>
      _collection(uid, 'employees')
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
            final items = snapshot.docs.map(FirestoreCodec.employee).toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );
            return DataPage(items, fromCache: snapshot.metadata.isFromCache);
          })
          .handleError((Object error, StackTrace stack) {
            Error.throwWithStackTrace(firebaseFailure(error), stack);
          });

  @override
  Stream<DataPage<Training>> watchTrainings(String uid) =>
      _collection(uid, 'trainings')
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
            final items = snapshot.docs.map(FirestoreCodec.training).toList()
              ..sort((a, b) => a.start.compareTo(b.start));
            return DataPage(items, fromCache: snapshot.metadata.isFromCache);
          })
          .handleError((Object error, StackTrace stack) {
            Error.throwWithStackTrace(firebaseFailure(error), stack);
          });

  @override
  Future<void> saveEmployee(
    String uid,
    Employee value,
  ) => firebaseGuard(() async {
    validateEmployee(value);
    final ref = _collection(uid, 'employees').doc(value.id);
    final index = _collection(uid, 'employeeEmails');
    final newEmail = emailKey(value.email);
    await _db.runTransaction(
      (tx) async {
        final previous = await tx.get(ref);
        final old = previous.exists ? FirestoreCodec.employee(previous) : null;
        checkRevision(value.revision, old?.revision ?? 0);
        final email = await tx.get(index.doc(newEmail));
        if (email.exists && email.data()!['employeeId'] != value.id) {
          throw const AppFailure(
            'Email sudah digunakan oleh karyawan lain.',
            code: 'duplicate-email',
          );
        }
        // Seluruh read dilakukan sebelum write; callback aman untuk retry SDK.
        final oldEmail = old == null ? null : emailKey(old.email);
        if (oldEmail != null && oldEmail != newEmail) {
          final oldIndex = await tx.get(index.doc(oldEmail));
          if (oldIndex.exists && oldIndex.data()!['employeeId'] != value.id) {
            throw const AppFailure(
              'Indeks email tidak konsisten. Hubungi administrator.',
            );
          }
        }
        final saved = value.copyWith(revision: (old?.revision ?? 0) + 1);
        tx.set(ref, {
          ...FirestoreCodec.employeeData(saved),
          'createdAt':
              previous.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(index.doc(newEmail), {'employeeId': value.id});
        if (oldEmail != null && oldEmail != newEmail)
          tx.delete(index.doc(oldEmail));
      },
      maxAttempts: 3,
      timeout: const Duration(seconds: 20),
    );
  });

  @override
  Future<void> saveTrainingDraft(
    String uid,
    Training value,
  ) => firebaseGuard(() async {
    final ref = _collection(uid, 'trainings').doc(value.id);
    // Validasi murah sebelum membuat referensi dokumen dari ID peserta.
    validateTraining(value, value.participantIds.toSet());
    if (value.participantIds.any((id) => id.isEmpty || id.contains('/'))) {
      throw const AppFailure('ID peserta tidak valid.');
    }
    if (value.status != TrainingStatus.draft || value.results.isNotEmpty) {
      throw const AppFailure('Formulir ini hanya menyimpan draf pelatihan.');
    }
    await _db.runTransaction(
      (tx) async {
        final previous = await tx.get(ref);
        final old = previous.exists ? FirestoreCodec.training(previous) : null;
        checkRevision(value.revision, old?.revision ?? 0);
        if (old != null && old.status != TrainingStatus.draft) {
          throw const AppFailure(
            'Pelatihan sudah dijadwalkan; draf tidak dapat diedit.',
          );
        }
        final existing = <String>{};
        for (final id in value.participantIds) {
          if ((await tx.get(_collection(uid, 'employees').doc(id))).exists) {
            existing.add(id);
          }
        }
        validateTraining(value, existing);
        tx.set(ref, {
          ...FirestoreCodec.trainingData(
            value.copyWith(revision: (old?.revision ?? 0) + 1),
          ),
          'createdAt':
              previous.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
      maxAttempts: 3,
      timeout: const Duration(seconds: 20),
    );
  });

  @override
  Future<void> advanceTraining(String uid, String id, int expectedRevision) =>
      _updateTraining(uid, id, expectedRevision, nextTraining);

  @override
  Future<void> saveResult(
    String uid,
    String trainingId,
    String employeeId,
    LearningResult result,
    int expectedRevision,
  ) => _updateTraining(uid, trainingId, expectedRevision, (current) {
    if (current.status != TrainingStatus.ongoing ||
        !current.participantIds.contains(employeeId)) {
      throw const AppFailure(
        'Evaluasi hanya untuk peserta pelatihan yang berlangsung.',
      );
    }
    validateResult(result);
    return current.copyWith(
      results: {...current.results, employeeId: result},
      revision: current.revision + 1,
    );
  }, evaluatedEmployeeId: employeeId);

  Future<void> _updateTraining(
    String uid,
    String id,
    int expectedRevision,
    Training Function(Training) transform, {
    String? evaluatedEmployeeId,
  }) => firebaseGuard(() async {
    final ref = _collection(uid, 'trainings').doc(id);
    await _db.runTransaction(
      (tx) async {
        final snapshot = await tx.get(ref);
        if (!snapshot.exists)
          throw const AppFailure('Pelatihan tidak ditemukan.');
        final current = FirestoreCodec.training(snapshot);
        checkRevision(expectedRevision, current.revision);
        final next = transform(current);
        tx.update(ref, {
          if (evaluatedEmployeeId != null)
            'lastEvaluatedEmployeeId': evaluatedEmployeeId,
          'status': next.status.name,
          'results': next.results.map(
            (key, value) => MapEntry(key, value.toJson()),
          ),
          'revision': next.revision,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
      maxAttempts: 3,
      timeout: const Duration(seconds: 20),
    );
  });

  @override
  Future<void> deleteDraft(String uid, String id, int expectedRevision) =>
      firebaseGuard(() async {
        final ref = _collection(uid, 'trainings').doc(id);
        await _db.runTransaction(
          (tx) async {
            final snapshot = await tx.get(ref);
            if (!snapshot.exists)
              throw const AppFailure('Draf tidak ditemukan.');
            final current = FirestoreCodec.training(snapshot);
            checkRevision(expectedRevision, current.revision);
            if (current.status != TrainingStatus.draft) {
              throw const AppFailure('Hanya draf yang dapat dihapus.');
            }
            tx.delete(ref);
          },
          maxAttempts: 3,
          timeout: const Duration(seconds: 20),
        );
      });

  /// Source.server memastikan pemeriksaan ini tidak lulus dari cache offline.
  @override
  Future<void> verifyConnection(String uid) => firebaseGuard(() async {
    await Future.wait([
      _collection(
        uid,
        'employees',
      ).limit(1).get(const GetOptions(source: Source.server)),
      _collection(
        uid,
        'trainings',
      ).limit(1).get(const GetOptions(source: Source.server)),
    ]).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw const AppFailure(
        'Server Firestore tidak merespons dalam 15 detik. Periksa internet, '
        'Private DNS/VPN, dan project Firebase yang digunakan.',
        code: 'connection-timeout',
      ),
    );
  });

  @override
  Future<void> dispose() async {}
}
