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
import 'package:musify/widgets/equalizer_band_slider.dart';

void main() {
  testWidgets('vertical arrows choose the band and horizontal arrows change gain', (
    tester,
  ) async {
    final values = [0.0, 0.0];
    final committed = <(int, double)>[];
    final entry = FocusNode();
    addTearDown(entry.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                TextButton(
                  focusNode: entry,
                  onPressed: () {},
                  child: const Text('Preset'),
                ),
                for (var index = 0; index < values.length; index++)
                  EqualizerBandSlider(
                    frequency: index == 0 ? '60 Hz' : '250 Hz',
                    value: values[index],
                    min: -10,
                    max: 10,
                    label: '${values[index]} dB',
                    onChanged: (gain) =>
                        setState(() => values[index] = gain),
                    onChangeEnd: (gain) => committed.add((index, gain)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    entry.requestFocus();
    await tester.pump();
    await press(LogicalKeyboardKey.arrowDown);
    expect(FocusManager.instance.primaryFocus?.debugLabel, '60 Hz');
    await press(LogicalKeyboardKey.arrowRight);
    expect(values, [0.5, 0.0]);

    await press(LogicalKeyboardKey.arrowDown);
    expect(FocusManager.instance.primaryFocus?.debugLabel, '250 Hz');
    expect(values, [0.5, 0.0]);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(values, [0.5, -0.5]);

    await press(LogicalKeyboardKey.arrowUp);
    expect(FocusManager.instance.primaryFocus?.debugLabel, '60 Hz');
    await press(LogicalKeyboardKey.arrowUp);
    expect(entry.hasFocus, isTrue);
    expect(committed, [(0, 0.5), (1, -0.5)]);
  });
}
