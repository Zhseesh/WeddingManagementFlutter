import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

class NeuSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const NeuSegment({required this.value, required this.label, this.icon});
}

/// Kontrol segmen pilihan tunggal dengan track cekung dan pill aktif yang
/// meluncur mengikuti segmen terpilih.
class NeuSegmentedControl<T> extends StatelessWidget {
  final List<NeuSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const NeuSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final index = segments.indexWhere((s) => s.value == selected);
    final selectedIndex = index < 0 ? 0 : index;
    return NeuContainer(
      style: NeuStyle.inset,
      radius: 14,
      color: neu.base,
      distance: 3,
      blur: 7,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: 40,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segmentWidth =
                segments.isEmpty ? 0.0 : constraints.maxWidth / segments.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  left: selectedIndex * segmentWidth,
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: IgnorePointer(
                    child: NeuContainer(
                      style: NeuStyle.extruded,
                      radius: 10,
                      color: neu.softPrimary,
                      distance: 2,
                      blur: 5,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < segments.length; i++)
                        Expanded(
                          child: _SegmentButton<T>(
                            segment: segments[i],
                            active: segments[i].value == selected,
                            onTap: () => onChanged(segments[i].value),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  final NeuSegment<T> segment;
  final bool active;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.segment,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (segment.icon != null) ...[
                Icon(
                  segment.icon,
                  size: 16,
                  color: active ? neu.primary : neu.muted,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  segment.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? neu.primary : neu.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
