import 'package:flutter_test/flutter_test.dart';

import 'package:talentara/app.dart';
import 'package:talentara/repositories/demo_auth_gateway.dart';
import 'package:talentara/repositories/demo_hr_repository.dart';
import 'package:talentara/state/app_state.dart';

void main() {
  testWidgets('Talentara membuka halaman login', (tester) async {
    final state = AppState(
      auth: DemoAuthGateway(),
      repository: DemoHrRepository(),
    );

    await tester.pumpWidget(MyApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke workspace'), findsOneWidget);
  });
}
