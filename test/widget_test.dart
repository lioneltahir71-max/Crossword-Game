import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:who_asked_that/state/app_state.dart';
import 'package:who_asked_that/ui/board.dart';
import 'package:who_asked_that/ui/keyboard.dart';

// (Keeping this file prevents `flutter create` from adding its default counter test.)
void main() {
  testWidgets('board and keyboard render on a small 360x640 screen without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final typed = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          Expanded(child: CrosswordBoard(state: AppState.instance, review: true)),
          GameKeyboard(onKey: typed.add, onDelete: () {}),
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Q'));
    expect(typed, ['Q']);
  });
}
