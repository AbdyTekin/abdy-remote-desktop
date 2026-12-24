import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/data/app_settings.dart';
import 'package:ard_mobile/src/features/session/floating_dock.dart';
import 'package:ard_mobile/src/features/session/session_tools.dart';
import 'package:ard_mobile/src/platform/motion_source.dart';
import 'package:ard_mobile/src/session/gesture_engine.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/services.dart' hide TextInput;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

const Size _landscape = Size(914, 411);

Finder _tool(String label) =>
    find.descendant(of: find.byType(ToolButton), matching: find.text(label));

/// What the app sent, in short form.
List<String> _sent(TestApp app) => [
  for (final message in app.host.received)
    switch (message) {
      TextInput(:final text) => 'text $text',
      KeyCombo(:final keys) => keys.map((key) => key.name).join('+'),
      KeyStroke(:final key, :final down) => '${key.name} ${down ? 'down' : 'up'}',
      PointerButton(:final button, :final down) => '${button.name} ${down ? 'down' : 'up'}',
      _ => '$message',
    },
];

void main() {
  Future<TestApp> openSession(
    WidgetTester tester, {
    Size size = _landscape,
    AppSettings settings = plainSettings,
    EdgeInsets cutout = EdgeInsets.zero,
    double textScale = 1,
  }) async {
    final app = await TestApp.start(
      tester,
      size: size,
      settings: settings,
      cutout: cutout,
      textScale: textScale,
    );
    await app.open('/session/HOST');
    expect(find.byKey(const ValueKey('picture')), findsOneWidget);
    return app;
  }

  group('NFR-04: landscape on a 20:9 phone', () {
    for (final (name, cutout) in [
      ('without cutout', EdgeInsets.zero),
      ('with a camera cutout', const EdgeInsets.only(left: 50)),
    ]) {
      testWidgets('controls are open, cover nothing, and leave 70% to the PC, $name', (
        tester,
      ) async {
        await openSession(tester, cutout: cutout);
        final picture = tester.getRect(find.byKey(const ValueKey('picture')));
        final screen = _landscape.width * _landscape.height;
        expect(picture.width / picture.height, closeTo(1.6, 0.01));
        expect(picture.width * picture.height / screen, greaterThanOrEqualTo(0.70));

        expect(find.byType(ToolButton), findsNWidgets(SessionTool.values.length));
        final controls = [
          tester.getRect(find.byKey(const ValueKey('keys'))),
          for (final element in find.byType(ToolButton).evaluate())
            tester.getRect(find.byWidget(element.widget)),
        ];
        for (final control in controls) {
          expect(control.overlaps(picture.deflate(0.01)), isFalse, reason: '$control $picture');
          expect(control.left, greaterThanOrEqualTo(cutout.left - 0.01));
        }
      });
    }

    testWidgets('the sides can be swapped, by dragging too', (tester) async {
      final app = await openSession(tester);
      double toolsX() => tester.getCenter(find.byType(ToolButton).first).dx;
      double keysX() => tester.getCenter(find.byKey(const ValueKey('keys'))).dx;
      expect(toolsX(), greaterThan(keysX()));
      final handle = find.byKey(const ValueKey('dockHandle'));
      await tester.drag(handle, const Offset(-700, 0));
      await app.settle();
      expect(toolsX(), lessThan(keysX()));
      expect(app.container.read(settingsProvider).toolSide, ToolSide.left);
    });

    testWidgets('the tools fold into a button and open again', (tester) async {
      final app = await openSession(tester);
      await app.tap(find.byKey(const ValueKey('dockHandle')));
      expect(find.byType(ToolButton), findsNothing);
      final picture = tester.getRect(find.byKey(const ValueKey('picture')));
      expect(tester.getRect(find.byType(FloatingDock)).size.width, greaterThan(0));
      final button = tester.getRect(find.byKey(const ValueKey('dockHandle')));
      expect(button.overlaps(picture), isFalse);
      expect(button.width, greaterThanOrEqualTo(48));
      await app.tap(find.byKey(const ValueKey('dockHandle')));
      expect(find.byType(ToolButton), findsWidgets);
    });
  });

  group('portrait', () {
    testWidgets('picture on top, trackpad below, nothing overlaps', (tester) async {
      await openSession(tester, size: const Size(411, 914));
      final picture = tester.getRect(find.byKey(const ValueKey('picture')));
      final pad = tester.getRect(find.byKey(const ValueKey('trackpad')));
      final keys = tester.getRect(find.byKey(const ValueKey('keys')));
      expect(picture.width, 411);
      expect(pad.top, greaterThanOrEqualTo(picture.bottom));
      expect(keys.top, greaterThanOrEqualTo(pad.bottom));
      expect(pad.height, greaterThan(300));
    });

    testWidgets('fits a small phone with large text', (tester) async {
      await openSession(tester, size: const Size(360, 640), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('trackpad gestures reach the PC', (tester) async {
    final app = await openSession(tester, size: const Size(411, 914));
    app.host.received.clear();
    final pad = tester.getCenter(find.byKey(const ValueKey('trackpad')));

    await tester.tapAt(pad);
    await app.settle(2);
    expect(_sent(app), ['left down', 'left up']);

    app.host.received.clear();
    final one = await tester.startGesture(pad, pointer: 11);
    final two = await tester.startGesture(pad + const Offset(80, 0), pointer: 12);
    await one.up();
    await two.up();
    await app.settle(2);
    expect(_sent(app), ['right down', 'right up']);

    app.host.moves.clear();
    await tester.timedDragFrom(pad, const Offset(60, 0), const Duration(milliseconds: 200));
    await app.settle(3);
    expect(app.host.moves.last.fractionX, greaterThan(0.55));
  });

  testWidgets('touch mode clicks where the picture is touched', (tester) async {
    final app = await openSession(
      tester,
      settings: plainSettings.copyWith(pointerMode: PointerMode.touch),
    );
    expect(_tool('Dokunma'), findsOneWidget);
    app.host.received.clear();
    final picture = tester.getRect(find.byKey(const ValueKey('picture')));
    await tester.tapAt(picture.topLeft + Offset(picture.width * 0.25, picture.height * 0.5));
    await app.settle(2);
    final press = app.host.received.first as PointerButton;
    expect(press.x, closeTo(0.25, 0.002));
    expect(press.y, closeTo(0.5, 0.002));
  });

  testWidgets('the mode button switches and names the mode', (tester) async {
    final app = await openSession(tester);
    await app.tap(_tool('Trackpad'));
    expect(_tool('Dokunma'), findsOneWidget);
    expect(app.container.read(settingsProvider).pointerMode, PointerMode.touch);
  });

  group('Android keyboard', () {
    const androidSettings = AppSettings(
      language: AppLanguage.tr,
      lockEnabled: false,
      gestureGuideSeen: true,
      androidKeyboard: true,
    );

    Future<void> edit(TestApp app, TextEditingValue value) async {
      app.tester.testTextInput.updateEditingValue(value);
      await app.settle(2);
    }

    testWidgets('letters go out at once and Enter is a key', (tester) async {
      final app = await openSession(tester, settings: androidSettings);
      await app.tap(_tool('Klavye'));
      expect(tester.testTextInput.isVisible, isTrue);
      final base = tester.testTextInput.editingState!['text']! as String;
      app.host.received.clear();
      TextEditingValue value(String text) => TextEditingValue(
        text: '$base$text',
        selection: TextSelection.collapsed(offset: base.length + text.length),
      );
      await edit(app, value('ş'));
      await edit(app, value('şı'));
      await edit(app, value('ş'));
      await edit(app, value('ş\n'));
      expect(_sent(app), ['text ş', 'text ı', 'backspace', 'enter']);
      // After Enter the phone's copy starts empty again.
      expect(tester.testTextInput.editingState!['text'], base);
    });

    testWidgets('a sticky Ctrl turns the next letter into a shortcut', (tester) async {
      final app = await openSession(tester, settings: androidSettings);
      await app.tap(_tool('Klavye'));
      final base = tester.testTextInput.editingState!['text']! as String;
      await app.tap(find.text('Ctrl').first);
      app.host.received.clear();
      await edit(
        app,
        TextEditingValue(
          text: '${base}a',
          selection: TextSelection.collapsed(offset: base.length + 1),
        ),
      );
      expect(_sent(app), ['ctrl+a']);
      expect(tester.testTextInput.editingState!['text'], base);
    });

    testWidgets('a hardware keyboard sends shortcuts as keys and letters as text', (tester) async {
      final app = await openSession(tester, settings: androidSettings);
      app.host.received.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK, character: 'k');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC, character: '\u0003');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await app.settle(2);
      expect(_sent(app), ['text k', 'ctrl down', 'c', 'ctrl up', 'arrowLeft']);
    });

    testWidgets('Backspace that comes as a key keeps both texts equal', (tester) async {
      final app = await openSession(tester, settings: androidSettings);
      await app.tap(_tool('Klavye'));
      final base = tester.testTextInput.editingState!['text']! as String;
      TextEditingValue value(String text) => TextEditingValue(
        text: '$base$text',
        selection: TextSelection.collapsed(offset: base.length + text.length),
      );
      await edit(app, value('evet'));
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await app.settle(2);
      expect(tester.testTextInput.editingState!['text'], '${base}eve');
      app.host.received.clear();
      // The keyboard now corrects the word it was told about.
      await edit(app, value('evi'));
      expect(_sent(app), ['backspace', 'text i']);
    });
  });

  group('own keyboard (FR-22)', () {
    final keyboard = find.byKey(const ValueKey('ownKeyboard'));
    Finder key(String text) => find.descendant(of: keyboard, matching: find.text(text));

    for (final (name, size, mode) in [
      ('landscape', _landscape, PointerMode.trackpad),
      ('portrait', const Size(411, 914), PointerMode.trackpad),
      ('portrait, touch mode', const Size(411, 914), PointerMode.touch),
      ('a small phone', const Size(360, 640), PointerMode.trackpad),
    ]) {
      testWidgets('leaves the picture where it is, $name', (tester) async {
        final app = await openSession(
          tester,
          size: size,
          settings: plainSettings.copyWith(pointerMode: mode),
        );
        final picture = find.byKey(const ValueKey('picture'));
        final before = tester.getRect(picture);
        await app.tap(_tool('Klavye'));
        expect(keyboard, findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
        expect(tester.getRect(picture), before);
        final rect = tester.getRect(keyboard);
        expect(rect.bottom, size.height);
        // Only in landscape there is no room beside the picture.
        if (size == _landscape) {
          expect(rect.left, closeTo(before.left, 0.01));
          expect(rect.right, closeTo(before.right, 0.01));
        }
        await tester.binding.handlePopRoute();
        await app.settle();
        expect(keyboard, findsNothing);
      });
    }

    testWidgets('every Turkish letter arrives, and no touch goes through', (tester) async {
      final app = await openSession(tester);
      await app.tap(_tool('Klavye'));
      app.host.received.clear();
      for (final letter in ['ğ', 'ü', 'ş', 'ı', 'ö', 'ç', 'i']) {
        await app.tap(key(letter));
      }
      final shift = find.descendant(of: keyboard, matching: find.byIcon(Icons.arrow_upward));
      await app.tap(shift);
      await app.tap(key('İ'));
      // Once means one letter.
      await app.tap(key('ı'));
      await app.tap(find.descendant(of: keyboard, matching: find.byIcon(Icons.space_bar)));
      expect(_sent(app), [
        for (final letter in ['ğ', 'ü', 'ş', 'ı', 'ö', 'ç', 'i', 'İ', 'ı', ' ']) 'text $letter',
      ]);
      app.host.received.clear();
      final gap = tester.getTopLeft(keyboard) + const Offset(1, 1);
      await tester.tapAt(gap);
      await app.settle();
      expect(_sent(app), isEmpty);
    });

    testWidgets('Ctrl, symbols and the keys that repeat', (tester) async {
      final app = await openSession(tester);
      await app.tap(_tool('Klavye'));
      app.host.received.clear();
      await app.tap(key('Ctrl'));
      await app.tap(key('c'));
      await app.tap(key('#+='));
      await app.tap(key('{'));
      await app.tap(key('Esc'));
      expect(_sent(app), ['ctrl+c', 'text {', 'escape']);
      app.host.received.clear();
      final backspace = find.descendant(
        of: keyboard,
        matching: find.byIcon(Icons.backspace_outlined),
      );
      final finger = await tester.startGesture(tester.getCenter(backspace));
      await tester.pump(const Duration(milliseconds: 430));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));
      await finger.up();
      await app.settle();
      expect(_sent(app), ['backspace', 'backspace', 'backspace']);
    });
  });

  group('focus on a region (FR-26)', () {
    Future<void> focus(TestApp app) async {
      await app.tap(find.text('Odak'));
      final picture = app.tester.getRect(find.byKey(const ValueKey('picture')));
      // From outside the first frame, so that a new one is drawn.
      final finger = await app.tester.startGesture(
        picture.topLeft + Offset(picture.width * 0.03, picture.height * 0.5),
      );
      await finger.moveTo(picture.topLeft + Offset(picture.width * 0.1, picture.height * 0.55));
      await finger.moveTo(picture.topLeft + Offset(picture.width * 0.5, picture.height * 0.97));
      await finger.up();
      await app.settle();
      await app.tap(find.text('Odaklan'));
    }

    for (final size in [_landscape, const Size(411, 914)]) {
      testWidgets('the pointer stays inside until the focus ends, ${size.width.round()} wide', (
        tester,
      ) async {
        final app = await openSession(tester, size: size);
        await focus(app);
        final surface = size == _landscape
            ? tester.getCenter(find.byKey(const ValueKey('picture')))
            : tester.getCenter(find.byKey(const ValueKey('trackpad')));
        for (final step in const [Offset(-150, -90), Offset(150, 90)]) {
          app.host.moves.clear();
          for (var i = 0; i < 12; i++) {
            await tester.dragFrom(surface, step);
            await app.settle(2);
          }
          for (final move in app.host.moves) {
            expect(move.fractionX, inInclusiveRange(0.02, 0.56));
            expect(move.fractionY, inInclusiveRange(0.49, 0.98));
          }
          final last = app.host.moves.last;
          expect(step.dx < 0 ? last.fractionX < 0.1 : last.fractionX > 0.45, isTrue);
        }
        app.host.received.clear();
        await tester.tapAt(surface);
        await app.settle(2);
        final click = app.host.received.whereType<PointerButton>().first;
        expect(click.x, lessThan(0.56));

        await app.tap(find.text(size == _landscape ? 'Odak' : 'Odağı kaldır'));
        for (var i = 0; i < 12; i++) {
          await tester.dragFrom(surface, const Offset(150, 0));
          await app.settle(2);
        }
        expect(app.host.moves.last.fractionX, greaterThan(0.9));
      });
    }

    testWidgets('going back leaves the choice and keeps the session', (tester) async {
      final app = await openSession(tester);
      await app.tap(find.text('Odak'));
      expect(find.text('Odaklan'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await app.settle();
      expect(find.text('Odaklan'), findsNothing);
      expect(find.text('Odak'), findsOneWidget);
      expect(find.byKey(const ValueKey('picture')), findsOneWidget);
    });

    testWidgets('another monitor starts without a focus', (tester) async {
      final app = await openSession(tester, size: const Size(411, 914));
      await focus(app);
      expect(find.text('Odağı kaldır'), findsOneWidget);
      await app.tap(find.text('Ekran 1/2'));
      expect(app.host.received.whereType<SelectMonitor>().single.monitorId, 'm2');
      expect(find.text('Ekran 2/2'), findsOneWidget);
      expect(find.text('Odağı kaldır'), findsNothing);
      await app.tap(find.text('Ekran 2/2'));
      expect(app.host.received.whereType<SelectMonitor>().last.monitorId, 'm1');
    });
  });

  testWidgets('shortcut keys send combinations', (tester) async {
    final app = await openSession(tester, size: const Size(411, 914));
    app.host.received.clear();
    await app.tap(find.text('Esc'));
    await tester.scrollUntilVisible(
      find.text('Ctrl+C'),
      120,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('keys')),
        matching: find.byType(Scrollable),
      ),
    );
    await app.tap(find.text('Ctrl+C'));
    expect(_sent(app), ['escape', 'ctrl+c']);
  });

  for (final size in const [_landscape, Size(411, 914)]) {
    testWidgets('a picture that stands still says why, ${size.width.round()} wide', (tester) async {
      final app = await openSession(tester, size: size);
      const hint = 'Bağlantı bekleniyor';
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(hint), findsNothing);
      app.link.isSilent = true;
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await app.settle(5);
      expect(find.text(hint), findsOneWidget);
      final picture = tester.getRect(find.byKey(const ValueKey('picture')));
      expect(picture.contains(tester.getRect(find.text(hint)).bottomRight), isTrue);
      app.link.isSilent = false;
      await tester.pump(const Duration(seconds: 1));
      await app.settle(8);
      expect(find.text(hint), findsNothing);
    });
  }

  testWidgets('a broken path keeps zoom, tools and a locked key', (tester) async {
    final app = await openSession(tester);
    await tester.tap(find.text('Shift').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Shift').first);
    await app.settle(2);
    app.link.setState(LinkState.reconnecting);
    await app.settle();
    expect(find.text('Yeniden bağlanılıyor'), findsOneWidget);
    app.link.setState(LinkState.connected);
    await app.settle();
    expect(find.text('Yeniden bağlanılıyor'), findsNothing);
    app.host.received.clear();
    await app.tap(find.text('Tab').first);
    expect(_sent(app), ['shift+tab']);
  });

  testWidgets('a session the PC forgot starts again by itself', (tester) async {
    final app = await openSession(tester);
    final before = app.link;
    before.setState(LinkState.closed);
    await app.settle(40);
    expect(app.link, isNot(same(before)));
    expect(find.byKey(const ValueKey('picture')), findsOneWidget);
  });

  testWidgets('a locked PC is shown until somebody unlocks it', (tester) async {
    final app = await openSession(tester);
    app.link.sendNotice('locked');
    await app.settle();
    expect(find.text('Bilgisayar kilitli'), findsOneWidget);
    app.link.sendNotice('unlocked');
    await app.settle();
    expect(find.text('Bilgisayar kilitli'), findsNothing);
    app.link.sendNotice('input_blocked');
    await app.settle();
    expect(find.textContaining('yönetici yetkili'), findsOneWidget);
  });

  testWidgets('a refused session names the reason and can be repeated', (tester) async {
    final app = await TestApp.start(tester, size: _landscape);
    app.host.rejectWith = SessionRejectReason.busy;
    await app.open('/session/HOST');
    expect(find.text('Bilgisayar meşgul'), findsOneWidget);
    app.host.rejectWith = null;
    await app.tap(find.text('Yeniden dene'));
    await app.settle(20);
    expect(find.byKey(const ValueKey('picture')), findsOneWidget);
  });

  testWidgets('going back twice ends the session and tells the PC', (tester) async {
    final app = await openSession(tester);
    expect(app.system.isScreenKeptOn, isTrue);
    await tester.binding.handlePopRoute();
    await app.settle(3);
    expect(find.textContaining('bir kez daha geri'), findsOneWidget);
    expect(find.byKey(const ValueKey('picture')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle(20);
    expect(find.byKey(const ValueKey('picture')), findsNothing);
    expect(app.signaling.sent.last.type, SignalType.sessionEnd);
    expect(app.system.isScreenKeptOn, isFalse);
  });

  testWidgets('replacing a session page keeps the full screen', (tester) async {
    final modes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final app = await openSession(tester);
    app.container.read(routerProvider)
      ..go('/')
      ..push('/session/${app.host.id}?view=air').ignore();
    await app.settle(20);
    expect(modes.last, 'SystemUiMode.immersiveSticky');
    app.container.read(routerProvider).go('/');
    await app.settle(20);
    expect(modes.last, 'SystemUiMode.edgeToEdge');
  });

  testWidgets('quality, monitor and sound reach the PC', (tester) async {
    final app = await openSession(tester, size: const Size(411, 1200));
    app.host.received.clear();
    await app.tap(_tool('Diğer'));
    await app.tap(find.text('Net'));
    await app.tap(find.text('Harici ekran'));
    await app.tap(find.text('PC sesini telefonda çal'));
    expect(app.host.received.whereType<SetQuality>().single.mode, QualityMode.sharp);
    expect(app.host.received.whereType<SelectMonitor>().single.monitorId, 'm2');
    expect(app.host.received.whereType<SetAudio>().single.enabled, isTrue);
  });

  group('air mouse', () {
    testWidgets('moves only while the button is held', (tester) async {
      final app = await openSession(tester, size: const Size(411, 914));
      await app.tap(_tool('Air mouse'));
      var micros = 0;
      Future<void> turn() async {
        for (var i = 0; i < 10; i++) {
          app.motion.samples.add(RotationSample(x: 0, z: -1.5, micros: micros += 20000));
          await tester.pump(const Duration(milliseconds: 20));
        }
      }

      app.host.moves.clear();
      await turn();
      expect(app.host.moves, isEmpty);
      final hold = await tester.startGesture(
        tester.getCenter(find.text('Basılı tut ve telefonu çevir')),
      );
      await turn();
      final moved = app.host.moves.last.fractionX;
      expect(moved, greaterThan(0.55));
      await hold.up();
      await turn();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.host.moves.last.fractionX, moved);
    });

    testWidgets('holding the click button drags', (tester) async {
      final app = await openSession(tester, size: const Size(411, 914));
      await app.tap(_tool('Air mouse'));
      app.host.received.clear();
      final press = await tester.startGesture(tester.getCenter(find.text('Sol tık')));
      await app.settle(2);
      expect(_sent(app), ['left down']);
      await press.up();
      await app.settle(2);
      expect(_sent(app), ['left down', 'left up']);
    });
  });

  testWidgets('dictated text can be read and corrected before it is sent', (tester) async {
    final app = await openSession(tester, size: const Size(411, 914));
    app.host.received.clear();
    await app.tap(_tool('Dikte'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await app.settle();
    expect(find.text('Yarınki toplantı saat üçte başlıyor'), findsOneWidget);
    expect(app.host.received, isEmpty);
    await tester.enterText(find.byType(TextField), 'Toplantı üçte');
    await app.settle(2);
    await app.tap(find.text('Gönder ve Enter'));
    expect(_sent(app), ['text Toplantı üçte', 'enter']);
  });

  testWidgets('closing the air mouse of the panel keeps the screen on below', (tester) async {
    final app = await openSession(tester);
    expect(app.system.isScreenKeptOn, isTrue);
    await app.open('/session/HOST?view=air');
    Navigator.of(TestApp.navigator).pop();
    await app.settle(20);
    expect(app.system.isScreenKeptOn, isTrue);
    app.container.read(routerProvider).go('/');
    await app.settle(20);
    expect(app.system.isScreenKeptOn, isFalse);
  });

  testWidgets('split screen with a keyboard leaves something usable', (tester) async {
    for (final (size, keyboard) in const [
      (Size(411, 440), 270.0),
      (Size(360, 440), 300.0),
      (Size(360, 400), 290.0),
      (Size(360, 480), 340.0),
      (Size(360, 240), 230.0),
      (Size(440, 400), 330.0),
      (Size(640, 300), 260.0),
      (Size(914, 160), 150.0),
      (Size(400, 72), 40.0),
    ]) {
      for (final mode in PointerMode.values) {
        final app = await openSession(
          tester,
          size: size,
          settings: plainSettings.copyWith(pointerMode: mode),
        );
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await app.settle(5);
        expect(tester.takeException(), isNull, reason: '$size $keyboard $mode');
        tester.view.viewInsets = FakeViewPadding.zero;
        await app.settle(5);
        final button = _tool('Klavye').hitTestable();
        if (button.evaluate().isNotEmpty) {
          await app.tap(button);
          expect(tester.takeException(), isNull, reason: 'own keyboard, $size $mode');
        }
        await tester.pumpWidget(const SizedBox());
        await app.settle(5);
      }
    }
  });

  testWidgets('a screen reader can press tools and shortcut keys', (tester) async {
    final semantics = tester.ensureSemantics();
    final app = await openSession(tester);
    void press(Pattern label) => tester.semantics.tap(find.semantics.byLabel(label).first);
    app.host.received.clear();
    press(RegExp('^Esc'));
    await app.settle(3);
    expect(_sent(app), ['escape']);
    press(RegExp('^Ctrl\$'));
    await app.settle(3);
    expect(find.semantics.byLabel('Ctrl, sonraki tuş için basılı'), findsOne);
    press('Klavye');
    await app.settle(5);
    app.host.received.clear();
    press('ş');
    await app.settle(3);
    expect(_sent(app), ['text ş']);
    semantics.dispose();
  });

  group('clipboard', () {
    testWidgets('a text from the PC is copied and not sent back', (tester) async {
      final clipboard = FakeClipboard(tester);
      final app = await openSession(tester);
      app.host.received.clear();
      app.link.sendClipboard('PC metni');
      await app.settle();
      expect(clipboard.text, 'PC metni');
      app.system.stamp = 2;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await app.settle();
      expect(app.host.received.whereType<ClipboardText>(), isEmpty);
    });

    testWidgets('a new copy on the phone is sent when the app comes back', (tester) async {
      final clipboard = FakeClipboard(tester)..text = 'gizli eski metin';
      final app = await openSession(tester);
      Future<void> comeBack() async {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await app.settle();
      }

      // Nothing new was copied, so the app doesn't even look at the text.
      await comeBack();
      expect(clipboard.reads, 0);
      clipboard.text = 'yeni metin';
      app.system.stamp = 2;
      await comeBack();
      await comeBack();
      expect(app.host.received.whereType<ClipboardText>().map((m) => m.text), ['yeni metin']);
    });

    testWidgets('with the sync off, copying stays a choice', (tester) async {
      final clipboard = FakeClipboard(tester);
      final app = await openSession(tester, settings: plainSettings.copyWith(clipboardSync: false));
      app.link.sendClipboard('PC metni');
      await app.settle();
      expect(clipboard.text, isNull);
      await app.tap(find.text('Kopyala'));
      expect(clipboard.text, 'PC metni');
    });
  });
}
