import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'tna_screen.dart';
import 'training_form_screen.dart';
import 'trainings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active =
        state.trainings
            .where(
              (t) =>
                  t.status == TrainingStatus.scheduled ||
                  t.status == TrainingStatus.ongoing,
            )
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    return PageBody(
      children: [
        Text(
          dateLabel(DateTime.now()).toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 1.8,
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Halo, tim People!',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 5),
        const Text(
          'Langkah kecil hari ini, potensi besar esok hari.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [AppColors.ink, Color(0xFF2D6C5A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    color: AppColors.lime,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'GROWTH STARTS HERE',
                    style: TextStyle(
                      color: AppColors.lime,
                      fontSize: 10,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Pelatihan yang tepat.\nDampak yang nyata.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${state.highPriority.length} karyawan membutuhkan prioritas pengembangan. Mulai dari kebutuhan mereka.',
                style: const TextStyle(
                  color: Color(0xFFDAE9E0),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: () => onNavigate(2),
                label: const Text('Lihat analisis kebutuhan'),
                icon: const Icon(Icons.arrow_forward, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        StatTiles(
          items: [
            (
              label: 'Total karyawan',
              value: '${state.employees.length}',
              icon: Icons.people_outline,
              color: AppColors.teal,
            ),
            (
              label: 'Sudah dinilai',
              value: '${state.assessed.length}',
              icon: Icons.fact_check_outlined,
              color: AppColors.purple,
            ),
            (
              label: 'Pelatihan aktif',
              value: '${active.length}',
              icon: Icons.school_outlined,
              color: AppColors.orange,
            ),
            (
              label: 'Anggaran rencana',
              value: compactMoney(state.totalBudget),
              icon: Icons.account_balance_wallet_outlined,
              color: AppColors.teal,
            ),
          ],
        ),
        const SectionHeading('Mulai dari sini'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: () => openPage(context, const AssessmentFormScreen()),
              icon: const Icon(Icons.add_chart, size: 18),
              label: const Text('Buat asesmen TNA'),
            ),
            OutlinedButton.icon(
              onPressed: () => openPage(context, const TrainingFormScreen()),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Rencana pelatihan'),
            ),
          ],
        ),
        SectionHeading(
          'Agenda pengembangan',
          action: 'Lihat semua',
          onAction: () => onNavigate(3),
        ),
        if (active.isEmpty)
          const EmptyState(
            'Belum ada agenda',
            'Buat rencana pelatihan pertama untuk tim Anda.',
          ),
        ...active
            .take(2)
            .map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TrainingCard(training: t),
              ),
            ),
        const SectionHeading('Cakupan asesmen'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MetricBar(
                label: 'Karyawan yang sudah dinilai',
                value: state.employees.isEmpty
                    ? 0
                    : state.assessed.length / state.employees.length,
                trailing: '${state.assessed.length}/${state.employees.length}',
              ),
              const SizedBox(height: 8),
              const Text(
                'Lengkapi asesmen untuk mendapatkan peta kebutuhan tim yang lebih utuh.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            state.isDemo
                ? 'WORKSPACE DEMO  /  Semua nama dan data adalah contoh.'
                : 'Pengembangan karyawan • workspace HR Anda',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              letterSpacing: .3,
            ),
          ),
        ),
      ],
    );
  }
}
