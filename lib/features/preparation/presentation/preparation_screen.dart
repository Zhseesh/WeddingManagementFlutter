import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/providers/navigation_providers.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/features/checklist/presentation/checklist_form_sheet.dart';
import 'package:weddingmanagementf/features/dowry/presentation/dowry_form_sheet.dart';
import 'package:weddingmanagementf/features/engagement/presentation/engagement_form_sheet.dart';
import 'package:weddingmanagementf/features/guests/presentation/guest_form_sheet.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/checklist_tab.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/dowry_tab.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/engagement_tab.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/guest_tab.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/reminder_tab.dart';
import 'package:weddingmanagementf/features/preparation/presentation/tabs/vendor_tab.dart';
import 'package:weddingmanagementf/features/reminders/presentation/reminder_form_sheet.dart';
import 'package:weddingmanagementf/features/vendors/presentation/vendor_form_sheet.dart';

class PreparationScreen extends ConsumerStatefulWidget {
  const PreparationScreen({super.key});

  @override
  ConsumerState<PreparationScreen> createState() => _PreparationScreenState();
}

class _PreparationScreenState extends ConsumerState<PreparationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final ScrollController _tabScrollController = ScrollController();
  final GlobalKey _tabBarKey = GlobalKey();
  final List<GlobalKey> _tabKeys = List.generate(6, (_) => GlobalKey());
  int _lastVisibleTab = -1;
  bool _tabScrollScheduled = false;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(prepTabProvider).clamp(0, 5);
    _tab = TabController(length: 6, vsync: this, initialIndex: initialIndex);
    _lastVisibleTab = initialIndex;

    _tab.addListener(() {
      if (mounted) {
        setState(() {});
        if (ref.read(prepTabProvider) != _tab.index) {
          ref.read(prepTabProvider.notifier).state = _tab.index;
        }
        if (_lastVisibleTab != _tab.index) {
          _lastVisibleTab = _tab.index;
          _scheduleTabVisible(_tab.index);
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureTabVisible(initialIndex, animate: false);
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    _tabScrollController.dispose();
    super.dispose();
  }

  void _scheduleTabVisible(int index) {
    if (_tabScrollScheduled) return;
    _tabScrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tabScrollScheduled = false;
      if (mounted) _ensureTabVisible(index);
    });
  }

  void _ensureTabVisible(int index, {bool animate = true}) {
    if (!_tabScrollController.hasClients) return;
    final chipContext = _tabKeys[index].currentContext;
    final barContext = _tabBarKey.currentContext;
    if (chipContext == null || barContext == null) return;

    final chipObject = chipContext.findRenderObject();
    final barObject = barContext.findRenderObject();
    if (chipObject is! RenderBox ||
        barObject is! RenderBox ||
        !chipObject.attached ||
        !barObject.attached ||
        !chipObject.hasSize ||
        !barObject.hasSize) {
      return;
    }

    final chipLeft = chipObject.localToGlobal(Offset.zero).dx;
    final chipRight = chipLeft + chipObject.size.width;
    final barLeft = barObject.localToGlobal(Offset.zero).dx;
    final barRight = barLeft + barObject.size.width;
    const margin = 12.0;

    final position = _tabScrollController.position;
    double? target;
    if (chipLeft < barLeft + margin) {
      target = position.pixels - ((barLeft + margin) - chipLeft);
    } else if (chipRight > barRight - margin) {
      target = position.pixels + (chipRight - (barRight - margin));
    }
    if (target == null) return;

    final clamped = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((clamped - position.pixels).abs() < 1) return;
    if (animate) {
      _tabScrollController.animateTo(
        clamped,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      _tabScrollController.jumpTo(clamped);
    }
  }

  void _onAdd() {
    switch (_tab.index) {
      case 0:
        showVendorFormSheet(context);
      case 1:
        showChecklistFormSheet(context);
      case 2:
        showEngagementFormSheet(context);
      case 3:
        showDowryFormSheet(context);
      case 4:
        showReminderFormSheet(context);
      case 5:
        showGuestAddDialog(context, ref);
    }
  }

  static const _tabLabels = [
    'Vendor',
    'Checklist',
    'Lamaran',
    'Seserahan',
    'Pengingat',
    'Tamu',
  ];

  static const _fabLabels = [
    'Vendor',
    'Checklist',
    'Lamaran',
    'Seserahan',
    'Pengingat',
    'Tamu',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    ref.listen<int>(prepTabProvider, (previous, next) {
      if (mounted && _tab.index != next) {
        _tab.animateTo(next);
      }
    });

    final targetIndex = ref.watch(prepTabProvider).clamp(0, 5);
    if (_tab.index != targetIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tab.index != targetIndex) {
          _tab.animateTo(targetIndex);
        }
      });
    }

    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Persiapan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('Vendor, kebutuhan, dan pengingat',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: palette.muted)),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
            child: SingleChildScrollView(
              key: _tabBarKey,
              controller: _tabScrollController,
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: AnimatedBuilder(
                  animation: _tab,
                  builder: (context, _) {
                    return Row(
                      children: List.generate(_tabLabels.length, (i) {
                        final active = _tab.index == i;
                        return Padding(
                          key: _tabKeys[i],
                          padding: const EdgeInsets.only(right: 8),
                          child: Semantics(
                            button: true,
                            selected: active,
                            label: _tabLabels[i],
                            child: NeuContainer(
                              style:
                                  active ? NeuStyle.inset : NeuStyle.extruded,
                              radius: 12,
                              distance: active ? 2 : 3,
                              blur: active ? 4 : 6,
                              color: active ? palette.softPrimary : palette.base,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              onTap: () => _tab.animateTo(i),
                              child: Text(
                                _tabLabels[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color:
                                      active ? palette.primary : palette.ink,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          TabBarView(
            controller: _tab,
            children: const [
              VendorTab(),
              ChecklistTab(),
              EngagementTab(),
              DowryTab(),
              ReminderTab(),
              GuestTab(),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: IgnorePointer(
              ignoring: isKeyboardOpen || _tab.indexIsChanging,
              child: AnimatedSlide(
                offset: isKeyboardOpen ? const Offset(0, 0.5) : Offset.zero,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: isKeyboardOpen ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Semantics(
                    button: true,
                    label: 'Tambah ${_fabLabels[_tab.index]}',
                    excludeSemantics: true,
                    child: NeuContainer(
                      style: NeuStyle.extruded,
                      radius: 18,
                      color: palette.primary,
                      distance: 4,
                      blur: 8,
                      accentShadow: true,
                      onTap: _onAdd,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.plus,
                              size: 20, color: palette.onPrimary),
                          const SizedBox(width: 6),
                          Text(
                            _fabLabels[_tab.index],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: palette.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
