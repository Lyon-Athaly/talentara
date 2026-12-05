import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'training_form_screen.dart';

class TnaScreen extends StatefulWidget {
  const TnaScreen({super.key});
  @override
  State<TnaScreen> createState() => _TnaScreenState();
}

class _TnaScreenState extends State<TnaScreen> {
  String _filter = 'Semua';
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items =
        state.employees
            .where(
              (e) =>
                  _filter == 'Semua' ||
                  (_filter == 'Belum dinilai'
                      ? e.assessment == null
                      : e.assessment?.priority.label == _filter),
            )
            .toList()
          ..sort(
            (a, b) => (b.assessment?.score ?? -1).compareTo(
              a.assessment?.score ?? -1,
            ),
          );
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Analisis kebutuhan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton.filled(
              tooltip: 'Buat asesmen',
              onPressed: () => openPage(context, const AssessmentFormScreen()),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Text(
          'Training Needs Analysis',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        Panel(
          color: AppColors.mint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.track_changes_outlined, color: AppColors.teal),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Temukan ruang untuk bertumbuh',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Bandingkan kompetensi saat ini dengan target jabatan. Gunakan hasilnya sebagai dasar diskusi dan rencana pengembangan.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const _MethodDialog(),
                ),
                icon: const Icon(Icons.info_outline, size: 17),
                label: const Text('Cara membaca skor'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        StatTiles(
          items: [
            (
              label: 'Prioritas tinggi',
              value: '${state.highPriority.length}',
              icon: Icons.priority_high_rounded,
              color: AppColors.orange,
            ),
            (
              label: 'Belum dinilai',
              value: '${state.employees.length - state.assessed.length}',
              icon: Icons.pending_actions,
              color: AppColors.purple,
            ),
          ],
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Semua', 'Tinggi', 'Sedang', 'Rendah', 'Belum dinilai']
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          const EmptyState(
            'Belum ada hasil',
            'Pilih filter lain atau mulai asesmen baru.',
          ),
        ...items.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PersonAvatar(e),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              e.department,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (e.assessment != null)
                        Pill(
                          e.assessment!.priority.label,
                          color: priorityColor(e.assessment!.priority),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (e.assessment == null)
                    const Text(
                      'Mulai asesmen untuk memetakan kebutuhan pelatihan.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    )
                  else ...[
                    MetricBar(
                      label: 'Skor kebutuhan',
                      value: e.assessment!.score / 100,
                      trailing: '${numberLabel(e.assessment!.score)} / 100',
                      color: priorityColor(e.assessment!.priority),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.assessment!.gaps.isEmpty
                          ? 'Semua kompetensi memenuhi target.'
                          : 'Fokus: ${e.assessment!.gaps.take(2).map((r) => r.name).join(' & ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => openPage(
                        context,
                        e.assessment == null
                            ? AssessmentFormScreen(employeeId: e.id)
                            : TnaDetailScreen(employeeId: e.id),
                      ),
                      label: Text(
                        e.assessment == null
                            ? 'Mulai asesmen'
                            : 'Lihat analisis',
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 17),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MethodDialog extends StatelessWidget {
  const _MethodDialog();
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Cara menghitung TNA'),
    content: const SingleChildScrollView(
      child: Text(
        'Skala kompetensi: 1 (dasar) hingga 5 (mahir). Bobot kepentingan: 1 (rendah) hingga 5 (sangat penting).\n\nGap = maks(0, target − aktual).\nSkor kompetensi = gap / 4 × bobot / 5 × 100.\nSkor karyawan = Σ(gap × bobot) / (4 × Σbobot) × 100.\n\nPrioritas: tinggi ≥50; sedang ≥25 sampai <50; rendah <25.\n\nRumus dan ambang ini adalah aturan demo yang dapat disesuaikan, bukan standar TNA universal. Kebutuhan organisasi dan bukti kinerja perlu ditinjau HR; gap tidak selalu harus diselesaikan melalui pelatihan.',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Mengerti'),
      ),
    ],
  );
}

class TnaDetailScreen extends StatelessWidget {
  const TnaDetailScreen({super.key, required this.employeeId});
  final String employeeId;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final e = state.findEmployee(employeeId);
    final a = e?.assessment;
    if (e == null || a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hasil analisis TNA')),
        body: const EmptyState(
          'Asesmen tidak tersedia',
          'Kembali ke daftar dan pilih karyawan kembali.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil analisis TNA'),
        actions: [
          IconButton(
            tooltip: 'Perbarui asesmen',
            onPressed: () =>
                openPage(context, AssessmentFormScreen(employeeId: employeeId)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: PageBody(
        children: [
          Row(
            children: [
              PersonAvatar(e, radius: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      '${e.role} • ${e.department}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Panel(
            color: AppColors.mint,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Skor kebutuhan pengembangan',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${numberLabel(a.score)} / 100',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                Pill(a.priority.label, color: priorityColor(a.priority)),
              ],
            ),
          ),
          const SectionHeading('Tujuan organisasi'),
          Text(a.objective),
          const SectionHeading('Dasar penilaian'),
          Text(a.evidence),
          const SizedBox(height: 8),
          Text(
            'Asesmen terbaru: ${dateLabel(a.date)}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SectionHeading('Gap kompetensi'),
          Panel(
            padding: const EdgeInsets.all(8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 22,
                headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  fontSize: 12,
                ),
                columns: const [
                  DataColumn(label: Text('Kompetensi')),
                  DataColumn(label: Text('Aktual'), numeric: true),
                  DataColumn(label: Text('Target'), numeric: true),
                  DataColumn(label: Text('Bobot'), numeric: true),
                  DataColumn(label: Text('Gap'), numeric: true),
                ],
                rows: a.ratings
                    .map(
                      (r) => DataRow(
                        cells: [
                          DataCell(
                            Text(r.name, style: const TextStyle(fontSize: 12)),
                          ),
                          DataCell(Text('${r.current}')),
                          DataCell(Text('${r.target}')),
                          DataCell(Text('${r.importance}')),
                          DataCell(
                            Text(
                              '${r.gap}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: r.gap > 0
                                    ? AppColors.orange
                                    : AppColors.teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SectionHeading('Rekomendasi pengembangan'),
          if (a.gaps.isEmpty)
            const EmptyState(
              'Target sudah tercapai',
              'Pertimbangkan pengayaan atau target baru saat review berikutnya.',
            ),
          ...a.gaps.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gap ${r.gap} • skor kompetensi ${numberLabel(r.score)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Pertimbangkan workshop dan praktik terarah, lalu lakukan asesmen ulang.',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => openPage(
                        context,
                        TrainingFormScreen(
                          initialCompetency: r.name,
                          initialParticipants: [employeeId],
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Rencanakan pelatihan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AssessmentFormScreen extends StatefulWidget {
  const AssessmentFormScreen({super.key, this.employeeId});
  final String? employeeId;
  @override
  State<AssessmentFormScreen> createState() => _AssessmentFormScreenState();
}

class _AssessmentFormScreenState extends State<AssessmentFormScreen> {
  final _form = GlobalKey<FormState>();
  final _objective = TextEditingController(),
      _evidence = TextEditingController();
  String? _employeeId;
  int _employeeRevision = 0;
  List<SkillRating> _ratings = [];
  bool _initialized = false, _saving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final state = AppScope.of(context);
      if (state.employees.isNotEmpty) {
        _select(widget.employeeId ?? state.employees.first.id, state);
      }
    }
  }

  void _select(String id, AppState state) {
    _employeeId = id;
    final employee = state.employee(id);
    _employeeRevision = employee.revision;
    final a = employee.assessment;
    _objective.text = a?.objective ?? '';
    _evidence.text = a?.evidence ?? '';
    _ratings = a == null
        ? [
            const SkillRating(
              name: 'Analisis Data',
              current: 2,
              target: 4,
              importance: 4,
            ),
          ]
        : [...a.ratings];
  }

  @override
  void dispose() {
    _objective.dispose();
    _evidence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.employees.isEmpty ||
        state.findEmployee(_employeeId ?? '') == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Asesmen TNA')),
        body: const EmptyState(
          'Tambahkan karyawan dahulu',
          'Buka menu Karyawan untuk membuat data karyawan.',
        ),
      );
    }
    final score = Assessment(
      ratings: _ratings,
      objective: '',
      evidence: '',
      date: DateTime.now(),
    ).score;
    return Scaffold(
      appBar: AppBar(title: const Text('Asesmen kompetensi')),
      body: PageBody(
        children: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Orang & konteks',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _employeeId,
                  decoration: const InputDecoration(labelText: 'Karyawan'),
                  isExpanded: true,
                  items: state.employees
                      .map(
                        (e) =>
                            DropdownMenuItem(value: e.id, child: Text(e.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _select(v!, state)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _objective,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Tujuan organisasi / tim',
                    hintText: 'Contoh: meningkatkan akurasi laporan bulanan',
                  ),
                  validator: requiredText,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _evidence,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Dasar penilaian / bukti kinerja',
                    hintText:
                        'Contoh: hasil review atasan dan sampel pekerjaan',
                  ),
                  validator: requiredText,
                ),
                const SectionHeading('2. Kompetensi jabatan'),
                const Text(
                  'Aktual & target: 1 dasar → 5 mahir. Bobot: 1 rendah → 5 sangat penting.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 14),
                ...List.generate(_ratings.length, (i) => _ratingCard(i)),
                if (_ratings.length < competencies.length)
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _ratings.add(
                        SkillRating(
                          name: competencies.firstWhere(
                            (c) => !_ratings.any((r) => r.name == c),
                          ),
                          current: 2,
                          target: 4,
                          importance: 3,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah kompetensi'),
                  ),
                const SizedBox(height: 20),
                Panel(
                  color: AppColors.mint,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Skor kebutuhan: ${numberLabel(score)}'),
                      ),
                      Pill(
                        priorityFor(score).label,
                        color: priorityColor(priorityFor(score)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (state.employee(_employeeId!).assessment != null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Menyimpan akan mengganti asesmen terbaru karyawan ini.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(
                      _saving ? 'Menyimpan…' : 'Simpan hasil asesmen',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingCard(int i) {
    final r = _ratings[i];
    void update({String? name, int? current, int? target, int? importance}) =>
        setState(
          () => _ratings[i] = SkillRating(
            name: name ?? r.name,
            current: current ?? r.current,
            target: target ?? r.target,
            importance: importance ?? r.importance,
          ),
        );
    Widget level(String label, int value, ValueChanged<int> onChanged) =>
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('${_employeeId}_${i}_${label}_$value'),
            initialValue: value,
            decoration: InputDecoration(
              labelText: label,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            items: List.generate(
              5,
              (j) => DropdownMenuItem(value: j + 1, child: Text('${j + 1}')),
            ),
            onChanged: (v) => onChanged(v!),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('${_employeeId}_${i}_${r.name}'),
                    initialValue: r.name,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kompetensi'),
                    items: competencies
                        .where(
                          (c) =>
                              c == r.name || !_ratings.any((x) => x.name == c),
                        )
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => update(name: v!),
                  ),
                ),
                if (_ratings.length > 1)
                  IconButton(
                    tooltip: 'Hapus kompetensi',
                    onPressed: () => setState(() => _ratings.removeAt(i)),
                    icon: const Icon(Icons.close, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                level('Aktual', r.current, (v) => update(current: v)),
                const SizedBox(width: 8),
                level('Target', r.target, (v) => update(target: v)),
                const SizedBox(width: 8),
                level('Bobot', r.importance, (v) => update(importance: v)),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Gap kompetensi: ${r.gap}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    setState(() => _saving = true);
    try {
      await state.saveEmployee(
        state
            .employee(_employeeId!)
            .copyWith(
              revision: _employeeRevision,
              assessment: Assessment(
                ratings: [..._ratings],
                objective: _objective.text.trim(),
                evidence: _evidence.text.trim(),
                date: DateTime.now(),
              ),
            ),
      );
      if (mounted) {
        toast(context, 'Asesmen tersimpan.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
