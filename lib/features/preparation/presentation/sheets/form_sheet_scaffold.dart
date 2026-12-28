import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';

class FormSheetScaffold extends StatefulWidget {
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
  State<FormSheetScaffold> createState() => _FormSheetScaffoldState();
}

class _FormSheetScaffoldState extends State<FormSheetScaffold> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _scrollKey = GlobalKey();
  double _lastKeyboardInset = 0;
  bool _revealScheduled = false;
  bool _revealTrackKeyboard = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _lastKeyboardInset) {
      final opening = inset > _lastKeyboardInset;
      _lastKeyboardInset = inset;
      if (inset > 0) {
        _scheduleRevealFocused(trackKeyboard: opening);
      }
    }
  }

  void _onFocusChanged() {
    if (!mounted) return;
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      _scheduleRevealFocused();
    }
  }

  void _scheduleRevealFocused({bool trackKeyboard = false}) {
    if (trackKeyboard) _revealTrackKeyboard = true;
    if (_revealScheduled) return;
    _revealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealScheduled = false;
      final track = _revealTrackKeyboard;
      _revealTrackKeyboard = false;
      if (mounted) _revealFocused(trackKeyboard: track);
    });
  }

  void _revealFocused({bool trackKeyboard = false}) {
    if (!_scrollController.hasClients) return;
    final focusContext = FocusManager.instance.primaryFocus?.context;
    final viewportContext = _scrollKey.currentContext;
    if (focusContext == null || viewportContext == null) return;

    final focusedObject = focusContext.findRenderObject();
    final viewportObject = viewportContext.findRenderObject();
    if (focusedObject is! RenderBox ||
        viewportObject is! RenderBox ||
        !focusedObject.attached ||
        !viewportObject.attached ||
        !focusedObject.hasSize ||
        !viewportObject.hasSize) {
      return;
    }

    final focusTop = focusedObject.localToGlobal(Offset.zero).dy;
    final focusBottom = focusTop + focusedObject.size.height;
    final viewportTop = viewportObject.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + viewportObject.size.height;
    final mediaQuery = MediaQuery.of(context);
    final keyboardTop =
        mediaQuery.size.height - mediaQuery.viewInsets.bottom;
    final visibleBottom =
        viewportBottom < keyboardTop ? viewportBottom : keyboardTop;
    const margin = 28.0;
    final maxVisibleBottom = visibleBottom - margin;
    final minVisibleTop = viewportTop + margin;

    double? targetOffset;
    if (focusBottom > maxVisibleBottom) {
      targetOffset =
          _scrollController.offset + (focusBottom - maxVisibleBottom);
    } else if (focusTop < minVisibleTop) {
      targetOffset = _scrollController.offset - (minVisibleTop - focusTop);
    }
    if (targetOffset == null) return;

    final position = _scrollController.position;
    final clamped = targetOffset.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((clamped - position.pixels).abs() < 1) return;
    if (trackKeyboard) {
      // Ikuti animasi keyboard per frame agar konten naik bersamaan dengan
      // keyboard tanpa menunggu keyboard selesai terbuka.
      _scrollController.jumpTo(clamped);
    } else {
      _scrollController.animateTo(
        clamped,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    }
  }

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
                    widget.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: neu.ink,
                    ),
                  ),
                ),
                if (widget.onDelete != null)
                  NeuIconButton(
                    icon: LucideIcons.trash2,
                    tooltip: 'Hapus',
                    color: AppTheme.error,
                    onPressed: widget.onDelete,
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
              key: _scrollKey,
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardInset),
              child: widget.child,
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
                      label: widget.saving ? 'Menyimpan...' : widget.saveLabel,
                      variant: NeuButtonVariant.primary,
                      expand: true,
                      icon: widget.saving ? null : LucideIcons.check,
                      onPressed: widget.saving ? null : widget.onSave,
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
