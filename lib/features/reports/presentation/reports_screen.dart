import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/reports/data/report_models.dart';
import 'package:weddingmanagementf/features/reports/domain/csv_exporter.dart';
import 'package:weddingmanagementf/features/reports/domain/pdf_exporter.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/transactions/data/transaction_model.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final current = ref.read(reportFilterProvider).period;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime(DateTime.now().year + 5),
      initialDateRange: DateTimeRange(start: current.start, end: current.end),
    );
    if (picked == null) return;
    final period = ReportPeriod(
      start: DateTime(picked.start.year, picked.start.month, picked.start.day),
      end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
    );
    ref.read(reportFilterProvider.notifier).state =
        ref.read(reportFilterProvider).withPeriod(period);
  }

  Future<void> _exportPdf(BuildContext context, WidgetRef ref, ReportData data) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Menyiapkan PDF...')));
    try {
      final profile = await ref.read(activeWeddingProfileProvider.future);
      if (profile == null) return;
      final bytes = await PdfExporter.generate(data, partnerOne: profile.partnerOne, partnerTwo: profile.partnerTwo);
      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/laporan_$stamp.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        subject: 'Laporan Keuangan Pernikahan',
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal export PDF: $e')));
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref, ReportData data) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Menyiapkan CSV...')));
    try {
      final csv = CsvExporter.generate(data);
      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/laporan_$stamp.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        subject: 'Laporan Keuangan Pernikahan (CSV)',
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal export CSV: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neu = AppTheme.of(context);
    final async = ref.watch(reportDataProvider);
    final filter = ref.watch(reportFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Laporan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('Ringkasan dan analisis keuangan',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: neu.muted)),
          ],
        ),
      ),
      body: Column(
        children: [
          _FilterSection(filter: filter, onPickCustom: () => _pickCustomRange(context, ref)),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (data) {
                if (data == null) return const Center(child: Text('Profil belum dibuat.'));
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(reportDataProvider);
                    await ref.read(reportDataProvider.future);
                  },
                  child: _ReportContent(
                    data: data,
                    onExportPdf: () => _exportPdf(context, ref, data),
                    onExportCsv: () => _exportCsv(context, ref, data),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends ConsumerWidget {
  final ReportFilter filter;
  final VoidCallback onPickCustom;
  const _FilterSection({required this.filter, required this.onPickCustom});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final df = DateFormat('d MMM yy', 'id_ID');
    final catsAsync = ref.watch(budgetCategoriesProvider);
    final isCustom = !_sameAs(filter.period, ReportPeriod.thisMonth()) &&
        !_sameAs(filter.period, ReportPeriod.last3Months()) &&
        !_sameAs(filter.period, ReportPeriod.thisYear());
    final neu = AppTheme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _periodChip(context, 'Bulan Ini', _sameAs(filter.period, ReportPeriod.thisMonth()),
                    () => ref.read(reportFilterProvider.notifier).state = filter.withPeriod(ReportPeriod.thisMonth())),
                const SizedBox(width: 8),
                _periodChip(context, '3 Bulan', _sameAs(filter.period, ReportPeriod.last3Months()),
                    () => ref.read(reportFilterProvider.notifier).state = filter.withPeriod(ReportPeriod.last3Months())),
                const SizedBox(width: 8),
                _periodChip(context, 'Tahun Ini', _sameAs(filter.period, ReportPeriod.thisYear()),
                    () => ref.read(reportFilterProvider.notifier).state = filter.withPeriod(ReportPeriod.thisYear())),
                const SizedBox(width: 8),
                _periodChip(context, isCustom ? '${df.format(filter.period.start)} - ${df.format(filter.period.end)}' : 'Kustom', isCustom, onPickCustom),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kategori',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: neu.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: filter.categoryId,
                      isDense: true,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(12),
                      dropdownColor: neu.base,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Semua')),
                        ...catsAsync.maybeWhen(
                          data: (cats) => cats.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name))).toList(),
                          orElse: () => const <DropdownMenuItem<int?>>[],
                        ),
                      ],
                      onChanged: (v) => ref.read(reportFilterProvider.notifier).state = filter.withCategory(v),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tipe',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: neu.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String?>(
                      initialValue: filter.type,
                      isDense: true,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(12),
                      dropdownColor: neu.base,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Semua')),
                        DropdownMenuItem(value: 'income', child: Text('Masuk')),
                        DropdownMenuItem(value: 'expense', child: Text('Keluar')),
                      ],
                      onChanged: (v) => ref.read(reportFilterProvider.notifier).state = filter.withType(v),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _periodChip(BuildContext context, String label, bool selected, VoidCallback onTap) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      style: selected ? NeuStyle.inset : NeuStyle.extruded,
      radius: 12,
      color: selected ? neu.softPrimary : neu.base,
      distance: selected ? 3 : 4,
      blur: selected ? 6 : 8,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? neu.primary : neu.ink,
        ),
      ),
    );
  }

  static bool _sameAs(ReportPeriod a, ReportPeriod b) =>
      a.start.year == b.start.year &&
      a.start.month == b.start.month &&
      a.start.day == b.start.day &&
      a.end.year == b.end.year &&
      a.end.month == b.end.month &&
      a.end.day == b.end.day;
}

