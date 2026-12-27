import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

/// Saklar neumorphism dengan track cekung dan knob timbul.
class NeuSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  const NeuSwitch({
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
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: NeuContainer(
          style: NeuStyle.inset,
          radius: 15,
          color: value ? neu.softPrimary : neu.base,
          distance: 2,
          blur: 5,
          width: 54,
          height: 30,
          padding: const EdgeInsets.all(3),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: NeuContainer(
              style: NeuStyle.extruded,
              radius: 12,
              color: value ? neu.primary : neu.base,
              accentShadow: value,
              distance: 2,
              blur: 4,
              width: 24,
              height: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class NeuSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const NeuSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: NeuContainer(
          style: NeuStyle.inset,
          radius: 14,
          color: neu.base,
          distance: 3,
          blur: 7,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: neu.ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(fontSize: 11, color: neu.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              NeuSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
