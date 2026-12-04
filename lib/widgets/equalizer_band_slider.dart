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
import 'package:material_ui/material_ui.dart';

/// A horizontal gain control that leaves Up and Down for band navigation.
class EqualizerBandSlider extends StatefulWidget {
  const EqualizerBandSlider({
    required this.frequency,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
    required this.onChangeEnd,
    super.key,
  });

  final String frequency;
  final double value;
  final double min;
  final double max;
  final String label;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  State<EqualizerBandSlider> createState() => _EqualizerBandSliderState();
}

class _EqualizerBandSliderState extends State<EqualizerBandSlider> {
  bool _hasFocus = false;
  double? _pendingGain;

  void _commitGain() {
    final gain = _pendingGain;
    _pendingGain = null;
    if (gain != null) widget.onChangeEnd(gain);
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -0.5,
      LogicalKeyboardKey.arrowRight => 0.5,
      _ => null,
    };
    if (step == null || widget.min >= widget.max) {
      return KeyEventResult.ignored;
    }

    if (event is KeyUpEvent) {
      _commitGain();
    } else if (event is KeyDownEvent || event is KeyRepeatEvent) {
      final current = _pendingGain ?? widget.value;
      final gain = (current + step).clamp(widget.min, widget.max);
      if (gain != current) {
        _pendingGain = gain;
        widget.onChanged(gain);
      }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final divisions = ((widget.max - widget.min) * 2).round();
    return Focus(
      debugLabel: widget.frequency,
      onKeyEvent: _onKeyEvent,
      onFocusChange: (hasFocus) {
        if (!hasFocus) _commitGain();
        if (mounted) setState(() => _hasFocus = hasFocus);
      },
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: _hasFocus
              ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2)
              : null,
        ),
        child: ExcludeFocus(
          child: Slider.adaptive(
            value: widget.value,
            min: widget.min,
            max: widget.max,
            divisions: divisions > 0 ? divisions : null,
            label: widget.label,
            onChanged: widget.onChanged,
            onChangeEnd: widget.onChangeEnd,
          ),
        ),
      ),
    );
  }
}
