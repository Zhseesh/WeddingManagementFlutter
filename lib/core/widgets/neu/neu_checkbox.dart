import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

/// Checkbox neumorphism dengan area sentuh 44px.
class NeuCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?>? onChanged;
  final String? semanticLabel;

  const NeuCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final enabled = onChanged != null;
    return Semantics(
      checked: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: NeuContainer(
              style: NeuStyle.inset,
              radius: 8,
              width: 28,
              height: 28,
              color: value ? neu.softPrimary : neu.base,
              distance: 2,
              blur: 4,
              child: value
                  ? Icon(LucideIcons.check, size: 18, color: neu.primary)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
