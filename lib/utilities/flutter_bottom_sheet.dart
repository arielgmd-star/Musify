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

PersistentBottomSheetController? _currentBottomSheetController;

PersistentBottomSheetController? showCustomBottomSheet(
  BuildContext context,
  Widget content,
) {
  final size = MediaQuery.sizeOf(context);
  final colorScheme = Theme.of(context).colorScheme;

  final keyboardNavigation =
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
  final openingFocus = keyboardNavigation
      ? FocusManager.instance.primaryFocus
      : null;

  final controller = showBottomSheet(
    enableDrag: true,
    context: context,
    builder: (context) => _BottomSheetFocus(
      autofocus: keyboardNavigation,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: size.width * 0.92,
                maxHeight: size.height * 0.65,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 16),
                child: content,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  _currentBottomSheetController = controller;
  controller.closed.whenComplete(() {
    if (_currentBottomSheetController != null &&
        _currentBottomSheetController != controller) {
      return;
    }
    if (_currentBottomSheetController == controller) {
      _currentBottomSheetController = null;
    }
    final currentFocus = FocusManager.instance.primaryFocus;
    if (openingFocus != null &&
        openingFocus.context?.mounted == true &&
        openingFocus.canRequestFocus &&
        (currentFocus == null || currentFocus is FocusScopeNode)) {
      openingFocus.requestFocus();
    }
  });

  return controller;
}

bool closeCurrentBottomSheet() {
  final controller = _currentBottomSheetController;
  _currentBottomSheetController = null;
  if (controller == null) return false;

  try {
    controller.close();
    return true;
  } catch (_) {
    return false;
  }
}

/// Persistent sheets share a route with the page, so they need their own
/// traversal boundary and must take keyboard focus when opened with a remote.
class _BottomSheetFocus extends StatefulWidget {
  const _BottomSheetFocus({required this.autofocus, required this.child});

  final bool autofocus;
  final Widget child;

  @override
  State<_BottomSheetFocus> createState() => _BottomSheetFocusState();
}

class _BottomSheetFocusState extends State<_BottomSheetFocus> {
  final _scope = FocusScopeNode(
    debugLabel: 'Bottom sheet',
    directionalTraversalEdgeBehavior: TraversalEdgeBehavior.stop,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.autofocus) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _scope.hasFocus) return;
      final firstControl = _scope.traversalDescendants.firstOrNull;
      (firstControl ?? _scope).requestFocus();
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _scope,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        final direction = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => TraversalDirection.up,
          LogicalKeyboardKey.arrowDown => TraversalDirection.down,
          LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
          LogicalKeyboardKey.arrowRight => TraversalDirection.right,
          _ => null,
        };
        if (direction == null) return KeyEventResult.ignored;

        final focused = FocusManager.instance.primaryFocus;
        focused?.focusInDirection(direction);
        return KeyEventResult.handled;
      },
      child: widget.child,
    );
  }
}
