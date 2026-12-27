import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

class NeuSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const NeuSegment({required this.value, required this.label, this.icon});
}

/// Kontrol segmen pilihan tunggal dengan track cekung dan segmen timbul.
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
    return NeuContainer(
      style: NeuStyle.inset,
      radius: 14,
      color: neu.base,
      distance: 3,
      blur: 7,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < segments.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == segments.length - 1 ? 0 : 4),
                child: _SegmentButton<T>(
                  segment: segments[i],
                  active: segments[i].value == selected,
                  onTap: () => onChanged(segments[i].value),
                ),
              ),
            ),
        ],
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
      child: NeuContainer(
        style: active ? NeuStyle.extruded : NeuStyle.flat,
        radius: 10,
        color: active ? neu.softPrimary : Colors.transparent,
        distance: 2,
        blur: 5,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        onTap: onTap,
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
    );
  }
}
