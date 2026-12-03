import 'package:integration_test/integration_test.dart';

import '../test/support/security_session_flow.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  registerSecuritySessionFlows();
}
