import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class TrainingFormScreen extends StatefulWidget {
  const TrainingFormScreen({
    super.key,
    this.training,
    this.initialCompetency,
    this.initialParticipants = const [],
  });
  final Training? training;
  final String? initialCompetency;
  final List<String> initialParticipants;
  @override
  State<TrainingFormScreen> createState() => _TrainingFormScreenState();
}

class _TrainingFormScreenState extends State<TrainingFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title,
      _provider,
      _location,
      _description,
      _budget,
      _capacity;
  late String _competency, _mode;
  late DateTime _start, _end;
  late Set<String> _participants;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    final t = widget.training;
    _title = TextEditingController(
      text:
          t?.title ??
          (widget.initialCompetency == null
              ? ''
              : 'Pengembangan ${widget.initialCompetency}'),
    );
    _provider = TextEditingController(
      text: t?.provider ?? 'Internal Learning Team',
    );
    _location = TextEditingController(text: t?.location);
    _description = TextEditingController(text: t?.description);
    _budget = TextEditingController(text: t?.budget.toStringAsFixed(0) ?? '0');
    _capacity = TextEditingController(text: '${t?.capacity ?? 10}');
    _competency =
        t?.competency ?? widget.initialCompetency ?? competencies.first;
    _mode = t?.mode ?? 'Offline';
    final now = DateTime.now();
    _start =
        t?.start ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
    _end = t?.end ?? _start;
    _participants = (t?.participantIds ?? widget.initialParticipants).toSet();
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _provider,
      _location,
      _description,
      _budget,
      _capacity,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final recommended = state.employees
        .where(
          (e) =>
              e.assessment?.ratings.any(
                (r) => r.name == _competency && r.gap > 0,
              ) ??
              false,
        )
        .map((e) => e.id)
        .toSet();
    final candidates = [...state.employees]
      ..sort(
        (a, b) => (recommended.contains(b.id) ? 1 : 0).compareTo(
          recommended.contains(a.id) ? 1 : 0,
        ),
      );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.training == null ? 'Rencana pelatihan' : 'Edit draf pelatihan',
        ),
      ),
      body: PageBody(
        children: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Pill(
                  'LANGKAH BARU UNTUK TIM',
                  icon: Icons.school_outlined,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Nama pelatihan',
                  ),
                  validator: requiredText,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _competency,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Fokus kompetensi',
                  ),
                  items: competencies
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _competency = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Tujuan & materi pelatihan',
                  ),
                  validator: requiredText,
                ),
                const SectionHeading('Pelaksanaan'),
                TextFormField(
                  controller: _provider,
                  decoration: const InputDecoration(
                    labelText: 'Penyelenggara / trainer',
                  ),
                  validator: requiredText,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _mode,
                  decoration: const InputDecoration(labelText: 'Metode'),
                  items: ['Offline', 'Online', 'Hybrid']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _mode = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _location,
                  decoration: InputDecoration(
                    labelText: _mode == 'Online'
                        ? 'Platform / informasi ruang daring'
                        : 'Lokasi pelatihan',
                  ),
                  validator: requiredText,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(Icons.event, size: 18),
                      label: Text('Mulai: ${dateLabel(_start)}'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(Icons.event_available, size: 18),
                      label: Text('Selesai: ${dateLabel(_end)}'),
                    ),
                  ],
                ),
                const SectionHeading('Anggaran & kapasitas'),
                TextFormField(
                  controller: _budget,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total anggaran (Rp)',
                    helperText: 'Anggaran rencana, bukan realisasi. Angka tanpa titik/koma.',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n < 0
                        ? 'Masukkan anggaran yang valid'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _capacity,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kapasitas peserta (1–50)',
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    return n == null || n < 1 || n > 50
                        ? 'Masukkan kapasitas 1–50 peserta'
                        : n < _participants.length
                        ? 'Kapasitas lebih kecil dari jumlah peserta'
                        : null;
                  },
                ),
                SectionHeading('Peserta (${_participants.length})'),
                const Text(
                  'Karyawan dengan gap pada kompetensi terpilih ditandai sebagai rekomendasi TNA.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                if (recommended.isNotEmpty)
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _participants.addAll(recommended)),
                    icon: const Icon(Icons.playlist_add_check),
                    label: Text(
                      'Pilih rekomendasi TNA (${recommended.length})',
                    ),
                  ),
                if (candidates.isEmpty)
                  const Text(
                    'Belum ada karyawan. Draf dapat disimpan tanpa peserta.',
                  ),
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: candidates
                        .map(
                          (e) => CheckboxListTile(
                            value: _participants.contains(e.id),
                            onChanged: (v) => setState(() {
                              if (v!) {
                                _participants.add(e.id);
                              } else {
                                _participants.remove(e.id);
                              }
                            }),
                            title: Text(
                              e.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${e.department}${recommended.contains(e.id) ? ' • Rekomendasi TNA' : ''}',
                              style: TextStyle(
                                fontSize: 11,
                                color: recommended.contains(e.id)
                                    ? AppColors.teal
                                    : AppColors.muted,
                              ),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            dense: true,
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Menyimpan…' : 'Simpan sebagai draf'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(bool start) async {
    final initial = start ? _start : _end;
    final first = DateTime(DateTime.now().year - 5);
    final last = DateTime(DateTime.now().year + 10, 12, 31);
    final chosen = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first)
          ? first
          : initial.isAfter(last)
          ? last
          : initial,
      firstDate: first,
      lastDate: last,
      helpText: start ? 'Tanggal mulai' : 'Tanggal selesai',
    );
    if (chosen != null && mounted) {
      setState(() {
        if (start) {
          _start = chosen;
          if (_end.isBefore(_start)) _end = _start;
        } else {
          _end = chosen;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_end.isBefore(_start)) {
      toast(context, 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }
    final state = AppScope.of(context);
    setState(() => _saving = true);
    try {
      await state.saveTraining(
        Training(
          id: widget.training?.id ?? state.newId('TRN'),
          revision: widget.training?.revision ?? 0,
          title: _title.text.trim(),
          competency: _competency,
          provider: _provider.text.trim(),
          location: _location.text.trim(),
          mode: _mode,
          description: _description.text.trim(),
          start: _start,
          end: _end,
          budget: double.parse(_budget.text),
          capacity: int.parse(_capacity.text),
          participantIds: _participants.toList(),
        ),
      );
      if (mounted) {
        toast(context, 'Draf pelatihan tersimpan.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
