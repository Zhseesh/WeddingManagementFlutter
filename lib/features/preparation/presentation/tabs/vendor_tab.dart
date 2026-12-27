import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/vendors/data/vendor_model.dart';
import 'package:weddingmanagementf/features/vendors/presentation/providers/vendor_providers.dart';

class VendorTab extends ConsumerStatefulWidget {
  const VendorTab({super.key});
  @override
  ConsumerState<VendorTab> createState() => _VendorTabState();
}

class _VendorTabState extends ConsumerState<VendorTab> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final async = ref.watch(vendorListProvider);
    final query = ref.watch(vendorSearchQueryProvider).toLowerCase();
    final filter = ref.watch(vendorStatusFilterProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: NeuTextField(
            controller: _searchCtrl,
            onChanged: (v) =>
                ref.read(vendorSearchQueryProvider.notifier).state = v,
            decoration: const InputDecoration(
              hintText: 'Cari vendor...',
              prefixIcon: Icon(LucideIcons.search),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              _chip(context, 'Semua', filter == null, () {
                ref.read(vendorStatusFilterProvider.notifier).state = null;
              }),
              const SizedBox(width: 6),
              ...VendorStatus.values.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _chip(context, s.label, filter == s, () {
                    ref.read(vendorStatusFilterProvider.notifier).state = s;
                  }),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (items) {
              var filtered = items;
              if (filter != null) {
                filtered = filtered
                    .where((v) => v.vendor.status == filter.dbValue)
                    .toList();
              }
              if (query.isNotEmpty) {
                filtered = filtered
                    .where((v) =>
                        v.vendor.name.toLowerCase().contains(query) ||
                        (v.vendor.contactName ?? '')
                            .toLowerCase()
                            .contains(query))
                    .toList();
              }
              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeuContainer(
                          style: NeuStyle.inset,
                          radius: 28,
                          width: 56,
                          height: 56,
                          child: Icon(LucideIcons.store,
                              size: 26, color: palette.muted),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          items.isEmpty
                              ? 'Belum ada vendor'
                              : 'Tidak ada vendor yang cocok',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items.isEmpty
                              ? 'Tekan + Vendor untuk menambah.'
                              : 'Coba ubah filter atau kata kunci.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 11, color: palette.muted),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(vendorListProvider);
                  await ref.read(vendorListProvider.future);
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final item = filtered[i];
                    return NeuContainer(
                      radius: 16,
                      onTap: () =>
                          context.push('/preparation/vendor/${item.vendor.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.vendor.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: palette.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _pill(context, item.vendor.statusEnum.label),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _amount('Harga', item.vendor.agreedPrice,
                                    palette.ink, palette),
                                _amount('Dibayar', item.totalPaid,
                                    AppTheme.tertiary, palette),
                                _amount(
                                    'Sisa',
                                    item.remaining,
                                    item.remaining > 0
                                        ? AppTheme.error
                                        : palette.muted,
                                    palette),
                              ],
                            ),
                            const SizedBox(height: 10),
                            NeuProgressBar(value: item.progress, height: 8),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(
      BuildContext context, String label, bool selected, VoidCallback onTap) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: selected ? NeuStyle.inset : NeuStyle.extruded,
      radius: 12,
      color: selected ? palette.softPrimary : palette.base,
      distance: selected ? 2 : 3,
      blur: selected ? 4 : 6,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? palette.primary : palette.ink,
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, String label) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.inset,
      radius: 10,
      color: palette.softPrimary,
      distance: 2,
      blur: 4,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: palette.primary,
        ),
      ),
    );
  }

  Widget _amount(String label, int value, Color color, NeuPalette palette) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(fontSize: 10, color: palette.muted)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(value),
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
