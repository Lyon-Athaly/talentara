import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/training_calendar.dart';
import 'training_form_screen.dart';

class TrainingsScreen extends StatefulWidget {
  const TrainingsScreen({super.key});
  @override
  State<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends State<TrainingsScreen> {
  String _query = '';
  TrainingStatus? _status;
  bool _calendar = false;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items =
        state.trainings
            .where(
              (t) =>
                  (_status == null || t.status == _status) &&
                  '${t.title} ${t.competency}'.toLowerCase().contains(
                    _query.toLowerCase(),
                  ),
            )
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Ruang pelatihan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton.filled(
              tooltip: 'Tambah pelatihan',
              onPressed: () => openPage(context, const TrainingFormScreen()),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Text(
          'Rencanakan, jalankan, dan ukur pembelajaran tim.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Daftar'),
              icon: Icon(Icons.view_list_outlined),
            ),
            ButtonSegment(
              value: true,
              label: Text('Kalender'),
              icon: Icon(Icons.calendar_month_outlined),
            ),
          ],
          selected: {_calendar},
          onSelectionChanged: (values) =>
              setState(() => _calendar = values.first),
        ),
        const SizedBox(height: 18),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Cari pelatihan atau kompetensi…',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _status == null,
                  onSelected: (_) => setState(() => _status = null),
                ),
              ),
              ...TrainingStatus.values.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${items.length} program pelatihan',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (_calendar)
          TrainingCalendar(
            trainings: items,
            onOpen: (t) => openPage(context, TrainingDetailScreen(id: t.id)),
          ),
        if (!_calendar && items.isEmpty)
          const EmptyState(
            'Belum ada pelatihan',
            'Coba filter lain atau tambahkan rencana baru.',
          ),
        if (!_calendar)
          ...items.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TrainingCard(training: t),
            ),
          ),
      ],
    );
  }
}

class TrainingCard extends StatelessWidget {
  const TrainingCard({super.key, required this.training});
  final Training training;
  @override
  Widget build(BuildContext context) {
    final t = training;
    return Card(
      child: InkWell(
        onTap: () => openPage(context, TrainingDetailScreen(id: t.id)),
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.menu_book_outlined,
                      color: AppColors.teal,
                      size: 23,
                    ),
                  ),
                  const Spacer(),
                  Pill(t.status.label, color: statusColor(t.status)),
                ],
              ),
              const SizedBox(height: 16),
              Text(t.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                t.competency,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _smallInfo(Icons.event_outlined, dateLabel(t.start)),
                  _smallInfo(Icons.location_on_outlined, t.mode),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.people_outline,
                    color: AppColors.muted,
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${t.participantIds.length}/${t.capacity} peserta',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Text(
                    compactMoney(t.budget),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: AppColors.teal,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallInfo(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.muted),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ],
  );
}

class TrainingDetailScreen extends StatefulWidget {
  const TrainingDetailScreen({super.key, required this.id});
  final String id;
  @override
  State<TrainingDetailScreen> createState() => _TrainingDetailScreenState();
}

