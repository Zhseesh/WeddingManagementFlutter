import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_text_field.dart';
import 'package:weddingmanagementf/features/guests/data/guest_model.dart';
import 'package:weddingmanagementf/features/guests/presentation/providers/guest_providers.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

// ============================================================
// TAMBAH TAMU — AlertDialog
// ============================================================
Future<void> showGuestAddDialog(BuildContext context, WidgetRef ref) async {
  final nameCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  FocusManager.instance.primaryFocus?.unfocus();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Tambah Tamu'),
      scrollable: true,
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NeuTextFormField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Nama Tamu',
                prefixIcon: Icon(LucideIcons.user),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            NeuTextFormField(
              controller: addressCtrl,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: null,
              decoration: const InputDecoration(
                hintText: 'Alamat (opsional)',
                prefixIcon: Icon(LucideIcons.mapPin),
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
            if (formKey.currentState?.validate() ?? false) {
              Navigator.pop(ctx, true);
            }
          },
        ),
      ],
    ),
  );

  if (ok != true) {
    nameCtrl.dispose();
    addressCtrl.dispose();
    return;
  }

  try {
    final profile = await ref.read(activeWeddingProfileProvider.future);
    if (profile?.id == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil tidak ditemukan.')),
        );
      }
      return;
    }
    final now = DateTime.now();
    final address = addressCtrl.text.trim();
    await ref.read(guestRepositoryProvider).insert(GuestModel(
          profileId: profile!.id!,
          name: nameCtrl.text.trim(),
          address: address.isEmpty ? null : address,
          createdAt: now,
          updatedAt: now,
        ));
    ref.invalidate(guestListProvider);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  } finally {
    nameCtrl.dispose();
    addressCtrl.dispose();
  }
}

// ============================================================
// EDIT / HAPUS TAMU — BottomSheet
// ============================================================
Future<void> showGuestEditSheet(
  BuildContext context,
  WidgetRef ref,
  GuestModel initial,
) async {
  final palette = AppTheme.of(context);
  final nameCtrl = TextEditingController(text: initial.name);
  final addressCtrl = TextEditingController(text: initial.address ?? '');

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
            color: palette.base,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [
              BoxShadow(color: palette.lightShadow, offset: const Offset(0, -4), blurRadius: 12),
              BoxShadow(color: palette.darkShadow, offset: const Offset(0, 6), blurRadius: 18),
            ],
          ),
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + safeAreaPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit Tamu',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.ink),
              ),
              const SizedBox(height: 16),
              NeuTextField(
                controller: nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Nama Tamu',
                  prefixIcon: Icon(LucideIcons.user),
                ),
              ),
              const SizedBox(height: 12),
              NeuTextField(
                controller: addressCtrl,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: null,
                decoration: const InputDecoration(
                  hintText: 'Alamat (opsional)',
                  prefixIcon: Icon(LucideIcons.mapPin),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: NeuButton(
                      label: 'Hapus',
                      variant: NeuButtonVariant.danger,
                      expand: true,
                      onPressed: () => Navigator.pop(ctx, 'delete'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: NeuButton(
                      label: 'Simpan Perubahan',
                      variant: NeuButtonVariant.primary,
                      expand: true,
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

  final newName = nameCtrl.text.trim();
  final newAddress = addressCtrl.text.trim();
  nameCtrl.dispose();
  addressCtrl.dispose();

  if (!context.mounted) return;

  if (action == 'delete') {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tamu?'),
        content: Text('"${initial.name}" akan dihapus dari daftar tamu.'),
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
      await ref.read(guestRepositoryProvider).delete(initial.id!);
      ref.invalidate(guestListProvider);
    }
  } else if (action == 'save') {
    final oldAddress = initial.address?.trim() ?? '';
    if (newName.isEmpty || (newName == initial.name && newAddress == oldAddress)) {
      return;
    }
    await ref.read(guestRepositoryProvider).update(
          GuestModel(
            id: initial.id,
            profileId: initial.profileId,
            name: newName,
            address: newAddress.isEmpty ? null : newAddress,
            isInvited: initial.isInvited,
            createdAt: initial.createdAt,
            updatedAt: DateTime.now(),
          ),
        );
    ref.invalidate(guestListProvider);
  }
}
