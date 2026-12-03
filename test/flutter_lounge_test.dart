import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majlis_royal/main.dart';
import 'package:majlis_royal/native/jackaroo.dart';
import 'package:majlis_royal/native/mercy.dart';
import 'package:majlis_royal/ui/games.dart';

void main() {
  testWidgets('Arabic lounge opens both native game sheets and QR entry', (
    t,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (MethodCall call) async => null);
    await t.pumpWidget(const Majlis());
    await t.pumpAndSettle();
    for (final title in ['جاكارو', 'أونو لا ترحم']) {
      await t.tap(find.text(title));
      await t.pumpAndSettle();
      expect(find.text('عدد المقاعد'), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('الانضمام'));
    await t.pumpAndSettle();
    await t.tap(find.text('فتح دعوة الطاولة'));
    await t.pumpAndSettle();
    expect(find.text('تصوير الرمز'), findsOneWidget);
    expect(find.text('من الصور'), findsOneWidget);
  });
  testWidgets('Jackaroo preview and Mercy draw submit native actions', (
    t,
  ) async {
    final jack = Jackaroo(4);
    jack.hands[0] = ['A♠'];
    final players = ['أ', 'ب', 'ج', 'د'];
    Map? move;
    Widget page(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
    await t.pumpWidget(
      page(
        JackPane(
          g: jack.view(0),
          me: 0,
          players: players,
          play: (a) => move = a,
        ),
      ),
    );
    await t.ensureVisible(find.text('A♠'));
    await t.tap(find.text('A♠'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('نفّذ الحركة'));
    await t.tap(find.text('نفّذ الحركة'));
    expect(move, {'card': 0, 'move': 0});
    final mercy = Mercy(2)
      ..debt = 10
      ..floor = 10;
    mercy.hands[0] = ['r1'];
    await t.pumpWidget(
      page(
        MercyPane(
          g: mercy.view(0),
          me: 0,
          players: players.take(2).toList(),
          play: (a) => move = a,
        ),
      ),
    );
    await t.ensureVisible(find.text('اسحب العقوبة'));
    await t.tap(find.text('اسحب العقوبة'));
    expect(move?['move'], 'draw');
  });
}
