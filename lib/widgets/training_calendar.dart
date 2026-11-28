import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'common.dart';

/// Kalender tanpa package tambahan. Pelatihan beberapa hari muncul pada
/// setiap hari dalam rentang tanggal mulai–selesai (inklusif).
class TrainingCalendar extends StatefulWidget {
  const TrainingCalendar({
    super.key,
    required this.trainings,
    required this.onOpen,
  });

  final List<Training> trainings;
  final ValueChanged<Training> onOpen;

  @override
  State<TrainingCalendar> createState() => _TrainingCalendarState();
}

class _TrainingCalendarState extends State<TrainingCalendar> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
    _month = DateTime(now.year, now.month);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Training> _events(DateTime day) => widget.trainings.where((t) {
    final first = DateTime(t.start.year, t.start.month, t.start.day);
    final last = DateTime(t.end.year, t.end.month, t.end.day);
    return !day.isBefore(first) && !day.isAfter(last);
  }).toList();

  void _moveMonth(int offset) => setState(() {
    _month = DateTime(_month.year, _month.month + offset);
    _selected = _month;
  });

  @override
  Widget build(BuildContext context) {
    final offset = _month.weekday - DateTime.monday;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final cellCount = ((offset + days) / 7).ceil() * 7;
    final events = _events(_selected);
    final today = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${fullMonthNames[_month.month - 1]} ${_month.year}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bulan sebelumnya',
                    onPressed: () => _moveMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Bulan berikutnya',
                    onPressed: () => _moveMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
                    .map(
                      (day) => Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisExtent: 48,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: cellCount,
                itemBuilder: (context, index) {
                  final number = index - offset + 1;
                  if (number < 1 || number > days) {
                    return const SizedBox.shrink();
                  }
                  final date = DateTime(_month.year, _month.month, number);
                  final daily = _events(date);
                  final selected = _sameDay(date, _selected);
                  final isToday = _sameDay(date, today);
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: '${dateLabel(date)}, ${daily.length} pelatihan',
                    child: Material(
                      color: selected
                          ? AppColors.ink
                          : isToday
                          ? AppColors.mint
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _selected = date),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$number',
                              style: TextStyle(
                                color: selected ? Colors.white : AppColors.ink,
                                fontWeight: selected || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 5,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: daily
                                    .take(3)
                                    .map(
                                      (training) => Container(
                                        width: 4,
                                        height: 4,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: selected
                                              ? AppColors.lime
                                              : statusColor(training.status),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() {
                  final now = DateTime.now();
                  _selected = DateTime(now.year, now.month, now.day);
                  _month = DateTime(now.year, now.month);
                }),
                icon: const Icon(Icons.today_outlined, size: 18),
                label: const Text('Kembali ke hari ini'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TrainingStatus.values
                    .map(
                      (s) => Pill(
                        s.label,
                        color: statusColor(s),
                        icon: Icons.circle,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        SectionHeading('Agenda ${dateLabel(_selected)}'),
        if (events.isEmpty)
          const EmptyState(
            'Tidak ada agenda',
            'Pilih tanggal bertanda titik atau ubah filter pelatihan.',
          ),
        ...events.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Icon(
                  Icons.event_outlined,
                  color: statusColor(t.status),
                ),
                title: Text(
                  t.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${t.status.label} • ${t.mode}\n${t.participantIds.length} peserta',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => widget.onOpen(t),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
