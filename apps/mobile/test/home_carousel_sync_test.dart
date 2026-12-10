import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/roles/presentation/home_companion_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> mountCarousel(WidgetTester tester, {double width = 360}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Padding(
              padding: const EdgeInsets.all(14),
              child: HomeCompanionCarousel(
                  roles: [
                    for (var i = 0; i < 8; i++)
                      RoleOption(
                          id: 'r$i',
                          name: '老师',
                          nickname: '搭子$i',
                          builtin: true)
                  ],
                  active: true,
                  onChat: (_) async {},
                  onDetail: (_) async {},
                  onAll: () {})))));
  await tester.pumpAndSettle();
}

PageController pages(WidgetTester tester) =>
    tester.widget<PageView>(find.byType(PageView)).controller!;
ScrollController strip(WidgetTester tester) => tester
    .widget<ListView>(find.descendant(
        of: find.byKey(const ValueKey('companion-preview')),
        matching: find.byType(ListView)))
    .controller!;
BoxDecoration pill(WidgetTester tester, int index) {
  final child = tester
      .widget<InkWell>(find.byKey(ValueKey('companion-card-r$index')))
      .child!;
  return (child is AnimatedContainer
      ? child.decoration
      : (child as Container).decoration) as BoxDecoration;
}

void main() {
  testWidgets('pill highlight follows the hero before the half-page threshold',
      (tester) async {
    await mountCarousel(tester);
    final initial = pages(tester).page!;
    await tester.tap(find.byKey(const ValueKey('companion-card-r1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(pages(tester).page! - initial, inExclusiveRange(0, .5));
    expect(pill(tester, 1).gradient, isNotNull,
        reason:
            'Incoming avatar must start changing with the hero, not after onPageChanged.');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('avatar strip uses the exact hero progress and pill spacing',
      (tester) async {
    await mountCarousel(tester);
    await tester.tap(find.byKey(const ValueKey('companion-card-r3')));
    await tester.pumpAndSettle();
    final initial = pages(tester).page!;
    final stride = tester
            .getTopLeft(find.byKey(const ValueKey('companion-card-r1')))
            .dx -
        tester.getTopLeft(find.byKey(const ValueKey('companion-card-r0'))).dx;
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 80));
    final progress = pages(tester).page! - initial;
    expect(progress, inExclusiveRange(0, 1));
    expect(strip(tester).offset, closeTo(stride * progress, .05));
    await tester.pumpAndSettle();
    expect(strip(tester).offset, closeTo(stride, .05));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rapid reversal can select the outgoing avatar before halfway',
      (tester) async {
    await mountCarousel(tester);
    final initial = pages(tester).page!;
    await tester.tap(find.byKey(const ValueKey('companion-card-r1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tap(find.byKey(const ValueKey('companion-card-r0')));
    await tester.pumpAndSettle();
    expect(pages(tester).page, closeTo(initial, .001));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('finger dragging carries the strip with the same fractional page',
      (tester) async {
    await mountCarousel(tester);
    await tester.tap(find.byKey(const ValueKey('companion-card-r3')));
    await tester.pumpAndSettle();
    final initial = pages(tester).page!;
    final stride = tester
            .getTopLeft(find.byKey(const ValueKey('companion-card-r1')))
            .dx -
        tester.getTopLeft(find.byKey(const ValueKey('companion-card-r0'))).dx;
    final pager = find.byType(PageView);
    final touch = await tester.startGesture(tester.getCenter(pager));
    await touch.moveBy(Offset(-tester.getSize(pager).width * .3, 0));
    await tester.pump(const Duration(milliseconds: 32));
    await touch.moveBy(Offset(-tester.getSize(pager).width * .15, 0));
    await tester.pump(const Duration(milliseconds: 32));
    final progress = pages(tester).page! - initial;
    expect(progress, inExclusiveRange(0, 1));
    expect(strip(tester).offset, closeTo(stride * progress, .05));
    await touch.up();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('last-to-first automatic wrap keeps the first avatar visible',
      (tester) async {
    await mountCarousel(tester);
    final pager = find.byType(PageView);
    for (var i = 0; i < 7; i++) {
      await tester.drag(pager, const Offset(-288, 0));
      await tester.pumpAndSettle();
    }
    final last = pages(tester).page!;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(pages(tester).page, closeTo(last + 1, .001));
    expect(strip(tester).offset, closeTo(0, .001));
    expect(find.text('和搭子0聊聊').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('holding the avatar strip pauses automatic switching',
      (tester) async {
    await mountCarousel(tester);
    final initial = pages(tester).page!;
    final touch = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('companion-card-r1'))));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(pages(tester).page, initial);
    await touch.up();
    await tester.pumpWidget(const SizedBox());
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('last avatar is fully visible at width $width', (tester) async {
      await mountCarousel(tester, width: width);
      final pager = find.byType(PageView);
      for (var i = 0; i < 7; i++) {
        await tester.drag(pager, Offset(-width * .8, 0));
        await tester.pumpAndSettle();
      }
      final viewport =
          tester.getRect(find.byKey(const ValueKey('companion-preview')));
      final last =
          tester.getRect(find.byKey(const ValueKey('companion-card-r7')));
      expect(last.right, lessThanOrEqualTo(viewport.right + .05));
      expect(last.left, greaterThanOrEqualTo(viewport.left - .05));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
