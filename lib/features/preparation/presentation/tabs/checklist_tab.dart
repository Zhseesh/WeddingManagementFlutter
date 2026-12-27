import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_checkbox.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/checklist/data/checklist_model.dart';
import 'package:weddingmanagementf/features/checklist/presentation/providers/checklist_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/checklist/presentation/checklist_form_sheet.dart';

class ChecklistTab extends ConsumerWidget {
  const ChecklistTab({super.key});

  Future<void> _toggle(WidgetRef ref, ChecklistModel item) async {
    await ref
        .read(checklistRepositoryProvider)
        .updateStatus(item.id!, item.isCompleted ? 'pending' : 'completed');
    ref.invalidate(checklistListProvider);
    ref.invalidate(dashboardDataProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppTheme.of(context);
    final async = ref.watch(checklistListProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'Belum ada checklist.\nTekan + untuk menambah.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: palette.muted),
              ),
            ),
          );
        }
        final done = items.where((c) => c.isCompleted).length;
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(checklistListProvider);
            await ref.read(checklistListProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
            children: [
              NeuContainer(
                padding: const EdgeInsets.all(14),
                radius: 16,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text('$done / ${items.length} selesai',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.ink)),
                        const Spacer(),
                        Text('${(done / items.length * 100).round()}%',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.primary)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    NeuProgressBar(value: done / items.length, height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...items.map((c) {
                final overdue = c.isOverdue;
                final dueText = c.dueDate != null
                    ? DateFormat('d MMM', 'id_ID').format(c.dueDate!)
                    : null;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NeuContainer(
                    radius: 16,
                    onTap: () => showChecklistFormSheet(context, initial: c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          NeuCheckbox(
                            value: c.isCompleted,
                            semanticLabel: 'Selesaikan ${c.title}',
                            onChanged: (_) => _toggle(ref, c),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    decoration: c.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: c.isCompleted
                                        ? palette.muted
                                        : palette.ink,
                                  ),
                                ),
                                if (dueText != null)
                                  Text(
                                    dueText,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: overdue
                                          ? AppTheme.error
                                          : palette.muted,
                                      fontWeight: overdue
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (c.priorityEnum == ChecklistPriority.high)
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(LucideIcons.flag,
                                  size: 16, color: AppTheme.error),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