class _ReportContent extends StatelessWidget {
  final ReportData data;
  final VoidCallback onExportPdf;
  final VoidCallback onExportCsv;

  const _ReportContent({required this.data, required this.onExportPdf, required this.onExportCsv});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _StatsGrid(data: data),
        const SizedBox(height: 20),
        _DonutCard(data: data),
        const SizedBox(height: 20),
        _ExportCard(onExportPdf: onExportPdf, onExportCsv: onExportCsv),
        if (data.transactions.isEmpty) ...[
          const SizedBox(height: 20),
          const _EmptyReportCard(),
        ],
        const SizedBox(height: 20),
        _TransactionDetails(data: data),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final ReportData data;
  const _StatsGrid({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final items = [
      _StatItem(label: 'Pemasukan', value: CurrencyFormatter.format(data.totalIncome), icon: LucideIcons.arrowDown,
          color: AppTheme.success, bg: neu.softSuccess),
      _StatItem(label: 'Pengeluaran', value: CurrencyFormatter.format(data.totalExpense), icon: LucideIcons.arrowUp,
          color: AppTheme.error, bg: neu.softError),
      _StatItem(
          label: 'Transaksi',
          value: NumberFormat.decimalPattern('id_ID')
              .format(data.transactions.length),
          icon: LucideIcons.receipt,
          color: neu.primary,
          bg: neu.softPrimary),
      _StatItem(
          label: 'Vendor Aktif',
          value: NumberFormat.decimalPattern('id_ID').format(data.vendors.length),
          icon: LucideIcons.store,
          color: AppTheme.tertiary,
          bg: neu.isDark ? const Color(0xFF1B2A44) : const Color(0xFFDCE7FA)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items.map((it) => SizedBox(width: width, child: _StatCard(item: it))).toList(),
        );
      },
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  const _StatItem({required this.label, required this.value, required this.icon, required this.color, required this.bg});
}

class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          NeuContainer(
            style: NeuStyle.inset,
            radius: 12,
            padding: const EdgeInsets.all(9),
            color: item.bg,
            distance: 2,
            blur: 4,
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: neu.muted, fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(item.value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: neu.ink)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutCard extends StatelessWidget {
  final ReportData data;
  const _DonutCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    if (data.categories.isEmpty || data.totalExpense == 0) {
      return const SizedBox.shrink();
    }

    final chartPalette = [
      neu.primary,
      AppTheme.success,
      AppTheme.warning,
      AppTheme.tertiary,
      AppTheme.error,
      AppTheme.secondary,
    ];

    List<CategoryBreakdown> displayCats;
    if (data.categories.length > 4) {
      final top = data.categories.take(4).toList();
      final rest = data.categories.skip(4).toList();
      final restTotal = rest.fold<int>(0, (a, b) => a + b.total);
      final restCount = rest.fold<int>(0, (a, b) => a + b.transactionCount);
      displayCats = [
        ...top,
        CategoryBreakdown(categoryId: null, name: 'Lainnya', total: restTotal, transactionCount: restCount),
      ];
    } else {
      displayCats = data.categories;
    }

    final sections = displayCats.asMap().entries.map((entry) {
      final i = entry.key;
      final c = entry.value;
      final pct = (c.total / data.totalExpense) * 100;
      final sectionColor = chartPalette[i % chartPalette.length];
      // Label persen di dalam slice memakai warna dengan kontras tertinggi,
      // bukan putih paksa, karena warna semantik seperti hijau terang gagal AA.
      final titleColor = NeuPalette.contrast(sectionColor, Colors.white) >= 4.5
          ? Colors.white
          : const Color(0xFF17183D);
      return PieChartSectionData(
        value: c.total.toDouble(),
        color: sectionColor,
        title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
        radius: 24,
        titleStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: titleColor),
      );
    }).toList();

    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pengeluaran per Kategori', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: neu.ink)),
          const SizedBox(height: 16),
          Row(
            children: [
              NeuContainer(
                style: NeuStyle.inset,
                radius: 65,
                width: 130,
                height: 130,
                padding: const EdgeInsets.all(8),
                distance: 3,
                blur: 6,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sections: sections,
                        centerSpaceRadius: 38,
                        sectionsSpace: 2,
                        startDegreeOffset: -90,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            CurrencyFormatter.shortFormat(data.totalExpense),
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: neu.ink),
                          ),
                        ),
                        Text('Total keluar', style: TextStyle(fontSize: 9, color: neu.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: displayCats.asMap().entries.map((entry) {
                    final i = entry.key;
                    final c = entry.value;
                    final pct = data.totalExpense == 0 ? 0.0 : (c.total / data.totalExpense) * 100;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: chartPalette[i % chartPalette.length], shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              c.name,
                              style: TextStyle(fontSize: 12, color: neu.ink, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pct.toStringAsFixed(1).replaceAll('.', ',')}%',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: neu.ink),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExportCard extends StatelessWidget {
  final VoidCallback onExportPdf;
  final VoidCallback onExportCsv;
  const _ExportCard({required this.onExportPdf, required this.onExportCsv});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ekspor Laporan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: neu.ink)),
          const SizedBox(height: 12),
          _row(icon: LucideIcons.fileText, title: 'Laporan PDF', subtitle: 'Ringkasan untuk dicetak', buttonLabel: 'Ekspor PDF', onTap: onExportPdf, neu: neu),
          const NeuDivider(height: 20),
          _row(icon: LucideIcons.table, title: 'Data Transaksi CSV', subtitle: 'Untuk spreadsheet', buttonLabel: 'Ekspor CSV', onTap: onExportCsv, neu: neu),
        ],
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onTap,
    required NeuPalette neu,
  }) {
    return Row(
      children: [
        NeuContainer(
          style: NeuStyle.inset,
          radius: 12,
          padding: const EdgeInsets.all(9),
          color: neu.softPrimary,
          distance: 2,
          blur: 4,
          child: Icon(icon, color: neu.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: neu.ink)),
              Text(subtitle, style: TextStyle(fontSize: 11, color: neu.muted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        NeuButton(
          label: buttonLabel,
          variant: NeuButtonVariant.soft,
          minHeight: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          onPressed: onTap,
        ),
      ],
    );
  }
}

class _EmptyReportCard extends StatelessWidget {
  const _EmptyReportCard();

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          NeuContainer(
            style: NeuStyle.inset,
            radius: 26,
            width: 52,
            height: 52,
            child: Icon(LucideIcons.receipt, size: 24, color: neu.muted),
          ),
          const SizedBox(height: 10),
          Text(
            'Belum ada transaksi pada periode ini',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: neu.ink),
          ),
          const SizedBox(height: 2),
          Text(
            'Transaksi baru akan muncul di ringkasan dan grafik.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: neu.muted),
          ),
        ],
      ),
    );
  }
}

