import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:practical_work_2/core/locator.dart';
import 'package:practical_work_2/main.dart';

void main() {
  setUp(() async {
    await getIt.reset();
    setupLocator();
  });

  testWidgets('Добавление и удаление заметки свайпом',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NotesApp());

    expect(find.text('Заметок пока нет'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Моя заметка');
    await tester.tap(find.text('Сохранить'));
    await tester.pump();

    expect(find.text('Моя заметка'), findsOneWidget);

    await tester.fling(find.text('Моя заметка'), const Offset(-500, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Заметок пока нет'), findsOneWidget);
  });
}