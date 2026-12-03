import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitme/features/app_shell.dart';
import 'package:fitme/features/home/home_mode.dart';

void main() {
  late ProviderContainer container;

  Future<void> pump(WidgetTester tester) async {
    container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ShellBackHandler(child: Text('shell')),
        ),
      ),
    );
  }

  testWidgets('back from another tab returns to Home', (tester) async {
    await pump(tester);
    container.read(shellTabProvider.notifier).set(ShellTab.profile);
    await tester.pump();

    final handled = await tester.binding.handlePopRoute();
    await tester.pump();

    expect(handled, isTrue);
    expect(container.read(shellTabProvider), ShellTab.home);
  });

  testWidgets('back from the workout side returns to diet', (tester) async {
    await pump(tester);
    container.read(homeModeProvider.notifier).set(HomeMode.workout);
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(container.read(homeModeProvider), HomeMode.diet);
  });

  testWidgets('back on Home is left to the system', (tester) async {
    await pump(tester);
    // false = the app did not consume it, so Android leaves the app.
    expect(await tester.binding.handlePopRoute(), isFalse);
  });
}
