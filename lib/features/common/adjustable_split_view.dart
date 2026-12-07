import 'package:flutter/material.dart';

/// Fluid adjustable split container with a draggable divider line & pill handle.
/// Moving the handle increases the size of one child while decreasing the other.
class AdjustableSplitView extends StatefulWidget {
  final Widget firstChild;
  final Widget secondChild;
  final double initialRatio;
  final double minRatio;
  final double maxRatio;
  final Axis direction;
  final double dividerSize;

  const AdjustableSplitView({
    super.key,
    required this.firstChild,
    required this.secondChild,
    this.initialRatio = 0.65,
    this.minRatio = 0.35,
    this.maxRatio = 0.85,
    this.direction = Axis.horizontal,
    this.dividerSize = 16.0,
  });

  @override
  State<AdjustableSplitView> createState() => _AdjustableSplitViewState();
}

class _AdjustableSplitViewState extends State<AdjustableSplitView> {
  late double _ratio;

  @override
  void initState() {
    super.initState();
    _ratio = widget.initialRatio;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = Theme.of(context).colorScheme.primary;

        if (widget.direction == Axis.vertical) {
          final totalHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : MediaQuery.of(context).size.height * 0.8;
          final availableHeight = (totalHeight - widget.dividerSize).clamp(100.0, double.infinity);
          final firstHeight = (availableHeight * _ratio).clamp(
            availableHeight * widget.minRatio,
            availableHeight * widget.maxRatio,
          );
          final secondHeight = availableHeight - firstHeight;

          return Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: firstHeight,
                width: double.infinity,
                child: widget.firstChild,
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (details) {
                  setState(() {
                    final newRatio = _ratio + (details.delta.dy / availableHeight);
                    _ratio = newRatio.clamp(widget.minRatio, widget.maxRatio);
                  });
                },
                onDoubleTap: () => setState(() => _ratio = widget.initialRatio),
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeRow,
                  child: SizedBox(
                    height: widget.dividerSize,
                    width: double.infinity,
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 2.0,
                            width: double.infinity,
                            color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                          ),
                          Tooltip(
                            message: 'Drag to adjust section heights',
                            child: Container(
                              width: 48,
                              height: 18,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E242F) : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.drag_handle,
                                size: 14,
                                color: accent,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            child: Tooltip(
                              message: 'Reset split to default',
                              child: InkWell(
                                onTap: () => setState(() => _ratio = widget.initialRatio),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1E242F) : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isDark ? Colors.white24 : Colors.black12,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.restart_alt, size: 11, color: isDark ? Colors.white70 : Colors.black87),
                                      const SizedBox(width: 2),
                                      Text(
                                        'Reset',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white70 : Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: secondHeight,
                width: double.infinity,
                child: widget.secondChild,
              ),
            ],
          );
        }

        // Horizontal split logic (Desktop / wide viewports)
        final isHorizontal = constraints.maxWidth >= 900;
        if (!isHorizontal) {
          // In compact fallback, stack vertically
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.firstChild,
              const SizedBox(height: 16),
              widget.secondChild,
            ],
          );
        }

        final availableWidth = constraints.maxWidth - widget.dividerSize;
        final firstWidth = (availableWidth * _ratio).clamp(
          availableWidth * widget.minRatio,
          availableWidth * widget.maxRatio,
        );
        final secondWidth = availableWidth - firstWidth;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: firstWidth,
              child: widget.firstChild,
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (details) {
                setState(() {
                  final newRatio = _ratio + (details.delta.dx / availableWidth);
                  _ratio = newRatio.clamp(widget.minRatio, widget.maxRatio);
                });
              },
              onDoubleTap: () => setState(() => _ratio = widget.initialRatio),
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: SizedBox(
                  width: widget.dividerSize,
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Subtle vertical divider line
                        Container(
                          width: 2.0,
                          height: 380,
                          color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                        ),
                        // Pill drag handle button
                        Tooltip(
                          message: 'Drag to adjust section sizes',
                          child: Container(
                            width: 15,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E242F) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.7),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.drag_indicator,
                              size: 11,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: secondWidth,
              child: widget.secondChild,
            ),
          ],
        );
      },
    );
  }
}
