import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart';
import 'employees_screen.dart';
import 'tna_screen.dart';
import 'trainings_screen.dart';
import 'reports_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;
  static const _labels = ['Beranda', 'Karyawan', 'TNA', 'Pelatihan', 'Laporan'];
  static const _icons = [
    Icons.grid_view_rounded,
    Icons.people_outline_rounded,
    Icons.insights_outlined,
    Icons.school_outlined,
    Icons.bar_chart_rounded,
  ];
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final pages = [
      DashboardScreen(onNavigate: (i) => setState(() => _index = i)),
      const EmployeesScreen(),
      const TnaScreen(),
      const TrainingsScreen(),
      const ReportsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.spa_outlined,
                color: AppColors.lime,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'talentara',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.7),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengingat',
            onPressed: () => _notifications(state),
            icon: Badge(
              isLabelVisible: state.highPriority.isNotEmpty,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Profil HR',
            onPressed: () => _profile(state),
            icon: const CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.mint,
              child: Text(
                'HR',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (state.isDemo || state.syncError != null || state.fromCache)
              MaterialBanner(
                content: Text(
                  state.isDemo
                      ? 'Mode demo • data sementara, tanpa koneksi Firebase.'
                      : state.syncError ?? 'Menampilkan cache. Penyimpanan perubahan memerlukan koneksi server.',
                ),
                actions: [
                  TextButton(
                    onPressed: state.syncError != null
                        ? state.reload
                        : () => _profile(state),
                    child: Text(state.syncError != null ? 'Coba lagi' : 'Info'),
                  ),
                ],
              ),
            Expanded(
              child: Row(
                children: [
                  if (wide)
                    NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      destinations: List.generate(
                        5,
                        (i) => NavigationRailDestination(
                          icon: Icon(_icons[i]),
                          label: Text(_labels[i]),
                        ),
                      ),
                    ),
                  Expanded(
                    child: IndexedStack(
                      key: ValueKey(state.demoRevision),
                      index: _index,
                      children: pages,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: List.generate(
                5,
                (i) => NavigationDestination(
                  icon: Icon(_icons[i]),
                  label: _labels[i],
                ),
              ),
            ),
    );
  }

  void _notifications(AppState state) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Pengingat pengembangan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insights, color: AppColors.orange),
              title: Text(
                '${state.highPriority.length} karyawan dengan prioritas tinggi',
              ),
              subtitle: const Text(
                'Tinjau hasil TNA untuk menentukan tindak lanjut.',
              ),
              onTap: () {
                Navigator.pop(context);
                setState(() => _index = 2);
              },
            ),
            ...state.trainings
                .where(
                  (t) =>
                      t.status == TrainingStatus.scheduled ||
                      t.status == TrainingStatus.ongoing,
                )
                .map(
                  (t) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.event_outlined,
                      color: AppColors.teal,
                    ),
                    title: Text(t.title),
                    subtitle: Text('${dateLabel(t.start)} • ${t.status.label}'),
                    onTap: () {
                      Navigator.pop(context);
                      openPage(this.context, TrainingDetailScreen(id: t.id));
                    },
                  ),
                ),
          ],
        ),
      ),
    ),
  );

  void _profile(AppState state) {
    var checkingConnection = false;
    String? connectionResult;
    var connectionSucceeded = false;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Workspace HR',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'HR Administrator\n${state.user?.email ?? ''}',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                Panel(
                  color: AppColors.mint,
                  child: Text(
                    state.isDemo
                        ? 'Mode demo: perubahan hanya disimpan selama sesi aplikasi.'
                        : 'Workspace pribadi akun HR. Perubahan disimpan ke Cloud Firestore. ${state.fromCache ? 'Saat ini menampilkan cache.' : 'Data telah diterima dari server.'}',
                  ),
                ),
                const SizedBox(height: 16),
                if (!state.isDemo) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    enabled: !checkingConnection,
                    leading: checkingConnection
                        ? const SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(Icons.cloud_done_outlined),
                    title: Text(
                      checkingConnection
                          ? 'Sedang memeriksa koneksi…'
                          : 'Periksa koneksi database',
                    ),
                    subtitle: Text(
                      checkingConnection
                          ? 'Menunggu respons langsung dari Firestore.'
                          : 'Memeriksa akses langsung ke server.',
                    ),
                    onTap: checkingConnection
                        ? null
                        : () async {
                            setSheetState(() {
                              checkingConnection = true;
                              connectionResult = null;
                            });
                            try {
                              await state.verifyConnection();
                              if (sheetContext.mounted) {
                                setSheetState(() {
                                  checkingConnection = false;
                                  connectionSucceeded = true;
                                  connectionResult =
                                      'Koneksi server dan akses baca berhasil.';
                                });
                              }
                            } catch (error) {
                              if (sheetContext.mounted) {
                                setSheetState(() {
                                  checkingConnection = false;
                                  connectionSucceeded = false;
                                  connectionResult = error.toString();
                                });
                              }
                            }
                          },
                  ),
                  if (connectionResult != null)
                    Panel(
                      color: connectionSucceeded
                          ? AppColors.mint
                          : const Color(0xFFFFF4E8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            connectionSucceeded
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                            color: connectionSucceeded
                                ? AppColors.teal
                                : AppColors.orange,
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(connectionResult!)),
                        ],
                      ),
                    ),
                ],
                if (state.isDemo)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.restart_alt),
                    title: const Text('Reset data demo'),
                    subtitle: const Text(
                      'Menghapus perubahan sesi ini dan mengembalikan contoh.',
                    ),
                    onTap: () async {
                      if (!await confirm(
                        sheetContext,
                        'Reset data demo?',
                        'Semua karyawan, penilaian, dan pelatihan yang Anda tambahkan akan dihapus.',
                        action: 'Reset',
                      )) {
                        return;
                      }
                      try {
                        await state.resetDemo();
                        if (sheetContext.mounted && mounted) {
                          Navigator.pop(sheetContext);
                          toast(context, 'Data demo dikembalikan.');
                        }
                      } catch (error) {
                        if (sheetContext.mounted) {
                          toast(sheetContext, error.toString());
                        }
                      }
                    },
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.logout),
                  title: const Text('Keluar'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    try {
                      await state.logout();
                    } catch (error) {
                      if (mounted) toast(context, error.toString());
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
