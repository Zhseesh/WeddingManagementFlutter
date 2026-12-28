import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/budget/data/budget_model.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  Future<void> _addCategory(BuildContext context, WidgetRef ref, int budgetId, int currentSortOrder) async {
    final nameCtrl = TextEditingController();
    final allocCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Kategori'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeuTextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  hintText: 'Nama',
                  prefixIcon: Icon(LucideIcons.tag),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib' : null,
              ),
              const SizedBox(height: 8),
              NeuTextFormField(
                controller: allocCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [CurrencyInputFormatter()],
                decoration: const InputDecoration(
                  hintText: 'Alokasi',
                  prefixText: 'Rp ',
                  prefixIcon: Icon(LucideIcons.wallet),
                ),
              ),
            ],
          ),
        ),
        actions: [
          NeuDialogActions(
            secondaryLabel: 'Batal',
            onSecondary: () => Navigator.pop(ctx, false),
            primaryLabel: 'Simpan',
            onPrimary: () {
              if (formKey.currentState?.validate() ?? false) Navigator.pop(ctx, true);
            },
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(budgetRepositoryProvider).createCategory(
        budgetId: budgetId,
        name: nameCtrl.text.trim(),
        allocatedAmount: CurrencyFormatter.parse(allocCtrl.text),
        sortOrder: currentSortOrder + 1,
      );
      ref.invalidate(categorySpendingProvider);
      ref.invalidate(budgetCategoriesProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _editAllocation(BuildContext context, WidgetRef ref, BudgetCategoryModel cat) async {
    final neu = AppTheme.of(context);
    final ctrl = TextEditingController(text: CurrencyFormatter.format(cat.allocatedAmount).replaceAll('Rp ', ''));

    FocusManager.instance.primaryFocus?.unfocus();
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final keyboardPadding = MediaQuery.viewInsetsOf(ctx).bottom;
        final safeAreaPadding = MediaQuery.paddingOf(ctx).bottom;

        return Padding(
          padding: EdgeInsets.only(bottom: keyboardPadding),
          child: Container(
            decoration: BoxDecoration(
              color: neu.base,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [BoxShadow(color: neu.darkShadow, offset: const Offset(0, 6), blurRadius: 18)],
            ),
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + safeAreaPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kategori: ${cat.name}',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: neu.ink)),
                const SizedBox(height: 16),
                NeuTextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [CurrencyInputFormatter()],
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Alokasi',
                    prefixText: 'Rp ',
                    prefixIcon: Icon(LucideIcons.wallet),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: NeuButton(
                        label: 'Hapus',
                        variant: NeuButtonVariant.danger,
                        minHeight: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: () => Navigator.pop(ctx, 'delete'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: NeuButton(
                        label: 'Simpan Perubahan',
                        variant: NeuButtonVariant.primary,
                        minHeight: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: () => Navigator.pop(ctx, 'save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted) return;

    if (action == 'delete') {
      FocusManager.instance.primaryFocus?.unfocus();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus kategori?'),
          content: const Text('Transaksi di kategori ini akan menjadi "Tanpa Kategori".'),
          actions: [
            NeuDialogActions(
              secondaryLabel: 'Batal',
              onSecondary: () => Navigator.pop(ctx, false),
              primaryLabel: 'Hapus',
              primaryVariant: NeuButtonVariant.danger,
              onPrimary: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );
      if (ok == true) {
        await ref.read(budgetRepositoryProvider).deleteCategory(cat.id!);
        ref.invalidate(categorySpendingProvider);
        ref.invalidate(budgetCategoriesProvider);
        ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
      }
    } else if (action == 'save') {
      await ref.read(budgetRepositoryProvider).updateCategoryAllocation(cat.id!, CurrencyFormatter.parse(ctrl.text));
      ref.invalidate(categorySpendingProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
    }
  }

  Future<void> _editTotal(BuildContext context, WidgetRef ref, BudgetModel budget) async {
    final ctrl = TextEditingController(
      text: CurrencyFormatter.format(budget.totalAmount).replaceAll('Rp ', ''),
    );
    FocusManager.instance.primaryFocus?.unfocus();
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final neu = AppTheme.of(ctx);
        final keyboardPadding = MediaQuery.viewInsetsOf(ctx).bottom;
        final safeAreaPadding = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboardPadding),
          child: Container(
            decoration: BoxDecoration(
              color: neu.base,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [BoxShadow(color: neu.darkShadow, offset: const Offset(0, 6), blurRadius: 18)],
            ),
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + safeAreaPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Total Anggaran',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: neu.ink)),
                const SizedBox(height: 16),
                NeuTextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [CurrencyInputFormatter()],
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Total Anggaran',
                    prefixText: 'Rp ',
                    prefixIcon: Icon(LucideIcons.wallet),
                  ),
                ),
                const SizedBox(height: 24),
                NeuButton(
                  label: 'Simpan Perubahan',
                  variant: NeuButtonVariant.primary,
                  expand: true,
                  minHeight: 46,
                  onPressed: () => Navigator.pop(ctx, 'save'),
                ),
              ],
            ),
          ),
        );
      },
    );
    final newTotal = CurrencyFormatter.parse(ctrl.text);
    ctrl.dispose();
    if (action != 'save' || !context.mounted) return;
    if (newTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total anggaran harus lebih dari Rp0.')),
      );
      return;
    }
    try {
      await ref.read(budgetRepositoryProvider).updateTotalAmount(budget.id!, newTotal);
      ref.invalidate(activeBudgetProvider);
      ref.invalidate(budgetSummaryProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neu = AppTheme.of(context);
    final budgetAsync = ref.watch(activeBudgetProvider);
    final spendingAsync = ref.watch(categorySpendingProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(activeBudgetProvider);
        ref.invalidate(categorySpendingProvider);
        await ref.read(categorySpendingProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
        children: [
          budgetAsync.maybeWhen(
            data: (b) => b == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NeuContainer(
                      radius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          NeuContainer(
                            style: NeuStyle.inset,
                            radius: 12,
                            padding: const EdgeInsets.all(9),
                            color: neu.softPrimary,
                            distance: 2,
                            blur: 4,
                            child: Icon(LucideIcons.wallet, color: neu.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Anggaran',
                                    style: TextStyle(fontSize: 12, color: neu.muted)),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.format(b.totalAmount),
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: neu.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          NeuIconButton(
                            icon: LucideIcons.pencil,
                            color: neu.primary,
                            tooltip: 'Ubah total anggaran',
                            size: 40,
                            iconSize: 18,
                            onPressed: () => _editTotal(context, ref, b),
                          ),
                        ],
                      ),
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          budgetAsync.maybeWhen(
            data: (b) => b != null &&
                    (spendingAsync.asData?.value ?? const [])
                        .every((c) => c.category.allocatedAmount == 0)
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(LucideIcons.info, size: 14, color: neu.muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Alokasikan anggaran ke kategori agar sisa dan progres terhitung.',
                            style: TextStyle(fontSize: 11, color: neu.muted),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
          Row(
            children: [
              Text('Kategori',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: neu.ink)),
              const Spacer(),
              budgetAsync.maybeWhen(
                data: (b) => b == null
                    ? const SizedBox.shrink()
                    : NeuButton(
                        label: 'Kategori',
                        icon: LucideIcons.plus,
                        variant: NeuButtonVariant.soft,
                        minHeight: 36,
                        radius: 12,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        onPressed: () {
                          final cats = spendingAsync.asData?.value ?? const [];
                          _addCategory(context, ref, b.id!, cats.length);
                        },
                      ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          spendingAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (cats) {
              if (cats.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Belum ada kategori.',
                      style: TextStyle(color: neu.muted),
                    ),
                  ),
                );
              }
              return Column(
                children: cats.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _CategoryTile(item: c, onTap: () => _editAllocation(context, ref, c.category)),
                )).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategorySpending item;
  final VoidCallback onTap;
  const _CategoryTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final cat = item.category;
    final color = cat.color != null
        ? Color(int.parse('FF${cat.color!.replaceFirst('#', '')}', radix: 16))
        : neu.primary;

    return NeuContainer(
      radius: 16,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(cat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: neu.ink)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(CurrencyFormatter.format(cat.allocatedAmount),
                        style: TextStyle(fontSize: 12, color: neu.ink)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            NeuProgressBar(value: item.progress, height: 8, color: color),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('Terpakai ${CurrencyFormatter.format(item.spent)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: neu.muted)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      item.remaining >= 0
                          ? 'Sisa ${CurrencyFormatter.format(item.remaining)}'
                          : 'Lebih ${CurrencyFormatter.format(-item.remaining)}',
                      style: TextStyle(
                          fontSize: 11,
                          color: item.remaining < 0
                              ? AppTheme.error
                              : neu.muted),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
