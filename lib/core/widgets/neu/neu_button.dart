import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';

enum NeuButtonVariant { primary, surface, soft, danger }

/// Tombol Neumorphic dengan umpan balik tekan taktil.
///
/// Tekan mengecilkan bayangan dan menggeser permukaan ke mode cekung selama
/// 120ms, lalu kembali timbul saat dilepas.
class NeuButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final NeuButtonVariant variant;
  final bool expand;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double minHeight;
  final String? semanticLabel;

  const NeuButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = NeuButtonVariant.primary,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.radius = 14,
    this.minHeight = 48,
    this.semanticLabel,
  });

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final enabled = widget.onPressed != null;

    late final Color bg;
    late final Color fg;
    switch (widget.variant) {
      case NeuButtonVariant.primary:
        bg = neu.primary;
        fg = neu.onPrimary;
      case NeuButtonVariant.surface:
        bg = neu.base;
        fg = neu.ink;
      case NeuButtonVariant.soft:
        bg = neu.softPrimary;
        fg = neu.primary;
      case NeuButtonVariant.danger:
        bg = neu.softError;
        fg = AppTheme.error;
    }

    final decoration = BoxDecoration(
      color: enabled ? bg : neu.line,
      borderRadius: BorderRadius.circular(widget.radius),
      boxShadow: !enabled || _pressed
          ? null
          : widget.variant == NeuButtonVariant.primary
              ? [
                  BoxShadow(
                    color: neu.accentDarkShadow,
                    offset: const Offset(4, 4),
                    blurRadius: 10,
                  ),
                  BoxShadow(
                    color: neu.accentLightShadow,
                    offset: const Offset(-4, -4),
                    blurRadius: 10,
                  ),
                ]
              : neu.extrudedShadows(distance: _pressed ? 2 : 4, blur: 9),
    );

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: enabled ? fg : neu.muted),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: enabled ? fg : neu.muted,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          constraints: BoxConstraints(
            minHeight: widget.minHeight,
            minWidth: widget.expand ? double.infinity : 44,
          ),
          padding: widget.padding,
          decoration: decoration,
          child: content,
        ),
      ),
    );
  }
}

/// Baris aksi dialog seragam: tombol sekunder surface dan primer aksen/danger.
class NeuDialogActions extends StatelessWidget {
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final NeuButtonVariant primaryVariant;
  final IconData? primaryIcon;

  const NeuDialogActions({
    super.key,
    this.secondaryLabel,
    this.onSecondary,
    required this.primaryLabel,
    this.onPrimary,
    this.primaryVariant = NeuButtonVariant.primary,
    this.primaryIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (secondaryLabel != null) ...[
          Expanded(
            child: NeuButton(
              label: secondaryLabel!,
              variant: NeuButtonVariant.surface,
              minHeight: 44,
              onPressed: onSecondary,
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: NeuButton(
            label: primaryLabel,
            icon: primaryIcon,
            variant: primaryVariant,
            minHeight: 44,
            onPressed: onPrimary,
          ),
        ),
      ],
    );
  }
}

/// Tombol ikon bulat neumorphic dengan area sentuh minimal 44px.
class NeuIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final double size;
  final double iconSize;

  const NeuIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.size = 44,
    this.iconSize = 20,
  });

  @override
  State<NeuIconButton> createState() => _NeuIconButtonState();
}

class _NeuIconButtonState extends State<NeuIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final enabled = widget.onPressed != null;
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: neu.base,
              shape: BoxShape.circle,
              boxShadow: !enabled || _pressed
                  ? null
                  : neu.extrudedShadows(distance: 3, blur: 7),
            ),
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: enabled ? (widget.color ?? neu.ink) : neu.muted,
            ),
          ),
        ),
      ),
    );
  }
}
