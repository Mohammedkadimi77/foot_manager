import 'package:flutter/material.dart';

class FlexibleDragTarget<T extends Object> extends StatefulWidget {
  final Widget Function(BuildContext context, List<T?> candidateData, List<dynamic> rejectedData) builder;
  final DragTargetAcceptWithDetails<T>? onAccept;
  final DragTargetWillAcceptWithDetails<T>? onWillAccept;
  final DragTargetLeave<T>? onLeave;
  final DragTargetMove<T>? onMove;
  final HitTestBehavior hitTestBehavior;

  const FlexibleDragTarget({
    super.key,
    required this.builder,
    this.onAccept,
    this.onWillAccept,
    this.onLeave,
    this.onMove,
    this.hitTestBehavior = HitTestBehavior.deferToChild,
  });

  @override
  State<FlexibleDragTarget<T>> createState() => _FlexibleDragTargetState<T>();
}

class _FlexibleDragTargetState<T extends Object> extends State<FlexibleDragTarget<T>> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return DragTarget<T>(
      onWillAcceptWithDetails: (details) {
        setState(() => _isHovered = true);
        return widget.onWillAccept?.call(details) ?? true;
      },
      onLeave: (data) {
        setState(() => _isHovered = false);
        widget.onLeave?.call(data);
      },
      onAcceptWithDetails: (details) {
        setState(() => _isHovered = false);
        widget.onAccept?.call(details);
      },
      onMove: widget.onMove,
      hitTestBehavior: widget.hitTestBehavior,
      builder: (context, candidateData, rejectedData) {
        return AnimatedScale(
          scale: _isHovered ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: _isHovered ? Colors.white.withOpacity(0.1) : Colors.transparent,
              border: _isHovered ? Border.all(color: Colors.white.withOpacity(0.3), width: 2) : null,
              boxShadow: _isHovered ? [BoxShadow(color: Colors.white.withOpacity(0.1), blurRadius: 10)] : null,
            ),
            child: widget.builder(context, candidateData, rejectedData),
          ),
        );
      },
    );
  }
}
