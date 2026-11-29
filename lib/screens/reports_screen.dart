import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final finished = state.trainings
        .where((t) => t.status == TrainingStatus.completed)
        .length;
    final completion = state.trainings.isEmpty
        ? 0.0
        : finished / state.trainings.length;
    final records = state.completedResults;
    final present = records.where((r) => r.attended).length;
    final attendance = records.isEmpty ? null : present / records.length;
    final gain = state.averageImprovement;
    final needs =
        competencies
            .map(
              (c) => (
                name: c,
                count: state.assessed
                    .where(
                      (e) => e.assessment!.ratings.any(
                        (r) => r.name == c && r.gap > 0,
                      ),
                    )
                    .length,
              ),
            )
            .toList()
          ..sort((a, b) => b.count.compareTo(a.count));
    return PageBody(
      children: [
        Text(
          'Dampak pembelajaran',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 5),
        const Text(
          'Ringkasan seluruh data pada workspace ini.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        Panel(
          color: AppColors.ink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DARI BELAJAR, MENJADI LEBIH BAIK',
                style: TextStyle(
                  color: AppColors.lime,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                gain == null
                    ? 'Belum ada evaluasi'
                    : '${gain >= 0 ? '+' : ''}${numberLabel(gain)} poin',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Rata-rata selisih nilai post-test dan pre-test peserta hadir pada pelatihan yang selesai.',
                style: TextStyle(
                  color: Color(0xFFD6E7DD),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        StatTiles(
          items: [
            (
              label: 'Program selesai',
              value: '$finished/${state.trainings.length}',
              icon: Icons.task_alt,
              color: AppColors.teal,
            ),
            (
              label: 'Kehadiran tercatat',
              value: attendance == null
                  ? '—'
                  : '${(attendance * 100).toStringAsFixed(0)}%',
              icon: Icons.how_to_reg_outlined,
              color: AppColors.purple,
            ),
            (
              label: 'Anggaran rencana',
              value: compactMoney(state.totalBudget),
              icon: Icons.account_balance_wallet_outlined,
              color: AppColors.orange,
            ),
            (
              label: 'Peserta dievaluasi¹',
              value: '$present',
              icon: Icons.insights,
              color: AppColors.teal,
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
            '¹ Jumlah keikutsertaan, bukan karyawan unik. Kehadiran dihitung dari pelatihan selesai.',
            style: TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ),
        const SectionHeading('Status program'),
        Panel(
          child: Column(
            children: [
              MetricBar(
                label: 'Penyelesaian seluruh program',
                value: completion,
                trailing: '${(completion * 100).toStringAsFixed(0)}%',
              ),
              const Divider(),
              ...TrainingStatus.values.map((s) {
                final n = state.trainings.where((t) => t.status == s).length;
                return MetricBar(
                  label: s.label,
                  value: state.trainings.isEmpty
                      ? 0
                      : n / state.trainings.length,
                  trailing: '$n program',
                  color: statusColor(s),
                );
              }),
            ],
          ),
        ),
        const SectionHeading('Kompetensi yang perlu dikembangkan'),
        Panel(
          child: Column(
            children: needs
                .map(
                  (n) => MetricBar(
                    label: n.name,
                    value: state.assessed.isEmpty
                        ? 0
                        : n.count / state.assessed.length,
                    trailing: '${n.count} orang',
                    color: n == needs.first ? AppColors.orange : AppColors.teal,
                  ),
                )
                .toList(),
          ),
        ),
        const SectionHeading('Cakupan asesmen per departemen'),
        Panel(
          child: Column(
            children: departments.map((d) {
              final total = state.employees
                  .where((e) => e.department == d)
                  .length;
              final assessed = state.assessed
                  .where((e) => e.department == d)
                  .length;
              return MetricBar(
                label: d,
                value: total == 0 ? 0 : assessed / total,
                trailing: '$assessed/$total',
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              final summary =
                  'LAPORAN TALENTARA HR\nTanggal: ${dateLabel(DateTime.now())}\nKaryawan: ${state.employees.length}\nSudah dinilai: ${state.assessed.length}\nPrioritas tinggi: ${state.highPriority.length}\nProgram selesai: $finished/${state.trainings.length}\nAnggaran rencana: ${currency(state.totalBudget)}\nKehadiran pelatihan selesai: ${attendance == null ? 'belum tersedia' : '${(attendance * 100).toStringAsFixed(0)}%'}\nRata-rata perubahan nilai: ${gain == null ? 'belum tersedia' : '${numberLabel(gain)} poin'}\n\nKebutuhan kompetensi:\n${needs.map((n) => '${n.name}: ${n.count} karyawan').join('\n')}\n\n${state.isDemo ? 'Data demo sesi ini.' : 'Ringkasan data workspace HR.'} Anggaran belum menunjukkan realisasi; selisih nilai bukan ukuran dampak kerja.';
              try {
                await Clipboard.setData(ClipboardData(text: summary));
                if (context.mounted) {
                  toast(context, 'Ringkasan laporan disalin.');
                }
              } catch (_) {
                if (context.mounted) {
                  toast(
                    context,
                    'Clipboard belum tersedia pada perangkat ini.',
                  );
                }
              }
            },
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Salin ringkasan laporan'),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Peningkatan nilai tes belum membuktikan perubahan kinerja kerja. Gunakan review lanjutan dan asesmen TNA ulang untuk evaluasi berikutnya.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}
