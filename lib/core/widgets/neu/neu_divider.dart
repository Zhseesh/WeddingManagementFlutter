import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';

/// Garis alur terukir (grooved): 1px gelap di atas, 1px terang di bawah.
class NeuDivider extends StatelessWidget {
  final double indent;
  final double endIndent;
  final double height;

  const NeuDivider({
    super.key,
    this.indent = 0,
    this.endIndent = 0,
    this.height = 16,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return SizedBox(
      height: height,
      child: Center(
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: indent, end: endIndent),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(height: 1, color: neu.grooveLine),
              Container(height: 1, color: neu.grooveHighlight),
            ],
          ),
        ),
      ),
    );
  }
}
