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

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Routes directional focus between the sidebar, active page and mini player.
class DpadShell extends StatefulWidget {
  const DpadShell({
    required this.sidebar,
    required this.content,
    required this.player,
    super.key,
  });

  final Widget sidebar;
  final Widget content;
  final Widget? player;

  @override
  State<DpadShell> createState() => _DpadShellState();
}

class _DpadShellState extends State<DpadShell> {
  final _sidebar = FocusScopeNode(debugLabel: 'Sidebar');
  final _content = FocusScopeNode(debugLabel: 'Content');
  final _player = FocusScopeNode(
    debugLabel: 'Mini player',
    directionalTraversalEdgeBehavior: TraversalEdgeBehavior.stop,
  );
  FocusNode? _lastContentFocus;

  @override
  void dispose() {
    _sidebar.dispose();
    _content.dispose();
    _player.dispose();
    super.dispose();
  }

  Rect? _bounds(FocusNode? node) {
    final box = node?.context?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  Iterable<FocusNode> _controls(FocusScopeNode scope) =>
      scope.traversalDescendants.where((node) {
        final bounds = _bounds(node);
        return node is! FocusScopeNode && bounds != null && !bounds.isEmpty;
      });

  bool _request(FocusNode? node) {
    if (node == null) return false;
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(node);
    return true;
  }

  bool _restoreContent({bool revealFollowing = false}) {
    final controls = _controls(_content);
    final target = controls.contains(_lastContentFocus)
        ? _lastContentFocus
        : controls.firstOrNull;
    final targetContext = target?.context;
    if (revealFollowing && targetContext != null) {
      Scrollable.ensureVisible(targetContext, alignment: 0.25);
      target!.requestFocus();
      return true;
    }
    return _request(target);
  }

  bool _moveFromContent(LogicalKeyboardKey key, FocusNode current) {
    final bounds = _bounds(current);
    if (bounds == null) return false;

    if (key == LogicalKeyboardKey.arrowLeft) {
      // Let controls within the same row (e.g. a song's overflow menu)
      // retain their normal horizontal navigation.
      final hasControlToLeft = _controls(_content).any((node) {
        final other = _bounds(node)!;
        return other.center.dx < bounds.center.dx &&
            other.top < bounds.bottom &&
            other.bottom > bounds.top;
      });
      if (hasControlToLeft) return false;
      _lastContentFocus = current;
      return _request(_sidebar.focusedChild ?? _controls(_sidebar).firstOrNull);
    }

    if (key == LogicalKeyboardKey.arrowDown && widget.player != null) {
      final viewportBottom = _bounds(_content)?.bottom;
      if (viewportBottom == null) return false;
      FocusNode? next;
      var bestY = double.infinity;
      var bestX = double.infinity;
      for (final node in _controls(_content)) {
        final other = _bounds(node)!;
        final dy = other.center.dy - bounds.center.dy;
        final dx = (other.center.dx - bounds.center.dx).abs();
        if (other.bottom <= viewportBottom &&
            dy > 0 &&
            (dy < bestY || (dy == bestY && dx < bestX))) {
          next = node;
          bestY = dy;
          bestX = dx;
        }
      }
      if (_request(next)) return true;
      _lastContentFocus = current;
      return _request(_controls(_player).firstOrNull);
    }

    return false;
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final current = FocusManager.instance.primaryFocus;
    if (current == null || (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    bool moved = false;
    if (_content.hasFocus) {
      moved = _moveFromContent(key, current);
    } else if (_sidebar.hasFocus && key == LogicalKeyboardKey.arrowRight) {
      moved = _restoreContent();
    } else if (_player.hasFocus) {
      if (key == LogicalKeyboardKey.arrowUp) {
        moved = _restoreContent(revealFollowing: true);
      } else if (key == LogicalKeyboardKey.arrowDown) {
        return KeyEventResult.handled;
      }
    }
    return moved ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKeyEvent,
      child: Row(
        children: [
          FocusScope(node: _sidebar, child: widget.sidebar),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRect(
                    child: FocusScope(node: _content, child: widget.content),
                  ),
                ),
                if (widget.player case final player?)
                  FocusScope(node: _player, child: player),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
