import 'package:chime/app/chime_layout_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mirrors the study card pattern: fixed chrome, [Flexible] + scroll middle,
/// fixed actions — should not overflow under tight height / large text scale.
void main() {
  testWidgets('scrollable middle: no exception, bottom control tappable', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[
            ChimeLayoutTokens.standard,
          ],
        ),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.5,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(276, 145),
              textScaler: TextScaler.linear(1.45),
              devicePixelRatio: 1.75,
            ),
            child: Center(
              child: SizedBox(
                width: 276,
                height: 145,
                child: Column(
                  children: <Widget>[
                    const Text('Title', style: TextStyle(fontSize: 22)),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ClipRect(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List<Widget>.generate(
                              24,
                              (int i) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Text(
                                  'Line ${i + 1} ' * 6,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      key: const Key('bottom-action'),
                      onPressed: () {},
                      icon: const Icon(Icons.settings),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('bottom-action')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