class _TrainingDetailScreenState extends State<TrainingDetailScreen> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final matches = state.trainings.where((t) => t.id == widget.id);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pelatihan')),
        body: const EmptyState(
          'Draf telah dihapus',
          'Kembali ke daftar pelatihan.',
        ),
      );
    }
    final t = matches.first;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail pelatihan'),
        actions: [
          if (t.status == TrainingStatus.draft)
            IconButton(
              tooltip: 'Edit draf',
              onPressed: () =>
                  openPage(context, TrainingFormScreen(training: t)),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: PageBody(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill(t.status.label, color: statusColor(t.status)),
              Pill(t.mode),
            ],
          ),
          const SizedBox(height: 16),
          Text(t.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            t.competency,
            style: const TextStyle(
              color: AppColors.teal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(t.description),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              children: [
                _detail(
                  Icons.event_outlined,
                  'Jadwal',
                  '${dateLabel(t.start)} – ${dateLabel(t.end)}',
                ),
                _detail(
                  Icons.location_on_outlined,
                  'Lokasi / ruang',
                  t.location,
                ),
                _detail(Icons.business_outlined, 'Penyelenggara', t.provider),
                _detail(
                  Icons.wallet_outlined,
                  'Anggaran rencana',
                  currency(t.budget),
                ),
                _detail(
                  Icons.people_outline,
                  'Peserta',
                  '${t.participantIds.length} dari ${t.capacity} kursi',
                ),
              ],
            ),
          ),
          const SectionHeading('Perjalanan pelatihan'),
          Panel(
            child: Column(
              children: TrainingStatus.values
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(
                            s.index <= t.status.index
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 20,
                            color: s.index <= t.status.index
                                ? AppColors.teal
                                : AppColors.line,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.label,
                              style: TextStyle(
                                fontWeight: s == t.status
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                                color: s.index <= t.status.index
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                          if (s == t.status) ...[
                            const SizedBox(width: 8),
                            const Pill('Saat ini'),
                          ],
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SectionHeading('Peserta & evaluasi'),
          Text(
            t.status == TrainingStatus.ongoing
                ? 'Ketuk peserta untuk mencatat kehadiran serta nilai pre-test dan post-test (0–100).'
                : t.status == TrainingStatus.completed
                ? 'Hasil evaluasi tersimpan. Lakukan asesmen TNA ulang untuk menilai perubahan kompetensi.'
                : 'Evaluasi dapat diisi setelah pelatihan dimulai.',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (t.participantIds.isEmpty)
            const EmptyState(
              'Belum ada peserta',
              'Edit draf untuk memilih peserta sebelum menjadwalkan.',
            ),
          ...t.participantIds.map((id) {
            final e = state.findEmployee(id), r = t.results[id];
            if (e == null) {
              return const ListTile(
                leading: Icon(Icons.person_off_outlined),
                title: Text('Karyawan tidak tersedia'),
                subtitle: Text('Periksa data peserta pada database.'),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  leading: PersonAvatar(e, radius: 20),
                  title: Text(
                    e.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    r == null
                        ? 'Belum ada evaluasi'
                        : !r.attended
                        ? 'Tidak hadir'
                        : 'Pre ${numberLabel(r.before!)} → Post ${numberLabel(r.after!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  trailing: t.status == TrainingStatus.ongoing
                      ? const Icon(Icons.edit_outlined, size: 19)
                      : r?.attended == true
                      ? const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.teal,
                          size: 20,
                        )
                      : null,
                  onTap: t.status == TrainingStatus.ongoing && !_busy
                      ? () => openPage(
                          context,
                          EvaluationScreen(trainingId: t.id, employeeId: id),
                        )
                      : null,
                ),
              ),
            );
          }),
          const SizedBox(height: 18),
          if (t.status != TrainingStatus.completed)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _advance(state, t),
                icon: Icon(
                  t.status == TrainingStatus.ongoing
                      ? Icons.check
                      : Icons.arrow_forward,
                ),
                label: Text(
                  _busy
                      ? 'Menyimpan…'
                      : switch (t.status) {
                          TrainingStatus.draft => 'Jadwalkan pelatihan',
                          TrainingStatus.scheduled => 'Mulai pelatihan',
                          _ => 'Selesaikan pelatihan',
                        },
                ),
              ),
            ),
          if (t.status == TrainingStatus.draft)
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                onPressed: _busy ? null : () => _delete(state, t),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus draf'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _detail(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.teal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    ),
  );
  Future<void> _advance(AppState state, Training t) async {
    if (t.status == TrainingStatus.ongoing && !t.canComplete) {
      toast(
        context,
        'Lengkapi kehadiran dan nilai peserta yang hadir terlebih dahulu.',
      );
      return;
    }
    if (t.participantIds.isEmpty) {
      toast(context, 'Tambahkan peserta melalui Edit draf.');
      return;
    }
    if (!await confirm(
      context,
      'Ubah status pelatihan?',
      'Status menjadi ${TrainingStatus.values[t.status.index + 1].label.toLowerCase()}. ${t.status == TrainingStatus.ongoing ? 'Evaluasi akan dikunci setelah pelatihan selesai.' : 'Status diubah secara manual oleh HR dalam demo ini.'}',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await state.advanceTraining(t.id, expectedRevision: t.revision);
      if (mounted) toast(context, 'Status pelatihan diperbarui.');
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(AppState state, Training t) async {
    if (!await confirm(
      context,
      'Hapus draf?',
      'Draf ${t.title} akan dihapus dari workspace Anda.',
      action: 'Hapus',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await state.deleteDraft(t.id, expectedRevision: t.revision);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class EvaluationScreen extends StatefulWidget {
  const EvaluationScreen({
    super.key,
    required this.trainingId,
    required this.employeeId,
  });
  final String trainingId, employeeId;
  @override
  State<EvaluationScreen> createState() => _EvaluationScreenState();
}

class _EvaluationScreenState extends State<EvaluationScreen> {
  final _form = GlobalKey<FormState>();
  final _before = TextEditingController(), _after = TextEditingController();
  bool _attended = true, _saving = false, _initialized = false;
  int _expectedRevision = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final training = AppScope.of(context).training(widget.trainingId);
      _expectedRevision = training.revision;
      final r = training.results[widget.employeeId];
      _attended = r?.attended ?? true;
      _before.text = r?.before?.toString() ?? '';
      _after.text = r?.after?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _before.dispose();
    _after.dispose();
    super.dispose();
  }

  String? _scoreValidator(String? v) {
    final n = double.tryParse(v ?? '');
    return n == null || !n.isFinite || n < 0 || n > 100
        ? 'Nilai harus 0 sampai 100'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context),
        e = AppScope.of(context).employee(widget.employeeId);
    return Scaffold(
      appBar: AppBar(title: const Text('Evaluasi peserta')),
      body: PageBody(
        children: [
          Text(e.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            state.training(widget.trainingId).title,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 24),
          Form(
            key: _form,
            child: Column(
              children: [
                Panel(
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Peserta hadir'),
                    subtitle: Text(
                      _attended
                          ? 'Isi nilai sebelum dan sesudah pelatihan.'
                          : 'Nilai tidak diperlukan untuk peserta yang absen.',
                    ),
                    value: _attended,
                    onChanged: (v) => setState(() => _attended = v),
                  ),
                ),
                const SizedBox(height: 20),
                if (_attended) ...[
                  TextFormField(
                    controller: _before,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Nilai pre-test (0–100)',
                    ),
                    validator: _scoreValidator,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _after,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Nilai post-test (0–100)',
                    ),
                    validator: _scoreValidator,
                  ),
                  const SizedBox(height: 24),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Menyimpan…' : 'Simpan evaluasi'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    setState(() => _saving = true);
    try {
      await state.saveResult(
        widget.trainingId,
        widget.employeeId,
        LearningResult(
          attended: _attended,
          before: _attended ? double.parse(_before.text) : null,
          after: _attended ? double.parse(_after.text) : null,
        ),
        expectedRevision: _expectedRevision,
      );
      if (mounted) {
        toast(context, 'Evaluasi tersimpan.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
