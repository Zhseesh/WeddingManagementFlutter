import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_dropdown.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_picker_field.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_segmented_control.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/preparation/presentation/sheets/form_sheet_scaffold.dart';
import 'package:weddingmanagementf/features/transactions/data/transaction_model.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

Future<void> showTransactionFormSheet(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TransactionFormSheet(),
  );
}

class _TransactionFormSheet extends ConsumerStatefulWidget {
  const _TransactionFormSheet();
  @override
  ConsumerState<_TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _type = 'expense';
  DateTime _date = DateTime.now();
  int? _categoryId;
  String _paymentMethod = 'Cash';
  bool _saving = false;

  static const _methods = ['Cash', 'Transfer', 'E-Wallet', 'Kartu', 'Lainnya'];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _sourceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked == null) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = CurrencyFormatter.parse(_amountCtrl.text);
    if (amount <= 0) return;

    setState(() => _saving = true);
    try {
      final profile = await ref.read(activeWeddingProfileProvider.future);
      if (profile?.id == null) return;

      final tx = TransactionModel(
        profileId: profile!.id!,
        categoryId: _categoryId,
        type: _type,
        amount: amount,
        transactionDate: _date,
        source: _sourceCtrl.text.trim().isEmpty ? null : _sourceCtrl.text.trim(),
        paymentMethod: _paymentMethod,
        description:
            _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        status: 'posted',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await ref.read(transactionRepositoryProvider).insert(tx);

      ref.invalidate(transactionListProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
      ref.invalidate(budgetSummaryProvider);
      ref.invalidate(categorySpendingProvider);

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final categoriesAsync = ref.watch(budgetCategoriesProvider);

    return FormSheetScaffold(
      title: 'Tambah Transaksi',
      onSave: _submit,
      saving: _saving,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NeuSegmentedControl<String>(
              segments: const [
                NeuSegment(
                  value: 'expense',
                  icon: LucideIcons.arrowUp,
                  label: 'Pengeluaran',
                ),
                NeuSegment(
                  value: 'income',
                  icon: LucideIcons.arrowDown,
                  label: 'Pemasukan',
                ),
              ],
              selected: _type,
              onChanged: (v) => setState(() => _type = v),
            ),
            const SizedBox(height: 16),
            NeuTextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [CurrencyInputFormatter()],
              decoration: const InputDecoration(
                hintText: 'Nominal',
                prefixText: 'Rp ',
                prefixIcon: Icon(LucideIcons.banknote),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                if (CurrencyFormatter.parse(v) <= 0) return 'Harus > Rp0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            NeuPickerField(
              label: 'Tanggal',
              value: DateFormat('d MMMM yyyy', 'id_ID').format(_date),
              leadingIcon: LucideIcons.calendar,
              onTap: _pickDate,
            ),
            const SizedBox(height: 12),
            categoriesAsync.when(
              loading: () => const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (cats) => NeuDropdownField<int?>(
                value: _categoryId,
                borderRadius: BorderRadius.circular(16),
                dropdownColor: palette.base,
                decoration: const InputDecoration(
                  hintText: 'Kategori (opsional)',
                  prefixIcon: Icon(LucideIcons.tag),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tanpa kategori'),
                  ),
                  ...cats.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ),
            const SizedBox(height: 12),
            NeuTextFormField(
              controller: _sourceCtrl,
              decoration: const InputDecoration(
                hintText: 'Sumber / Penerima (opsional)',
                prefixIcon: Icon(LucideIcons.user),
              ),
            ),
            const SizedBox(height: 12),
            NeuDropdownField<String>(
              value: _paymentMethod,
              borderRadius: BorderRadius.circular(16),
              dropdownColor: palette.base,
              decoration: const InputDecoration(
                hintText: 'Metode',
                prefixIcon: Icon(LucideIcons.creditCard),
              ),
              items: _methods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _paymentMethod = v ?? 'Cash'),
            ),
            const SizedBox(height: 12),
            NeuTextFormField(
              controller: _descCtrl,
              minLines: 3,
              maxLines: null,
              decoration: const InputDecoration(
                hintText: 'Deskripsi (opsional)',
                prefixIcon: Icon(LucideIcons.notebookPen),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
