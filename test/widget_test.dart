import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/features/splash/splash_page.dart';

void main() {
  testWidgets('starts on the splash, then moves on to the login page', (
    tester,
  ) async {
    await tester.pumpWidget(KickoffApp(deps: AppDependencies.inMemory()));
    await tester.pump();
    expect(find.byType(SplashPage), findsOneWidget);

    // Let the 4.2 s animation finish, then let the page transition settle.
    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });
}
