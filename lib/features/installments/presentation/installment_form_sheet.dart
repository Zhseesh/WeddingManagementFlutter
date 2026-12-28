import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_picker_field.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/installments/data/installment_model.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/installments/presentation/providers/installment_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/preparation/presentation/sheets/form_sheet_scaffold.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

Future<void> showInstallmentFormSheet(
  BuildContext context, {
  InstallmentDetail? initial,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InstallmentFormSheet(initial: initial),
  );
}

class _InstallmentFormSheet extends ConsumerStatefulWidget {
  final InstallmentDetail? initial;
  const _InstallmentFormSheet({this.initial});
  @override
  ConsumerState<_InstallmentFormSheet> createState() =>
      _InstallmentFormSheetState();
}

class _InstallmentFormSheetState extends ConsumerState<_InstallmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DateTime _startDate = DateTime.now();
  int? _categoryId;
  final List<_ScheduleDraft> _schedules = [];
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final detail = widget.initial;
    if (detail != null) {
      final inst = detail.summary.installment;
      _nameCtrl.text = inst.name;
      _totalCtrl.text =
          CurrencyFormatter.format(inst.totalAmount).replaceAll('Rp ', '');
      _notesCtrl.text = inst.notes ?? '';
      _startDate = inst.startDate ?? DateTime.now();
      _categoryId = inst.vendorId;
      for (final sw in detail.schedules) {
        _schedules.add(_ScheduleDraft(
          id: sw.schedule.id,
          dueDate: sw.schedule.dueDate,
          initialAmount: CurrencyFormatter.format(sw.schedule.amount)
              .replaceAll('Rp ', ''),
          paidAmount: sw.totalPaid,
        ));
      }
    }
    if (_schedules.isEmpty) {
      _schedules.add(_ScheduleDraft(dueDate: DateTime.now()));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _totalCtrl.dispose();
    _notesCtrl.dispose();
    for (var s in _schedules) {
      s.amountCtrl.dispose();
    }
    super.dispose();
  }

  int get _schedulesTotal =>
      _schedules.fold(0, (s, d) => s + CurrencyFormatter.parse(d.amountCtrl.text));

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (picked == null) return;
    setState(() => _startDate = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final total = CurrencyFormatter.parse(_totalCtrl.text);
    if (total <= 0) return;
    if (_schedulesTotal != total) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Total termin (${CurrencyFormatter.format(_schedulesTotal)}) harus sama dengan total tagihan (${CurrencyFormatter.format(total)}).')),
      );
      return;
    }
    final detail = widget.initial;
    if (detail != null && total < detail.summary.totalPaid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Total tagihan tidak boleh lebih kecil dari yang sudah dibayar (${CurrencyFormatter.format(detail.summary.totalPaid)}).')),
      );
      return;
    }
    if (detail != null) {
      for (final d in _schedules) {
        final newAmount = CurrencyFormatter.parse(d.amountCtrl.text);
        if (d.paidAmount > 0 && newAmount < d.paidAmount) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Nominal termin tidak boleh lebih kecil dari yang sudah dibayar (${CurrencyFormatter.format(d.paidAmount)}).')),
          );
          return;
        }
      }
    }

    setState(() => _saving = true);
    try {
      final profile = await ref.read(activeWeddingProfileProvider.future);
      if (profile?.id == null) return;

      final old = detail?.summary.installment;
      final installment = InstallmentModel(
        id: old?.id,
        profileId: old?.profileId ?? profile!.id!,
        vendorId: _categoryId,
        name: _nameCtrl.text.trim(),
        totalAmount: total,
        startDate: _startDate,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        status: old?.status ?? 'active',
        createdAt: old?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final schedules = _schedules.asMap().entries.map((e) => ScheduleModel(
        id: e.value.id,
        installmentId: old?.id ?? 0,
        sequenceNumber: e.key + 1,
        dueDate: e.value.dueDate,
        amount: CurrencyFormatter.parse(e.value.amountCtrl.text),
        status: 'pending',
      )).toList();

      final repo = ref.read(installmentRepositoryProvider);
      if (_isEdit) {
        await repo.updateInstallment(
          installment: installment,
          schedules: schedules,
        );
        ref.invalidate(installmentDetailProvider(old!.id!));
        ref.invalidate(scheduleByIdProvider);
        ref.invalidate(schedulePaidProvider);
      } else {
        await repo.createInstallment(
          installment: installment,
          schedules: schedules,
        );
      }

      ref.invalidate(installmentListProvider);
      ref.invalidate(dashboardDataProvider);
      ref.invalidate(reportDataProvider);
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
    return FormSheetScaffold(
      title: _isEdit ? 'Edit Cicilan' : 'Tambah Cicilan',
      onSave: _submit,
      saving: _saving,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NeuTextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Nama Tagihan',
                prefixIcon: Icon(LucideIcons.receipt),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            NeuTextFormField(
              controller: _totalCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [CurrencyInputFormatter()],
              decoration: const InputDecoration(
                hintText: 'Total Tagihan',
                prefixText: 'Rp ',
                prefixIcon: Icon(LucideIcons.wallet),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                if (CurrencyFormatter.parse(v) <= 0) return 'Harus > Rp0';
                return null;
              },
            ),
            const SizedBox(height: 8),
            NeuPickerField(
              label: 'Tanggal Mulai',
              value: DateFormat('d MMMM yyyy', 'id_ID').format(_startDate),
              leadingIcon: LucideIcons.calendar,
              onTap: _pickStartDate,
            ),
            const SizedBox(height: 12),
            const Text('Termin', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ..._schedules.asMap().entries.map((e) => _ScheduleCard(
              index: e.key,
              draft: e.value,
              onRemove: _schedules.length > 1 && e.value.paidAmount == 0 ? () {
                setState(() {
                  _schedules.removeAt(e.key).amountCtrl.dispose();
                });
              } : null,
              onDateChanged: (date) => setState(() => e.value.dueDate = date),
              onAmountChanged: () => setState(() {}),
            )),
            NeuButton(
              label: 'Tambah Termin',
              icon: LucideIcons.plus,
              variant: NeuButtonVariant.soft,
              expand: true,
              onPressed: () => setState(() => _schedules.add(_ScheduleDraft(dueDate: DateTime.now().add(const Duration(days: 30))))),
            ),
            const SizedBox(height: 8),
            NeuContainer(
              style: NeuStyle.inset,
              radius: 12,
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Termin',
                      style: TextStyle(fontWeight: FontWeight.w600, color: palette.ink)),
                  Text(
                    CurrencyFormatter.format(_schedulesTotal),
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: palette.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleDraft {
  final int? id;
  DateTime dueDate;
  final TextEditingController amountCtrl;
  final int paidAmount;
  _ScheduleDraft({
    this.id,
    required this.dueDate,
    String initialAmount = '',
    this.paidAmount = 0,
  }) : amountCtrl = TextEditingController(text: initialAmount);
}

class _ScheduleCard extends StatelessWidget {
  final int index;
  final _ScheduleDraft draft;
  final VoidCallback? onRemove;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAmountChanged;

  const _ScheduleCard({
    required this.index,
    required this.draft,
    this.onRemove,
    required this.onDateChanged,
    required this.onAmountChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NeuContainer(
      margin: const EdgeInsets.only(bottom: 8),
      radius: 16,
      padding: const EdgeInsets.all(12),
      child: Column(
          children: [
            Row(
              children: [
                Text('Termin ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                if (onRemove != null)
                  NeuIconButton(
                    icon: LucideIcons.x,
                    tooltip: 'Hapus termin',
                    color: AppTheme.error,
                    size: 44,
                    iconSize: 18,
                    onPressed: onRemove,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const NeuDivider(height: 2),
            const SizedBox(height: 8),
            NeuPickerField(
              label: 'Jatuh tempo',
              value: DateFormat('d MMM yyyy', 'id_ID').format(draft.dueDate),
              leadingIcon: LucideIcons.calendar,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: draft.dueDate,
                  firstDate: DateTime(DateTime.now().year - 5),
                  lastDate: DateTime(DateTime.now().year + 10),
                );
                if (picked != null) {
                  onDateChanged(DateTime(picked.year, picked.month, picked.day));
                }
              },
            ),
            const SizedBox(height: 8),
            NeuTextFormField(
              controller: draft.amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [CurrencyInputFormatter()],
              onChanged: (_) => onAmountChanged(),
              decoration: const InputDecoration(
                hintText: 'Nominal',
                prefixText: 'Rp ',
                prefixIcon: Icon(LucideIcons.banknote),
                isDense: true,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                if (CurrencyFormatter.parse(v) <= 0) return 'Harus > Rp0';
                return null;
              },
            ),
          ],
        ),
    );
  }
}
