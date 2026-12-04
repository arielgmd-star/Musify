/*
 *     Copyright (C) 2026 Valeri Gokadze
 *
 *     Musify is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     Musify is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 *
 *     You should have received a copy of the GNU General Public License
 *     along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 *
 *     For more information about Musify, including how to contribute,
 *     please visit: https://github.com/gokadzev/Musify
 */

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/utilities/flutter_bottom_sheet.dart';
import 'package:musify/widgets/bottom_sheet_bar.dart';
import 'package:musify/widgets/remote_action.dart';

void main() {
  const panels = {
    'Theme': ('Light', 'Dark'),
    'Language': ('English', 'Spanish'),
    'Audio quality': ('Medium', 'High'),
    'Accent color': ('Blue', 'Green'),
    'Playback queue': ('First track', 'Second track'),
  };
  for (final entry in panels.entries) {
    final name = entry.key;
    final (first, second) = entry.value;
    testWidgets('$name keeps D-pad focus and restores its opener', (
      tester,
    ) async {
      final manager = FocusManager.instance;
      final previousStrategy = manager.highlightStrategy;
      manager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => manager.highlightStrategy = previousStrategy);

      final opener = FocusNode();
      final background = FocusNode();
      addTearDown(opener.dispose);
      addTearDown(background.dispose);

      final navigator = GlobalKey<NavigatorState>();
      var selected = '';
      var escapedArrows = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          shortcuts: {
            ...WidgetsApp.defaultShortcuts,
            const SingleActivator(LogicalKeyboardKey.select):
                const ActivateIntent(),
          },
          home: Scaffold(
            body: Focus(
              canRequestFocus: false,
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.arrowUp) {
                  escapedArrows++;
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: Scaffold(
                body: Builder(
                    builder: (context) => Column(
                      children: [
                        TextButton(
                          focusNode: opener,
                          onPressed: () => showCustomBottomSheet(
                            context,
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final option in [first, second])
                                  if (name == 'Accent color')
                                    SizedBox(
                                      height: 48,
                                      child: RemoteAction(
                                        onActivate: () {
                                          selected = option;
                                          closeCurrentBottomSheet();
                                        },
                                        child: Center(child: Text(option)),
                                      ),
                                    )
                                  else if (name == 'Playback queue')
                                    Material(
                                      child: ListTile(
                                        title: Text(option),
                                        onTap: () {
                                          selected = option;
                                          closeCurrentBottomSheet();
                                        },
                                    ),
                                    )
                                  else
                                    BottomSheetBar(option, () {
                                      selected = option;
                                      closeCurrentBottomSheet();
                                    }, false),
                              ],
                            ),
                          ),
                          child: Text(name),
                        ),
                        TextButton(
                          focusNode: background,
                          onPressed: () => selected = 'background',
                          child: const Text('Other setting'),
                        ),
                      ],
                    ),
                  ),
              ),
            ),
          ),
        ),
      );

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      opener.requestFocus();
      await tester.pump();
      await press(LogicalKeyboardKey.select);
      expect(find.text(first), findsOneWidget);
      expect(opener.hasFocus, isFalse);

      await press(LogicalKeyboardKey.arrowUp);
      expect(background.hasFocus, isFalse);
      expect(escapedArrows, 0);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.select);
      expect(selected, second);
      expect(find.text(second), findsNothing);
      expect(opener.hasFocus, isTrue);

      await press(LogicalKeyboardKey.select);
      await navigator.currentState!.maybePop();
      await tester.pumpAndSettle();
      expect(find.text(first), findsNothing);
      expect(opener.hasFocus, isTrue);
    });
  }
}
