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

import 'package:musify/widgets/dpad_secondary_action.dart';

/// Routes directional focus between the sidebar, active page and mini player.
class DpadShell extends StatefulWidget {
  const DpadShell({
    required this.sidebar,
    required this.content,
    required this.player,
    this.bottomNavigation,
    super.key,
  });

  final Widget? sidebar;
  final Widget content;
  final Widget? player;
  final Widget? bottomNavigation;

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
  final _bottomNavigation = FocusScopeNode(debugLabel: 'Bottom navigation');
  FocusNode? _lastContentFocus;
  Rect? _lastContentBounds;

  @override
  void dispose() {
    _sidebar.dispose();
    _content.dispose();
    _player.dispose();
    _bottomNavigation.dispose();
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
        final context = node.context;
        final bounds = _bounds(node);
        if (node is FocusScopeNode ||
            context == null ||
            bounds == null ||
            bounds.isEmpty ||
            ModalRoute.isCurrentOf(context) == false) {
          return false;
        }
        var visibleBranch = true;
        context.visitAncestorElements((element) {
          final widget = element.widget;
          if (widget is Offstage && widget.offstage) visibleBranch = false;
          return visibleBranch;
        });
        return visibleBranch;
      });

  bool _isSecondary(FocusNode node) =>
      node.context?.findAncestorWidgetOfExactType<DpadSecondaryAction>() != null;

  bool _request(FocusNode? node) {
    if (node == null) return false;
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(node);
    return true;
  }

  bool _restoreContent({bool revealFollowing = false}) {
    final controls = _controls(_content);
    FocusNode? target;
    if (controls.contains(_lastContentFocus)) {
      target = _lastContentFocus;
    } else {
      final viewport = _bounds(_content);
      final previous = _lastContentBounds;
      var closest = double.infinity;
      for (final node in controls) {
        if (_isSecondary(node)) continue;
        final bounds = _bounds(node)!;
        if (viewport != null && !viewport.overlaps(bounds)) continue;
        final distance = previous == null
            ? bounds.top
            : (bounds.center - previous.center).distanceSquared;
        if (distance < closest) {
          target = node;
          closest = distance;
        }
      }
      target ??= controls.where((node) => !_isSecondary(node)).firstOrNull;
    }
    final targetContext = target?.context;
    if (revealFollowing && targetContext != null) {
      Scrollable.ensureVisible(targetContext, alignment: 0.25);
      target!.requestFocus();
      return true;
    }
    return _request(target);
  }

  bool _moveHorizontally(FocusNode current, Rect bounds, bool left) {
    final direction = left ? -1 : 1;
    FocusNode? next;
    var shortest = double.infinity;
    for (final node in _controls(_content)) {
      final other = _bounds(node)!;
      final distance = direction * (other.center.dx - bounds.center.dx);
      if (distance > 1 &&
          distance < shortest &&
          other.top < bounds.bottom &&
          other.bottom > bounds.top) {
        next = node;
        shortest = distance;
      }
    }
    if (_request(next)) return true;
    if (!left || widget.sidebar == null) return false;
    _lastContentFocus = current;
    _lastContentBounds = bounds;
    return _request(_sidebar.focusedChild ?? _controls(_sidebar).firstOrNull);
  }

  bool _moveVertically(
    FocusNode current,
    Rect bounds,
    bool down, {
    bool allowScroll = true,
  }) {
    final direction = down ? 1 : -1;
    FocusNode? next;
    var bestY = double.infinity;
    var bestX = double.infinity;
    for (final node in _controls(_content)) {
      if (_isSecondary(node)) continue;
      final other = _bounds(node)!;
      // Actions nested in a row and neighboring cards can have slightly
      // different centers. An overlapping control still belongs to this row.
      if (other.center.dy >= bounds.top &&
          other.center.dy <= bounds.bottom &&
          bounds.center.dy >= other.top &&
          bounds.center.dy <= other.bottom) {
        continue;
      }

      final dy = direction * (other.center.dy - bounds.center.dy);
      final dx = (other.center.dx - bounds.center.dx).abs();
      if (dy > 1 && (dy < bestY || (dy == bestY && dx < bestX))) {
        next = node;
        bestY = dy;
        bestX = dx;
      }
    }
    if (_request(next)) return true;

    final context = current.context;
    final position = context == null
        ? null
        : Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (allowScroll && position != null && position.hasContentDimensions) {
      final offset = (position.pixels +
              direction * position.viewportDimension * 0.4)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((offset - position.pixels).abs() > 1) {
        position.jumpTo(offset);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !current.hasPrimaryFocus) return;
          final rect = _bounds(current);
          if (rect != null) {
            _moveVertically(current, rect, down, allowScroll: false);
          }
        });
        return true;
      }
    }

    if (!down || !allowScroll) return false;
    _lastContentFocus = current;
    _lastContentBounds = bounds;
    return _request(
      _controls(_player).firstOrNull ??
          _controls(_bottomNavigation).firstOrNull,
    );
  }

  bool _moveFromContent(LogicalKeyboardKey key, FocusNode current) {
    final bounds = _bounds(current);
    if (bounds == null) return false;
    return switch (key) {
      LogicalKeyboardKey.arrowLeft => _moveHorizontally(current, bounds, true),
      LogicalKeyboardKey.arrowRight => _moveHorizontally(current, bounds, false),
      LogicalKeyboardKey.arrowUp => _moveVertically(current, bounds, false),
      LogicalKeyboardKey.arrowDown => _moveVertically(current, bounds, true),
      _ => false,
    };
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
    } else if (_sidebar.hasFocus) {
      if (key == LogicalKeyboardKey.arrowRight) {
        moved = _restoreContent();
      } else if (key == LogicalKeyboardKey.arrowDown &&
          identical(current, _controls(_sidebar).lastOrNull)) {
        moved = _request(_controls(_player).firstOrNull);
      }
    } else if (_player.hasFocus) {
      if (key == LogicalKeyboardKey.arrowUp) {
        moved = _restoreContent(revealFollowing: true);
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _request(_controls(_bottomNavigation).firstOrNull);
        return KeyEventResult.handled;
      }
    } else if (_bottomNavigation.hasFocus &&
        key == LogicalKeyboardKey.arrowUp) {
      moved = _request(_controls(_player).firstOrNull) || _restoreContent();
    }
    return moved ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKeyEvent,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                if (widget.sidebar case final sidebar?)
                  FocusScope(node: _sidebar, child: sidebar),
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
          ),
          if (widget.bottomNavigation case final navigation?)
            FocusScope(node: _bottomNavigation, child: navigation),
        ],
      ),
    );
  }
}
