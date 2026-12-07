import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstalk/config/demo_account.dart';
import 'package:unstalk/screens/home_shell.dart';
import 'package:unstalk/screens/login_screen.dart';
import 'package:unstalk/screens/onboarding_screen.dart';
import 'package:unstalk/screens/progress_tab.dart';
import 'package:unstalk/screens/splash_screen.dart';
import 'package:unstalk/state/app_state.dart';
import 'package:unstalk/theme/app_theme.dart';

Widget _app(Widget home) =>
    MaterialApp(theme: AppTheme.light(), home: home);

/// Phone-sized surface so layouts match a real device, not the 800x600 default.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Onboarding art floats forever, so pumpAndSettle would never finish.
Future<void> _advance(WidgetTester tester, [int ms = 700]) async {
  await tester.pump(); // animation clock starts on the first frame
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump(); // let setState from page callbacks rebuild
}

void main() {
  group('AppState username validation', () {
    final s = AppState();

    test('accepts valid usernames, with or without @ and any case', () {
      expect(s.validateUsername('new.user_1'), isNull);
      expect(s.validateUsername('@New.User'), isNull);
    });

    test('rejects empty, invalid and duplicate usernames', () {
      expect(s.validateUsername('   '), isNotNull);
      expect(s.validateUsername('bad name'), isNotNull);
      expect(s.validateUsername('x' * 31), isNotNull);
      s.accounts.add('taken.name');
      expect(s.validateUsername('TAKEN.name'), isNotNull); // duplicate
    });
  });

  testWidgets('splash moves on to onboarding', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const SplashScreen()));
    await tester.pump(const Duration(milliseconds: 2500));
    await _advance(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('onboarding: Next x2 then Get Started opens login',
      (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const OnboardingScreen()));
    expect(find.text('Next'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await _advance(tester);
    await tester.tap(find.text('Next'));
    await _advance(tester);
    expect(find.text('Get Started'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await _advance(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('login validates, then opens the dashboard', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LoginScreen()));
    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('Enter your email address'), findsWidgets);

    await tester.enterText(
        find.byType(TextFormField).at(0), DemoAccount.email);
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsNothing);

    await tester.enterText(
        find.byType(TextFormField).at(1), DemoAccount.password);
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('Your peace matters.'), findsOneWidget);
  });

  testWidgets('dashboard: add an account updates the list', (tester) async {
    _phone(tester);
    tester.view.physicalSize = const Size(412, 1400); // tall: banner + list
    await tester.pumpWidget(_app(const HomeShell()));
    final before = appState.accounts.length;
    await tester.tap(find.text('Add an Account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'brand.new');
    await tester.tap(find.text('Add account'));
    await tester.pumpAndSettle();
    expect(appState.accounts.length, before + 1);
    expect(appState.accounts, contains('brand.new'));
  });

  testWidgets('progress with no history shows zeros, not sample data',
      (tester) async {
    _phone(tester);
    tester.view.physicalSize = const Size(412, 1400);
    await tester.pumpWidget(_app(const Scaffold(body: ProgressTab())));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No streak yet'), findsOneWidget);
    expect(find.text('Nothing caught in the last 7 days.'), findsOneWidget);
    expect(find.text('Searches caught'), findsOneWidget);
  });
}