class _TransactionDetails extends StatelessWidget {
  final ReportData data;
  const _TransactionDetails({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    if (data.transactions.isEmpty) return const SizedBox.shrink();

    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Rincian Transaksi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: neu.ink)),
              const Spacer(),
              Text(
                '${NumberFormat.decimalPattern('id_ID').format(data.transactions.length)} item',
                style: TextStyle(fontSize: 11, color: neu.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...data.transactions.asMap().entries.map((e) => Column(
            children: [
              if (e.key > 0) const NeuDivider(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _TransactionRow(tx: e.value),
              ),
            ],
          )),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionModel tx;
  const _TransactionRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final isIncome = tx.isIncome;
    final color = isIncome ? AppTheme.success : AppTheme.error;
    final sign = isIncome ? '+' : '-';
    final title = tx.description?.isNotEmpty == true ? tx.description! : (tx.source?.isNotEmpty == true ? tx.source! : (isIncome ? 'Pemasukan' : 'Pengeluaran'));
    final df = DateFormat('d MMM yyyy', 'id_ID');

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: neu.ink)),
              const SizedBox(height: 2),
              Text('${df.format(tx.transactionDate)}${tx.isVoid ? ' · VOID' : ''}', style: TextStyle(fontSize: 11, color: neu.muted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$sign${CurrencyFormatter.format(tx.amount)}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ),
      ],
    );
  }
}
