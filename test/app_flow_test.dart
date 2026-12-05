import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:talentara/app.dart';
import 'package:talentara/repositories/demo_auth_gateway.dart';
import 'package:talentara/repositories/demo_hr_repository.dart';
import 'package:talentara/state/app_state.dart';
import 'package:talentara/screens/employees_screen.dart';

void main() {
  testWidgets(
    'Login, navigasi, kalender, validasi form, dan logout membersihkan route',
    (tester) async {
      final auth = DemoAuthGateway();
      final state = AppState(auth: auth, repository: DemoHrRepository());
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Masuk ke workspace'));
      await tester.tap(find.text('Masuk ke workspace'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, tim People!'), findsOneWidget);
      for (final label in [
        'Karyawan',
        'TNA',
        'Pelatihan',
        'Laporan',
        'Beranda',
      ]) {
        await tester.tap(
          find
              .descendant(
                of: find.byType(NavigationBar),
                matching: find.text(label),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }
      await tester.tap(
        find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.text('Pelatihan'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kalender'));
      await tester.pumpAndSettle();
      expect(find.text('Komunikasi Kolaboratif'), findsOneWidget);
      await tester.tap(find.byTooltip('Bulan berikutnya'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(
        find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.text('Karyawan'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tambah karyawan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan karyawan'));
      await tester.tap(find.text('Simpan karyawan'));
      await tester.pumpAndSettle();
      expect(find.text('Wajib diisi'), findsNWidgets(2));
      expect(find.text('Masukkan email yang valid'), findsOneWidget);
      await state.logout();
      await tester.pumpAndSettle();
      expect(find.byType(EmployeeFormScreen), findsNothing);
      expect(state.employees, isEmpty);
      expect(find.text('Selamat datang, HR!'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Navigasi desktop dan ponsel kecil tidak overflow', (
    tester,
  ) async {
    final auth = DemoAuthGateway();
    final state = AppState(auth: auth, repository: DemoHrRepository());
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await auth.signIn('hr@talentara.demo', 'Demo123!');
    for (final width in [320.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Lebar $width');
      expect(
        find.byType(width >= 840 ? NavigationRail : NavigationBar),
        findsOneWidget,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
