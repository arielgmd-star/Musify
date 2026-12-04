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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musify/widgets/dpad_shell.dart';
import 'package:musify/widgets/dpad_secondary_action.dart';
import 'package:musify/widgets/remote_action.dart';

void main() {
  testWidgets('D-pad reaches the sidebar and opens the mini player', (
    tester,
  ) async {
    var selectedTab = 0;
    var openedPlayer = false;
    final firstSong = FocusNode();
    final lastVisibleSong = FocusNode();
    final nextSong = FocusNode();
    final action = FocusNode();
    addTearDown(action.dispose);
    addTearDown(firstSong.dispose);
    addTearDown(lastVisibleSong.dispose);
    addTearDown(nextSong.dispose);

    await tester.pumpWidget(
      MaterialApp(
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          const SingleActivator(LogicalKeyboardKey.select):
              const ActivateIntent(),
        },
        home: Scaffold(
          body: DpadShell(
            sidebar: NavigationRail(
              selectedIndex: 0,
              onDestinationSelected: (index) => selectedTab = index,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home),
                  label: Text('Home'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.search),
                  label: Text('Search'),
                ),
              ],
            ),
            content: FocusScope(
              child: ListView(
                children: [
                  TextButton(
                    focusNode: firstSong,
                    onPressed: () {},
                    child: const Text('Song 1'),
                  ),
                  const SizedBox(height: 360),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          focusNode: lastVisibleSong,
                          onPressed: () {},
                          child: const Text('Song 2'),
                        ),
                      ),
                      DpadSecondaryAction(
                        child: IconButton(
                          focusNode: action,
                          onPressed: () {},
                          icon: const Icon(Icons.more_vert),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 90),
                  TextButton(
                    onPressed: () {},
                    focusNode: nextSong,
                    child: const Text('Next song'),
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
            player: Material(
              child: SizedBox(
                width: double.infinity,
                height: 100,
                child: RemoteAction(
                  onActivate: () => openedPlayer = true,
                  child: const Center(child: Text('Now playing')),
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

    firstSong.requestFocus();
    await tester.pump();
    await press(LogicalKeyboardKey.arrowLeft);
    expect(firstSong.hasFocus, isFalse);
    await press(LogicalKeyboardKey.arrowDown);
    await press(LogicalKeyboardKey.select);
    expect(selectedTab, 1);
    await press(LogicalKeyboardKey.arrowRight);
    expect(firstSong.hasFocus, isTrue);

    expect(
      tester.getBottomLeft(find.byType(ListView)).dy,
      tester.getTopLeft(find.byType(RemoteAction)).dy,
    );

    await press(LogicalKeyboardKey.arrowDown);
    expect(lastVisibleSong.hasFocus, isTrue);
    await press(LogicalKeyboardKey.arrowRight);
    expect(action.hasFocus, isTrue);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(lastVisibleSong.hasFocus, isTrue);

    await press(LogicalKeyboardKey.arrowDown);
    expect(nextSong.hasFocus, isTrue);
    expect(action.hasFocus, isFalse);
    await press(LogicalKeyboardKey.arrowUp);
    expect(lastVisibleSong.hasFocus, isTrue);
    await press(LogicalKeyboardKey.arrowDown);
    expect(nextSong.hasFocus, isTrue);

    // A lazy list may scroll through its remaining trailing padding first.
    for (var pressCount = 0; pressCount < 4; pressCount++) {
      await press(LogicalKeyboardKey.arrowDown);
    }
    expect(nextSong.hasFocus, isFalse);
    await press(LogicalKeyboardKey.select);
    expect(openedPlayer, isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    expect(nextSong.hasFocus, isTrue);
  });

  testWidgets('compact navigation never overlaps lazy rows or the player', (
    tester,
  ) async {
    final start = FocusNode();
    addTearDown(start.dispose);
    var selectedSong = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 450,
            height: 380,
            child: Scaffold(
              body: DpadShell(
                sidebar: null,
                content: ListView.builder(
                  itemCount: 15,
                  itemExtent: 64,
                  itemBuilder: (context, index) => TextButton(
                    focusNode: index == 0 ? start : null,
                    onPressed: () => selectedSong = index,
                    child: Text('Track $index'),
                  ),
                ),
                player: const SizedBox(
                  height: 72,
                  child: Text('Now playing'),
                ),
                bottomNavigation: TextButton(
                  onPressed: () {},
                  child: const Text('Library'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    start.requestFocus();
    await tester.pump();
    for (var index = 0; index < 15; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selectedSong, index);
      if (index < 14) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
      }
    }
    expect(
      tester.getBottomLeft(find.byType(ListView)).dy,
      tester.getTopLeft(find.text('Now playing')).dy,
    );
  });
}
