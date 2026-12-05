// Uji opt-in. Memerlukan Functions dan Rules terbaru sudah dideploy.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:talentara/backend/firebase_bootstrap.dart';
import 'package:talentara/backend/firestore_hr_repository.dart';
import 'package:talentara/backend/firestore_notification_repository.dart';
import 'package:talentara/data/models.dart';
import 'package:talentara/repositories/auth_gateway.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('RUN_NOTIFICATION_INTEGRATION');

  testWidgets('Firestore trigger membuat output notifikasi dan status baca', (
    tester,
  ) async {
    const email = String.fromEnvironment('TEST_EMAIL');
    const password = String.fromEnvironment('TEST_PASSWORD');
    expect(email, isNotEmpty);
    expect(password, isNotEmpty);

    await FirebaseBootstrap.initialize();
    final auth = FirebaseAuth.instance;
    final credential = await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final firebaseUser = credential.user!;
    expect(firebaseUser.emailVerified, isTrue);
    final uid = firebaseUser.uid;
    final db = FirebaseFirestore.instance;
    final hr = FirestoreHrRepository(firestore: db);
    final notifications = FirestoreNotificationRepository(firestore: db);
    final id = 'UJI_NOTIF_${DateTime.now().microsecondsSinceEpoch}';

    try {
      await notifications.syncUserProfile(
        AppUser(
          uid: uid,
          email: firebaseUser.email!,
          displayName: firebaseUser.displayName ?? 'Penguji',
          photoUrl: firebaseUser.photoURL ?? '',
          emailVerified: firebaseUser.emailVerified,
          providerIds: firebaseUser.providerData
              .map((provider) => provider.providerId)
              .toList(growable: false),
        ),
      );
      await hr.saveTrainingDraft(
        uid,
        Training(
          id: id,
          title: '$id Pelatihan',
          competency: 'Analisis Data',
          provider: 'Penguji',
          location: 'Ruang Uji',
          mode: 'Offline',
          description: 'Memicu notifikasi integrasi',
          start: DateTime(2027, 1, 1),
          end: DateTime(2027, 1, 2),
          budget: 100000,
          capacity: 1,
          participantIds: const [],
        ),
      );

      QueryDocumentSnapshot<Map<String, dynamic>>? found;
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (DateTime.now().isBefore(deadline) && found == null) {
        final result = await db
            .collection('workspaces')
            .doc(uid)
            .collection('notifications')
            .where('entityId', isEqualTo: id)
            .limit(1)
            .get(const GetOptions(source: Source.server));
        if (result.docs.isNotEmpty) {
          found = result.docs.first;
        } else {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
      expect(found, isNotNull, reason: 'Cloud Function belum membuat notifikasi.');
      final notificationDoc = found!;
      expect(notificationDoc.data()['kind'], 'training');

      await notifications.markRead(uid, notificationDoc.id);
      final reread = await notificationDoc.reference.get(
        const GetOptions(source: Source.server),
      );
      expect(reread.data()!['readAt'], isA<Timestamp>());
      await hr.deleteDraft(uid, id, 1);
      debugPrint('HASIL NOTIFIKASI FIREBASE: LULUS; entityId=$id');
    } finally {
      await auth.signOut();
    }
  }, skip: !enabled);
}
