import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

/// Field pilihan tanggal/jam dengan tampilan cekung neumorphism.
class NeuPickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData leadingIcon;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;
  final EdgeInsetsGeometry padding;

  const NeuPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.leadingIcon,
    this.onTap,
    this.onClear,
    this.clearTooltip,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Semantics(
      button: onTap != null,
      child: NeuContainer(
        style: NeuStyle.inset,
        radius: 14,
        color: neu.base,
        distance: 3,
        blur: 7,
        padding: padding,
        onTap: onTap,
        child: Row(
          children: [
            Icon(leadingIcon, size: 20, color: neu.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: neu.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: neu.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: clearTooltip ?? 'Hapus',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(LucideIcons.x, size: 18, color: neu.muted),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, size: 18, color: neu.muted),
            ],
          ],
        ),
      ),
    );
  }
}
