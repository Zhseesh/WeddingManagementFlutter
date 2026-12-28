import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';

class FormSheetScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback onSave;
  final String saveLabel;
  final bool saving;
  final VoidCallback? onDelete;

  const FormSheetScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.onSave,
    this.saveLabel = 'Simpan',
    this.saving = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final keyboardInset = mediaQuery.viewInsets.bottom;
    final screenHeight = mediaQuery.size.height;
    final topSafeArea = mediaQuery.padding.top;

    // Sheet tetap menempel di bawah layar; keyboard menimpa bagian bawah
    // sheet tanpa mengangkat tombol aksi. Padding bawah pada area scroll
    // memberi ruang agar isi form tetap bisa digulir di atas keyboard.
    final availableHeight =
        (screenHeight - topSafeArea).clamp(0.0, double.infinity);
    final maxSheetHeight = availableHeight * 0.92;

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
        decoration: BoxDecoration(
          color: neu.base,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: neu.lightShadow,
              offset: const Offset(0, -4),
              blurRadius: 12,
            ),
            BoxShadow(
              color: neu.darkShadow,
              offset: const Offset(0, 6),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle cekung sebagai penanda sheet bisa ditarik.
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: NeuContainer(
                style: NeuStyle.inset,
                radius: 3,
                width: 44,
                height: 5,
                distance: 2,
                blur: 4,
                color: neu.line,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: neu.ink,
                      ),
                    ),
                  ),
                  if (onDelete != null)
                    NeuIconButton(
                      icon: LucideIcons.trash2,
                      tooltip: 'Hapus',
                      color: AppTheme.error,
                      onPressed: onDelete,
                    ),
                  const SizedBox(width: 8),
                  NeuIconButton(
                    icon: LucideIcons.x,
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const NeuDivider(height: 2, indent: 16, endIndent: 16),
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardInset),
                child: child,
              ),
            ),
            const NeuDivider(height: 2, indent: 16, endIndent: 16),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: NeuButton(
                        label: 'Batal',
                        variant: NeuButtonVariant.surface,
                        expand: true,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeuButton(
                        label: saving ? 'Menyimpan...' : saveLabel,
                        variant: NeuButtonVariant.primary,
                        expand: true,
                        icon: saving ? null : LucideIcons.check,
                        onPressed: saving ? null : onSave,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  }
}
