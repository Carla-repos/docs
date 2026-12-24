import 'package:flutter/material.dart';

/// An [InkWell] that lights up in the very frame of the touch. Inside a list,
/// InkWell alone waits 100 ms to know that it isn't a scroll, and its ink is
/// under the background of the child.
class Pressable extends StatefulWidget {
  final VoidCallback? onTap;
  final ValueChanged<bool>? onHover;
  final double radius;
  final Widget child;
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.onHover,
    this.radius = 0,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  Offset? _down;

  void _release() {
    if (_down != null) setState(() => _down = null);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    if (widget.onTap == null) return widget.child;
    return Listener(
      onPointerDown: (e) => setState(() => _down = e.position),
      onPointerMove: (e) {
        // it became a scroll
        if (_down != null && (e.position - _down!).distance > 10) _release();
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onTap,
          onHover: widget.onHover,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            // at once when pressed, and a short fade after
            duration: Duration(milliseconds: _down == null ? 220 : 0),
            foregroundDecoration: BoxDecoration(
              color: Colors.white.withValues(alpha: _down == null ? 0 : .16),
              borderRadius: radius,
            ),
            // the text of a button is not selected
            child: SelectionContainer.disabled(child: widget.child),
          ),
        ),
      ),
    );
  }
}
