import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

/// Track cekung Neumorphic dengan isi berwarna aksen/semantik.
class NeuProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? color;

  const NeuProgressBar({
    super.key,
    required this.value,
    this.height = 10,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final fill = color ?? neu.primary;
    final track = neu.isDark
        ? const Color(0xFF151724)
        : const Color(0xFFD5DAE8);
    return NeuContainer(
      style: NeuStyle.inset,
      radius: height,
      color: track,
      distance: 3,
      blur: 6,
      height: height,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(height),
              boxShadow: [
                BoxShadow(
                  color: fill.withValues(alpha: 0.45),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
