import 'models.dart';

List<Employee> demoEmployees(DateTime now) {
  Assessment assessment(int a, int b, int c) => Assessment(
    ratings: [
      SkillRating(name: 'Analisis Data', current: a, target: 5, importance: 5),
      SkillRating(name: 'Komunikasi', current: b, target: 4, importance: 4),
      SkillRating(
        name: 'Manajemen Proyek',
        current: c,
        target: 4,
        importance: 3,
      ),
    ],
    objective:
        'Meningkatkan kualitas keputusan dan ketepatan penyelesaian proyek.',
    evidence:
        'Contoh data: diskusi atasan, evaluasi kinerja, dan penilaian mandiri.',
    date: now.subtract(const Duration(days: 3)),
  );
  return [
    Employee(
      id: 'EMP-001',
      name: 'Alya Putri',
      role: 'Product Analyst',
      department: 'Engineering',
      email: 'alya@example.com',
      assessment: assessment(2, 3, 2),
    ),
    Employee(
      id: 'EMP-002',
      name: 'Rizky Pratama',
      role: 'Marketing Specialist',
      department: 'Marketing',
      email: 'rizky@example.com',
      assessment: assessment(1, 2, 2),
    ),
    Employee(
      id: 'EMP-003',
      name: 'Nadia Safitri',
      role: 'People Partner',
      department: 'Human Resources',
      email: 'nadia@example.com',
      assessment: assessment(3, 4, 3),
    ),
    Employee(
      id: 'EMP-004',
      name: 'Bima Saputra',
      role: 'Operations Lead',
      department: 'Operations',
      email: 'bima@example.com',
      assessment: assessment(2, 2, 1),
    ),
    Employee(
      id: 'EMP-005',
      name: 'Dewi Lestari',
      role: 'Finance Officer',
      department: 'Finance',
      email: 'dewi@example.com',
      assessment: assessment(4, 4, 4),
    ),
    Employee(
      id: 'EMP-006',
      name: 'Fajar Ramadhan',
      role: 'Software Engineer',
      department: 'Engineering',
      email: 'fajar@example.com',
    ),
    Employee(
      id: 'EMP-007',
      name: 'Sinta Maharani',
      role: 'Customer Success',
      department: 'Operations',
      email: 'sinta@example.com',
      assessment: assessment(3, 2, 3),
    ),
    Employee(
      id: 'EMP-008',
      name: 'Dimas Wicaksono',
      role: 'Talent Acquisition',
      department: 'Human Resources',
      email: 'dimas@example.com',
    ),
  ];
}

List<Training> demoTrainings(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    Training(
      id: 'TRN-001',
      title: 'Data Analytics Essentials',
      competency: 'Analisis Data',
      provider: 'Talentara Academy',
      location: 'Ruang Kolaborasi, Lantai 3',
      mode: 'Offline',
      description: 'Membaca data, merancang dashboard, dan menyusun rekomendasi bisnis dari studi kasus.',
      start: today.add(const Duration(days: 5)),
      end: today.add(const Duration(days: 6)),
      budget: 7500000,
      capacity: 12,
      participantIds: ['EMP-001', 'EMP-002', 'EMP-004'],
      status: TrainingStatus.scheduled,
    ),
    Training(
      id: 'TRN-002',
      title: 'Komunikasi Kolaboratif',
      competency: 'Komunikasi',
      provider: 'People Development',
      location: 'Ruang pelatihan daring',
      mode: 'Online',
      description: 'Latihan memberi umpan balik, menyampaikan ide, dan berkomunikasi lintas tim.',
      start: today,
      end: today.add(const Duration(days: 1)),
      budget: 3500000,
      capacity: 10,
      participantIds: ['EMP-002', 'EMP-007'],
      status: TrainingStatus.ongoing,
    ),
    Training(
      id: 'TRN-003',
      title: 'Project Management Foundation',
      competency: 'Manajemen Proyek',
      provider: 'Internal Learning Team',
      location: 'Learning Center',
      mode: 'Hybrid',
      description: 'Dasar perencanaan ruang lingkup, jadwal, dan pengelolaan risiko proyek.',
      start: today.subtract(const Duration(days: 14)),
      end: today.subtract(const Duration(days: 13)),
      budget: 5000000,
      capacity: 8,
      participantIds: ['EMP-001', 'EMP-003', 'EMP-004'],
      status: TrainingStatus.completed,
      results: {
        'EMP-001': const LearningResult(attended: true, before: 55, after: 85),
        'EMP-003': const LearningResult(attended: true, before: 70, after: 90),
        'EMP-004': const LearningResult(attended: false),
      },
    ),
    Training(
      id: 'TRN-004',
      title: 'Leadership for Emerging Leaders',
      competency: 'Kepemimpinan',
      provider: 'Internal Learning Team',
      location: 'Belum ditentukan',
      mode: 'Offline',
      description: 'Membangun keterampilan delegasi, coaching, dan pengambilan keputusan.',
      start: today.add(const Duration(days: 18)),
      end: today.add(const Duration(days: 18)),
      budget: 6000000,
      capacity: 6,
      participantIds: ['EMP-004'],
      status: TrainingStatus.draft,
    ),
  ];
}
