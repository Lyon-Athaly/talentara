import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'tna_screen.dart';
import 'trainings_screen.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});
  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  String _query = '', _department = 'Semua';
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = state.employees
        .where(
          (e) =>
              (_department == 'Semua' || e.department == _department) &&
              '${e.name} ${e.role} ${e.email}'.toLowerCase().contains(
                _query.toLowerCase(),
              ),
        )
        .toList();
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Tim & karyawan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton.filled(
              onPressed: () => openPage(context, const EmployeeFormScreen()),
              tooltip: 'Tambah karyawan',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Text(
          'Kenali orang di balik pertumbuhan organisasi.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Cari nama, jabatan, atau email…',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Semua', ...departments]
                .map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(d),
                      selected: _department == d,
                      onSelected: (_) => setState(() => _department = d),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '${items.length} karyawan',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const EmptyState(
            'Karyawan tidak ditemukan',
            'Coba kata pencarian atau departemen lain.',
          ),
        ...items.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => openPage(context, EmployeeDetailScreen(id: e.id)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PersonAvatar(e),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              e.role,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                Pill(e.department),
                                if (e.assessment == null)
                                  const Pill(
                                    'Belum dinilai',
                                    color: AppColors.muted,
                                  )
                                else
                                  Pill(
                                    'TNA ${e.assessment!.priority.label}',
                                    color: priorityColor(
                                      e.assessment!.priority,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class EmployeeDetailScreen extends StatelessWidget {
  const EmployeeDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final e = state.findEmployee(id);
    if (e == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil karyawan')),
        body: const EmptyState(
          'Data tidak tersedia',
          'Kembali ke daftar untuk memuat data terbaru.',
        ),
      );
    }
    final trainings = state.trainings
        .where((t) => t.participantIds.contains(id))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil karyawan'),
        actions: [
          IconButton(
            tooltip: 'Edit karyawan',
            onPressed: () => openPage(context, EmployeeFormScreen(employee: e)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: PageBody(
        children: [
          Center(
            child: Column(
              children: [
                PersonAvatar(e, radius: 40),
                const SizedBox(height: 16),
                Text(e.name, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 5),
                Text(e.role, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 12),
                Pill(e.department),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.email),
                const SizedBox(height: 5),
                Text(
                  'ID: ${e.id}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          SectionHeading(
            'Peta kompetensi',
            action: e.assessment == null ? 'Nilai' : 'Perbarui',
            onAction: () =>
                openPage(context, AssessmentFormScreen(employeeId: id)),
          ),
          if (e.assessment == null)
            const EmptyState(
              'Belum ada asesmen',
              'Nilai kompetensi untuk mengetahui kebutuhan pelatihan.',
            )
          else ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prioritas ${e.assessment!.priority.label} • skor ${numberLabel(e.assessment!.score)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Dinilai ${dateLabel(e.assessment!.date)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...e.assessment!.ratings.map(
                    (r) => MetricBar(
                      label: r.name,
                      value: r.current / 5,
                      trailing: '${r.current} / target ${r.target}',
                      color: r.gap > 0 ? AppColors.orange : AppColors.teal,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SectionHeading('Riwayat & rencana pelatihan'),
          if (trainings.isEmpty)
            const EmptyState(
              'Belum terdaftar',
              'Pelatihan yang diikuti akan muncul di sini.',
            ),
          ...trainings.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TrainingCard(training: t),
            ),
          ),
        ],
      ),
    );
  }
}

class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({super.key, this.employee});
  final Employee? employee;
  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _role, _email;
  late String _department;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.employee?.name);
    _role = TextEditingController(text: widget.employee?.role);
    _email = TextEditingController(text: widget.employee?.email);
    _department = widget.employee?.department ?? departments.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.employee == null ? 'Tambah karyawan' : 'Edit karyawan',
      ),
    ),
    body: PageBody(
      children: [
        const Text(
          'Informasi dasar untuk memetakan pengembangan karyawan.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: requiredText,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _role,
                decoration: const InputDecoration(labelText: 'Jabatan'),
                validator: requiredText,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _department,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Departemen'),
                items: departments
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setState(() => _department = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: emailValidator,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan…' : 'Simpan karyawan'),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    setState(() => _saving = true);
    try {
      await state.saveEmployee(
        Employee(
          id: widget.employee?.id ?? state.newId('EMP'),
          revision: widget.employee?.revision ?? 0,
          name: _name.text.trim(),
          role: _role.text.trim(),
          department: _department,
          email: _email.text.trim(),
          assessment: widget.employee == null
              ? null
              : state.employee(widget.employee!.id).assessment,
        ),
      );
      if (mounted) {
        toast(context, 'Data karyawan tersimpan.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
