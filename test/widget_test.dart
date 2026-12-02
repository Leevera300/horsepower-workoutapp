import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app builds', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HorsePowerApp()));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
