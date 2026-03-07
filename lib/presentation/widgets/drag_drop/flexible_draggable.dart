import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FlexibleDraggable<T extends Object> extends StatelessWidget {
  final T data;
  final Widget child;
  final Widget? feedback;
  final Widget? childWhenDragging;
  final Axis? affinity;
  final Offset feedbackOffset;
  final bool dragAnchorStrategy;
  final DragAnchorStrategy? dragAnchor;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragCompleted;
  final void Function(DraggableDetails)? onDragEnd;
  final void Function(Velocity, Offset)? onDraggableCanceled;
  final bool ignoringFeedbackPointer;

  const FlexibleDraggable({
    super.key,
    required this.data,
    required this.child,
    this.feedback,
    this.childWhenDragging,
    this.affinity,
    this.feedbackOffset = Offset.zero,
    this.dragAnchorStrategy = false,
    this.dragAnchor,
    this.onDragStarted,
    this.onDragCompleted,
    this.onDragEnd,
    this.onDraggableCanceled,
    this.ignoringFeedbackPointer = true,
  });

  @override
  Widget build(BuildContext context) {
    return Draggable<T>(
      data: data,
      affinity: affinity,
      feedback: feedback ?? Material(
        color: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 1.0, end: 1.1),
          duration: const Duration(milliseconds: 100),
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: 0.9,
                child: this.child,
              ),
            );
          },
        ),
      ),
      childWhenDragging: childWhenDragging ?? Opacity(
        opacity: 0.3,
        child: child,
      ),
      feedbackOffset: feedbackOffset,
      dragAnchorStrategy: dragAnchor ?? childDragAnchorStrategy,
      onDragStarted: () {
        HapticFeedback.lightImpact();
        onDragStarted?.call();
      },
      onDragCompleted: onDragCompleted,
      onDraggableCanceled: onDraggableCanceled,
      onDragEnd: onDragEnd,
      ignoringFeedbackPointer: ignoringFeedbackPointer,
      child: child,
    );
  }
}
