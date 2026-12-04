import 'package:integration_test/integration_test_driver.dart';

/// Driver for integration tests that assert behaviour rather than frame
/// timelines. `integration_test.dart` owns the budgets and rejects a run with
/// no timeline; the arc is a functional walk, so it uses the stock driver.
Future<void> main() => integrationDriver();
