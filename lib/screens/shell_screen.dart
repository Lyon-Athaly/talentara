import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/notification_models.dart';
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
              isLabelVisible: state.unreadNotifications > 0,
              label: Text(
                state.unreadNotifications > 99
                    ? '99+'
                    : '${state.unreadNotifications}',
              ),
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
            if (state.foregroundPush != null)
              MaterialBanner(
                leading: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.teal,
                ),
                content: Text(
                  '${state.foregroundPush!.title}\n${state.foregroundPush!.body}',
                ),
                actions: [
                  TextButton(
                    onPressed: () => _notifications(state),
                    child: const Text('Lihat'),
                  ),
                  TextButton(
                    onPressed: state.clearForegroundPush,
                    child: const Text('Tutup'),
                  ),
                ],
              ),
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
    builder: (sheetContext) => AnimatedBuilder(
      animation: state,
      builder: (sheetContext, _) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .82,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Notifikasi',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                  ),
                  if (state.unreadNotifications > 0)
                    TextButton(
                      onPressed: () async {
                        try {
                          await state.markAllNotificationsRead();
                        } catch (error) {
                          if (sheetContext.mounted) {
                            toast(sheetContext, error.toString());
                          }
                        }
                      },
                      child: const Text('Tandai semua dibaca'),
                    ),
                ],
              ),
              Text(
                '${state.unreadNotifications} belum dibaca',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              if (state.notificationError != null) ...[
                const SizedBox(height: 14),
                Panel(
                  color: const Color(0xFFFFF4E8),
                  child: Text(state.notificationError!),
                ),
              ],
              const SizedBox(height: 12),
              if (state.notifications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Belum ada notifikasi Firebase pada akun ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              ...state.notifications.map(
                (notification) => Card(
                  color: notification.isRead ? null : AppColors.mint,
                  child: ListTile(
                    leading: Icon(
                      _notificationIcon(notification.kind),
                      color: notification.isRead
                          ? AppColors.muted
                          : AppColors.teal,
                    ),
                    title: Text(
                      notification.title,
                      style: TextStyle(
                        fontWeight: notification.isRead
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${notification.body}\n${dateLabel(notification.createdAt)}',
                    ),
                    isThreeLine: true,
                    onTap: () => _openNotification(
                      sheetContext,
                      state,
                      notification,
                    ),
                  ),
                ),
              ),
              const SectionHeading('Pengingat dari data saat ini'),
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
                  Navigator.pop(sheetContext);
                  setState(() => _index = 2);
                },
              ),
              ...state.trainings
                  .where(
                    (training) =>
                        training.status == TrainingStatus.scheduled ||
                        training.status == TrainingStatus.ongoing,
                  )
                  .map(
                    (training) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.event_outlined,
                        color: AppColors.teal,
                      ),
                      title: Text(training.title),
                      subtitle: Text(
                        '${dateLabel(training.start)} • ${training.status.label}',
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        openPage(
                          context,
                          TrainingDetailScreen(id: training.id),
                        );
                      },
                    ),
                  ),
            ],
          ),
        ),
      ),
    ),
  );

  IconData _notificationIcon(NotificationKind kind) => switch (kind) {
    NotificationKind.account => Icons.verified_user_outlined,
    NotificationKind.employee => Icons.person_outline,
    NotificationKind.assessment => Icons.insights_outlined,
    NotificationKind.training => Icons.school_outlined,
    NotificationKind.system => Icons.info_outline,
  };

  Future<void> _openNotification(
    BuildContext sheetContext,
    AppState state,
    AppNotification notification,
  ) async {
    if (!notification.isRead) {
      try {
        await state.markNotificationRead(notification.id);
      } catch (error) {
        if (sheetContext.mounted) toast(sheetContext, error.toString());
      }
    }
    if (!sheetContext.mounted) return;
    Navigator.pop(sheetContext);
    if (!mounted) return;
    if (notification.route == 'employees') {
      setState(() => _index = 1);
    } else if (notification.route == 'tna') {
      setState(() => _index = 2);
    } else if (notification.route == 'training') {
      final id = notification.entityId;
      if (id != null && state.trainings.any((item) => item.id == id)) {
        await openPage(context, TrainingDetailScreen(id: id));
      } else {
        setState(() => _index = 3);
      }
    } else if (notification.route == 'reports') {
      setState(() => _index = 4);
    }
  }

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
                  '${state.user?.displayName.isNotEmpty == true ? state.user!.displayName : 'HR Administrator'}\n'
                  '${state.user?.email ?? ''}',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Pill(
                      state.user?.emailVerified == true
                          ? 'EMAIL TERVERIFIKASI'
                          : 'EMAIL BELUM TERVERIFIKASI',
                      color: state.user?.emailVerified == true
                          ? AppColors.teal
                          : AppColors.orange,
                      icon: state.user?.emailVerified == true
                          ? Icons.verified_outlined
                          : Icons.warning_amber_outlined,
                    ),
                    if (!state.isDemo)
                      Pill(
                        'PUSH ${state.notificationPermission.label.toUpperCase()}',
                        color:
                            state.notificationPermission ==
                                    PushPermissionStatus.authorized ||
                                state.notificationPermission ==
                                    PushPermissionStatus.provisional
                            ? AppColors.teal
                            : AppColors.muted,
                        icon: Icons.notifications_outlined,
                      ),
                  ],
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
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Aktifkan notifikasi perangkat'),
                    subtitle: Text(
                      'Status saat ini: ${state.notificationPermission.label}',
                    ),
                    onTap: () async {
                      try {
                        final status = await state.enableNotifications();
                        if (sheetContext.mounted) {
                          setSheetState(() {});
                          toast(
                            sheetContext,
                            status == PushPermissionStatus.authorized ||
                                    status == PushPermissionStatus.provisional
                                ? 'Notifikasi perangkat berhasil diaktifkan.'
                                : 'Izin notifikasi belum diberikan.',
                          );
                        }
                      } catch (error) {
                        if (sheetContext.mounted) {
                          toast(sheetContext, error.toString());
                        }
                      }
                    },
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
