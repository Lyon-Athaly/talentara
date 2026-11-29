import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/demo_auth_gateway.dart';
import 'repositories/demo_hr_repository.dart';
import 'state/app_state.dart';

/// Jalankan secara eksplisit: flutter run -t lib/main_demo.dart
/// Mode ini tidak dipakai sebagai bukti koneksi atau persistensi Firebase.
void main() => runApp(
  MyApp(
    state: AppState(auth: DemoAuthGateway(), repository: DemoHrRepository()),
  ),
);
