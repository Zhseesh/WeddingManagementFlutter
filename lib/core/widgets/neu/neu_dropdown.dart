import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

class _DropdownChoice<T> {
  final T? value;

  const _DropdownChoice(this.value);
}

/// Dropdown field neumorphism yang membuka menu di bawah field tanpa
/// menyelaraskan item terpilih dengan posisi field.
class NeuDropdownField<T> extends StatefulWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final Color? dropdownColor;
  final BorderRadius? borderRadius;

  const NeuDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.decoration = const InputDecoration(),
    this.dropdownColor,
    this.borderRadius,
  });

  @override
  State<NeuDropdownField<T>> createState() => _NeuDropdownFieldState<T>();
}

class _NeuDropdownFieldState<T> extends State<NeuDropdownField<T>> {
  bool _menuOpen = false;

  DropdownMenuItem<T>? get _selectedItem {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return null;
  }

  Future<void> _openMenu(BuildContext fieldContext) async {
    final fieldBox = fieldContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(fieldContext);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (fieldBox == null || overlayBox == null) return;

    final neu = AppTheme.of(fieldContext);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _menuOpen = true);

    final topLeft = fieldBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final fieldRect = topLeft & fieldBox.size;
    final menuWidth = fieldRect.width > 320 ? fieldRect.width : 320.0;
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(fieldRect.left, fieldRect.bottom + 4, fieldRect.width, 0),
      Offset.zero & overlayBox.size,
    );

    final choice = await showMenu<_DropdownChoice<T>>(
      context: fieldContext,
      position: position,
      color: widget.dropdownColor ?? neu.base,
      surfaceTintColor: Colors.transparent,
      shadowColor: neu.darkShadow,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: widget.borderRadius ?? BorderRadius.circular(16),
      ),
      constraints: BoxConstraints(
        minWidth: fieldRect.width,
        maxWidth: menuWidth,
      ),
      items: widget.items
          .map(
            (item) => PopupMenuItem<_DropdownChoice<T>>(
              value: _DropdownChoice<T>(item.value),
              child: item.child,
            ),
          )
          .toList(),
    );

    if (mounted) setState(() => _menuOpen = false);
    if (choice != null) {
      widget.onChanged?.call(choice.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final selected = _selectedItem;
    final enabled = widget.onChanged != null && widget.items.isNotEmpty;
    final hint = widget.decoration.hintText ?? '';
    final prefixIcon = widget.decoration.prefixIcon;
    final surfaceColor = _menuOpen
        ? Color.lerp(neu.base, neu.primary, neu.isDark ? 0.10 : 0.055)!
        : neu.base;

    return Builder(
      builder: (fieldContext) {
        return Semantics(
          button: true,
          enabled: enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? () => _openMenu(fieldContext) : null,
            child: NeuContainer(
              style: NeuStyle.inset,
              radius: 14,
              color: surfaceColor,
              distance: 3,
              blur: 7,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  if (prefixIcon != null) ...[
                    IconTheme(
                      data: IconThemeData(color: neu.muted, size: 20),
                      child: prefixIcon,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: selected != null
                        ? DefaultTextStyle(
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: enabled ? neu.ink : neu.muted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            child: selected.child,
                          )
                        : Text(
                            hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: neu.muted,
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    LucideIcons.chevronDown,
                    size: 20,
                    color: enabled ? neu.muted : neu.muted.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
