import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_dropdown.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_picker_field.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/installments/presentation/providers/installment_providers.dart';
import 'package:weddingmanagementf/features/preparation/presentation/sheets/form_sheet_scaffold.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

Future<void> showInstallmentPaymentFormSheet(
  BuildContext context, {
  required int installmentId,
  required int scheduleId,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InstallmentPaymentFormSheet(
      installmentId: installmentId,
      scheduleId: scheduleId,
    ),
  );
}

class _InstallmentPaymentFormSheet extends ConsumerStatefulWidget {
  final int installmentId;
  final int scheduleId;
  const _InstallmentPaymentFormSheet({
    required this.installmentId,
    required this.scheduleId,
  });
  @override
  ConsumerState<_InstallmentPaymentFormSheet> createState() =>
      _InstallmentPaymentFormSheetState();
}

class _InstallmentPaymentFormSheetState
    extends ConsumerState<_InstallmentPaymentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  String _method = 'Transfer';
  int? _categoryId;
  bool _saving = false;
  bool _initialized = false;

  static const _methods = ['Cash', 'Transfer', 'E-Wallet', 'Kartu', 'Lainnya'];

  @override
  void dispose() {
    _amountCtrl.dispose();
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

  void _autoFill() {
    if (_initialized) return;
    final schedule = ref.read(scheduleByIdProvider(widget.scheduleId)).asData?.value;
    final paid = ref.read(schedulePaidProvider(widget.scheduleId)).asData?.value;
    if (schedule != null) {
      final remaining = schedule.amount - (paid ?? 0);
      if (remaining > 0) {
        _amountCtrl.text = CurrencyFormatter.format(remaining).replaceAll('Rp ', '');
      }
      _initialized = true;
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = CurrencyFormatter.parse(_amountCtrl.text);
    if (amount <= 0) return;

    final schedule = ref.read(scheduleByIdProvider(widget.scheduleId)).asData?.value;
    final paid = ref.read(schedulePaidProvider(widget.scheduleId)).asData?.value ?? 0;
    if (schedule == null) return;

    if (amount > (schedule.amount - paid)) {
      FocusManager.instance.primaryFocus?.unfocus();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Melebihi Sisa'),
          content: const Text('Nominal melebihi sisa termin. Lanjutkan?'),
          actions: [
            NeuDialogActions(
              secondaryLabel: 'Batal',
              onSecondary: () => Navigator.pop(ctx, false),
              primaryLabel: 'Lanjut',
              onPrimary: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _saving = true);
    try {
      final profile = await ref.read(activeWeddingProfileProvider.future);
      if (profile?.id == null) return;

      await ref.read(installmentRepositoryProvider).recordSchedulePayment(
        schedule: schedule,
        profileId: profile!.id!,
        categoryId: _categoryId,
        amount: amount,
        date: _date,
        paymentMethod: _method,
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      );

      ref.invalidate(installmentDetailProvider(widget.installmentId));
      ref.invalidate(installmentListProvider);
      ref.invalidate(scheduleByIdProvider(widget.scheduleId));
      ref.invalidate(schedulePaidProvider(widget.scheduleId));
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
    final scheduleAsync = ref.watch(scheduleByIdProvider(widget.scheduleId));
    final paidAsync = ref.watch(schedulePaidProvider(widget.scheduleId));
    final catsAsync = ref.watch(budgetCategoriesProvider);
    final palette = AppTheme.of(context);

    if (scheduleAsync.hasValue && paidAsync.hasValue) {
      _autoFill();
    }

    return FormSheetScaffold(
      title: 'Bayar Termin',
      onSave: _submit,
      saving: _saving,
      child: scheduleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Error: $e'),
        data: (schedule) {
          if (schedule == null) return const Text('Termin tidak ditemukan.');
          final paid = paidAsync.asData?.value ?? 0;
          final remaining = (schedule.amount - paid).clamp(0, schedule.amount);

          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeuContainer(
                  style: NeuStyle.inset,
                  radius: 12,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Sisa Tagihan', style: TextStyle(fontSize: 12, color: palette.muted)),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(CurrencyFormatter.format(remaining), style: TextStyle(fontWeight: FontWeight.bold, color: palette.ink)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Jatuh tempo', style: TextStyle(fontSize: 12, color: palette.muted)),
                          Text(DateFormat('d MMM yyyy', 'id_ID').format(schedule.dueDate), style: TextStyle(fontSize: 12, color: palette.ink)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                NeuTextFormField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [CurrencyInputFormatter()],
                  decoration: const InputDecoration(
                    hintText: 'Nominal Pembayaran',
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
                NeuDropdownField<String>(
                  value: _method,
                  borderRadius: BorderRadius.circular(16),
                  dropdownColor: palette.base,
                  decoration: const InputDecoration(
                    hintText: 'Metode',
                    prefixIcon: Icon(LucideIcons.creditCard),
                  ),
                  items: _methods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setState(() => _method = v ?? 'Transfer'),
                ),
                const SizedBox(height: 12),
                catsAsync.when(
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
                      const DropdownMenuItem<int?>(value: null, child: Text('Tanpa kategori')),
                      ...cats.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name))),
                    ],
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                ),
                const SizedBox(height: 12),
                NeuTextFormField(
                  controller: _descCtrl,
                  minLines: 3,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Catatan (opsional)',
                    prefixIcon: Icon(LucideIcons.notebookPen),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
