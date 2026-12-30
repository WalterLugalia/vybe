import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/shared/navigation/main_navigation_bar.dart';

Widget _bar({
  required List<int> taps,
  int currentIndex = 0,
  int enabledCount = 1,
}) {
  return MaterialApp(
    home: Scaffold(
      bottomNavigationBar: MainNavigationBar(
        currentIndex: currentIndex,
        enabledCount: enabledCount,
        onSelected: taps.add,
      ),
    ),
  );
}

void main() {
  testWidgets('all five tabs are shown in the design order', (tester) async {
    await tester.pumpWidget(_bar(taps: []));

    for (final label in [
      'Discover',
      'Circles',
      'Create',
      'Missions',
      'Profile',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('tapping a tab that exists reports its position', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_bar(taps: taps, enabledCount: 2));

    await tester.tap(find.text('Circles'));
    await tester.tap(find.text('Discover'));

    expect(taps, [1, 0]);
  });

  testWidgets('tapping a tab that is not built yet does nothing',
      (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_bar(taps: taps));

    await tester.tap(find.text('Circles'));
    await tester.tap(find.text('Create'));
    await tester.tap(find.text('Missions'));
    await tester.tap(find.text('Profile'));

    expect(taps, isEmpty);
  });
}