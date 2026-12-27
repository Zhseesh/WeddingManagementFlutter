import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/app/theme/theme_provider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/backup/presentation/providers/backup_providers.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/checklist/presentation/providers/checklist_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/dowry/presentation/providers/dowry_providers.dart';
import 'package:weddingmanagementf/features/engagement/presentation/providers/engagement_providers.dart';
import 'package:weddingmanagementf/features/guests/presentation/providers/guest_providers.dart';
import 'package:weddingmanagementf/features/installments/presentation/providers/installment_providers.dart';
import 'package:weddingmanagementf/core/providers/navigation_providers.dart';
import 'package:weddingmanagementf/core/services/self_update_service.dart';
import 'package:weddingmanagementf/features/reminders/presentation/providers/reminder_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:weddingmanagementf/features/vendors/presentation/providers/vendor_providers.dart';
import 'package:weddingmanagementf/features/wedding_profile/data/wedding_profile_model.dart';
import 'package:weddingmanagementf/features/wedding_profile/presentation/providers/wedding_profile_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String _appVersion = '1.0.0';
  bool _checkingUpdate = false;
  final SelfUpdateService _updateService = SelfUpdateService();

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _appVersion = '${info.version}+${info.buildNumber}';
      });
    }
  }

  void _invalidateAll(WidgetRef ref) {
    ref.invalidate(activeWeddingProfileProvider);
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(transactionListProvider);
    ref.invalidate(budgetSummaryProvider);
    ref.invalidate(activeBudgetProvider);
    ref.invalidate(budgetCategoriesProvider);
    ref.invalidate(categorySpendingProvider);
    ref.invalidate(vendorListProvider);
    ref.invalidate(installmentListProvider);
    ref.invalidate(checklistListProvider);
    ref.invalidate(engagementListProvider);
    ref.invalidate(dowryListProvider);
    ref.invalidate(reminderListProvider);
    ref.invalidate(reportDataProvider);
    ref.invalidate(guestListProvider);
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Menyiapkan backup...')));
    try {
      final file = await ref.read(backupServiceProvider).writeBackupFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Backup Wedding Management',
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal backup: $e')));
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return;
    final file = files.first;

    final String raw;
    try {
      raw = utf8.decode(await file.readAsBytes());
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal membaca file.')),
      );
      return;
    }

    final err = ref.read(backupServiceProvider).validateJson(raw);
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text('File tidak valid: $err')));
      return;
    }

    if (!context.mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore data?'),
        content: const Text(
          'Semua data saat ini akan DIGANTI dengan data dari file backup. '
          'Aplikasi akan otomatis menyimpan backup data saat ini terlebih dahulu.',
        ),
        actions: [
          NeuDialogActions(
            secondaryLabel: 'Batal',
            onSecondary: () => Navigator.of(ctx).pop(false),
            primaryLabel: 'Restore',
            onPrimary: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final preJson = await ref.read(backupServiceProvider).exportToJson();
      final docs = await getApplicationDocumentsDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final preFile = File('${docs.path}/pre_restore_$stamp.json');
      await preFile.writeAsString(preJson);
    } catch (_) {}

    try {
      await ref.read(backupServiceProvider).importFromJson(raw);
      _invalidateAll(ref);
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Restore berhasil. Data dimuat ulang.'),
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Restore gagal (data lama aman): $e')),
      );
    }
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Wedding Management',
      applicationVersion: _appVersion,
      children: const [
        Text('Aplikasi offline-first untuk mengelola persiapan pernikahan dan keuangan.'),
      ],
    );
  }

  Future<void> _checkUpdate() async {
    if (_checkingUpdate) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _checkingUpdate = true);
    try {
      final info = await PackageInfo.fromPlatform();
      final result = await _updateService.checkForUpdate(info.version);
      if (!mounted) return;
      if (result.updateAvailable) {
        _showUpdateDialog(context, result, info.version);
      } else {
        _showUpToDateDialog(context, info.version);
      }
    } on NoReleaseException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal cek update: $e')));
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  void _showUpdateDialog(
    BuildContext context,
    UpdateCheckResult result,
    String currentVersion,
  ) {
    final latest = result.latestVersion ?? '-';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update tersedia'),
        content: Text(
          result.apkUrl == null
              ? 'Versi $latest tersedia, tetapi APK tidak ditemukan di release. '
                  'Versi saat ini $currentVersion.'
              : 'Versi $latest tersedia (versi saat ini $currentVersion). '
                  'Unduh dan pasang pembaruan sekarang?',
        ),
        actions: [
          if (result.apkUrl != null)
            NeuDialogActions(
              secondaryLabel: 'Nanti',
              onSecondary: () => Navigator.of(ctx).pop(),
              primaryLabel: 'Download',
              onPrimary: () {
                Navigator.of(ctx).pop();
                unawaited(_downloadAndInstall(context, result.apkUrl!));
              },
            )
          else
            NeuDialogActions(
              primaryLabel: 'Tutup',
              onPrimary: () => Navigator.of(ctx).pop(),
            ),
        ],
      ),
    );
  }

  void _showUpToDateDialog(BuildContext context, String currentVersion) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aplikasi sudah terbaru'),
        content: Text('Wedding Management v$currentVersion sudah versi terbaru.'),
        actions: [
          NeuDialogActions(
            primaryLabel: 'Tutup',
            onPrimary: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadAndInstall(BuildContext context, String apkUrl) async {
    final messenger = ScaffoldMessenger.of(context);
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final progress = ValueNotifier<DownloadProgress>(
      const DownloadProgress(0, 0),
    );
    bool cancelled = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Mengunduh update'),
          content: ValueListenableBuilder<DownloadProgress>(
            valueListenable: progress,
            builder: (_, value, _) {
              final pct = value.progress != null
                  ? '${(value.progress! * 100).toStringAsFixed(0)}%'
                  : '${(value.downloaded / 1024).toStringAsFixed(0)} KB';
              final sizeText = value.total > 0
                  ? '${_formatBytes(value.downloaded)} / ${_formatBytes(value.total)}'
                  : '';
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NeuProgressBar(value: value.progress ?? 0, height: 8),
                  const SizedBox(height: 8),
                  Text(sizeText.isEmpty ? pct : '$pct ($sizeText)'),
                ],
              );
            },
          ),
          actions: [
            NeuDialogActions(
              primaryLabel: 'Batal',
              primaryVariant: NeuButtonVariant.surface,
              onPrimary: () {
                cancelled = true;
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );

    try {
      final path = await _updateService.downloadApk(
        apkUrl,
        (p) => progress.value = p,
        onCancel: () async => cancelled,
      );

      if (cancelled) {
        await File(path).delete();
        return;
      }
      if (!mounted) return;

      if (rootNavigator.canPop()) rootNavigator.pop();
      final installed = await _updateService.launchInstaller(path);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            installed
                ? 'Ikuti petunjuk untuk menyelesaikan instalasi.'
                : 'Gagal membuka installer.',
          ),
        ),
      );
    } on DownloadCancelledException {
      // Dialog sudah ditutup oleh tombol Batal.
    } catch (e) {
      if (!mounted || cancelled) return;
      if (rootNavigator.canPop()) rootNavigator.pop();
      messenger.showSnackBar(SnackBar(content: Text('Download gagal: $e')));
    } finally {
      progress.dispose();
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1).replaceAll('.', ',')} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  static const _accentPresets = [
    Color(0xFF6546E8),
    Color(0xFF2F6FED),
    Color(0xFF0EA5A4),
    Color(0xFF18B77A),
    Color(0xFFD98A2B),
    Color(0xFFE54862),
    Color(0xFFD9468F),
    Color(0xFF7C3AED),
  ];

  void _showColorPicker(BuildContext context, WidgetRef ref) {
    final initial = ref.read(themeColorProvider);
    Color selectedColor = initial;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final previewNeu = NeuPalette.fromSeed(
            Theme.of(ctx).brightness,
            selectedColor,
          );
          return AlertDialog(
            title: const Text('Pilih Warna Aksen'),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Pratinjau mini: kartu terangkat, pill dan tombol ikut aksen.
                  NeuContainer(
                    style: NeuStyle.inset,
                    radius: 16,
                    distance: 3,
                    blur: 6,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        NeuContainer(
                          style: NeuStyle.inset,
                          radius: 12,
                          width: 40,
                          height: 40,
                          color: previewNeu.softPrimary,
                          distance: 2,
                          blur: 4,
                          child: Icon(LucideIcons.palette, color: previewNeu.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pratinjau aksen',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: previewNeu.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: previewNeu.softPrimary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 40,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: previewNeu.primary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var row = 0; row < 2; row++) ...[
                    if (row > 0) const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: _accentPresets
                          .skip(row * 4)
                          .take(4)
                          .map((c) {
                        final active = c.toARGB32() == selectedColor.toARGB32();
                        return Semantics(
                          button: true,
                          selected: active,
                          label: 'Preset warna',
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              setDialogState(() => selectedColor = c);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: active
                                    ? Border.all(color: Colors.white, width: 2.5)
                                    : null,
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color:
                                              Colors.black.withValues(alpha: 0.18),
                                          blurRadius: 4,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: active
                                  ? Icon(
                                      LucideIcons.check,
                                      size: 16,
                                      color: NeuPalette.contrast(
                                                  c, Colors.white) >=
                                              3
                                          ? Colors.white
                                          : const Color(0xFF17183D),
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  NeuContainer(
                    style: NeuStyle.inset,
                    radius: 14,
                    distance: 3,
                    blur: 6,
                    padding: const EdgeInsets.all(4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ColorPicker(
                        pickerColor: selectedColor,
                        onColorChanged: (color) =>
                            setDialogState(() => selectedColor = color),
                        pickerAreaHeightPercent: 0.55,
                        enableAlpha: false,
                        displayThumbColor: true,
                        paletteType: PaletteType.hsvWithHue,
                        labelTypes: const [],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: NeuButton(
                      label: 'Batal',
                      variant: NeuButtonVariant.surface,
                      minHeight: 44,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: NeuButton(
                      label: 'Simpan',
                      variant: NeuButtonVariant.primary,
                      minHeight: 44,
                      onPressed: () {
                        ref
                            .read(themeColorProvider.notifier)
                            .setColor(selectedColor);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final profileAsync = ref.watch(activeWeddingProfileProvider);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Profil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('Data pernikahan & pengaturan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: palette.muted)),
          ],
        ),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile == null) return const Center(child: Text('Profil belum dibuat.'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ProfileCard(
                profile: profile,
                onEdit: () => context.push('/profile/edit', extra: profile),
              ),
              const SizedBox(height: 18),
              _SettingsCard(
                onBackup: () => _backup(context, ref),
                onRestore: () => _restore(context, ref),
                onReminder: () {
                  ref.read(mainTabProvider.notifier).state = 1;
                  ref.read(prepTabProvider.notifier).state = 4;
                },
                onAbout: () => _showAbout(context),
                appVersion: _appVersion,
                onPickColor: () => _showColorPicker(context, ref),
                onUpdate: _checkingUpdate ? () {} : _checkUpdate,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// Profile Card
// ============================================================

class _ProfileCard extends StatelessWidget {
  final WeddingProfile profile;
  final VoidCallback onEdit;
  const _ProfileCard({required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final df = DateFormat('d MMMM yyyy', 'id_ID');
    final weddingText = profile.weddingDate != null ? df.format(profile.weddingDate!) : 'Belum diatur';
    final engagementText = profile.engagementDate != null ? df.format(profile.engagementDate!) : 'Belum diatur';
    final locationText = (profile.weddingLocation?.isNotEmpty ?? false) ? profile.weddingLocation! : 'Belum diatur';

    return NeuContainer(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeuContainer(
                style: NeuStyle.inset,
                radius: 28,
                width: 56,
                height: 56,
                color: palette.softPrimary,
                distance: 3,
                blur: 6,
                child: Icon(LucideIcons.heart, color: palette.primary, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      '${profile.partnerOne} & ${profile.partnerTwo}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.ink),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    NeuContainer(
                      style: NeuStyle.inset,
                      radius: 20,
                      color: palette.softSuccess,
                      distance: 2,
                      blur: 4,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: const Text(
                        'Profil aktif',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.success),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NeuButton(
                label: 'Edit',
                icon: LucideIcons.pencil,
                variant: NeuButtonVariant.soft,
                minHeight: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const NeuDivider(height: 2),
          const SizedBox(height: 12),
          _infoRow('Tanggal pernikahan', weddingText, palette),
          const SizedBox(height: 10),
          _infoRow('Tanggal lamaran', engagementText, palette),
          const SizedBox(height: 10),
          _infoRow('Lokasi', locationText, palette),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, NeuPalette palette) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: TextStyle(fontSize: 12, color: palette.muted, fontWeight: FontWeight.w500)),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13, color: palette.ink, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Settings Card
// ============================================================

class _SettingsCard extends StatelessWidget {
  final VoidCallback onBackup;
  final VoidCallback onRestore;
  final VoidCallback onReminder;
  final VoidCallback onAbout;
  final String appVersion;
  final VoidCallback onPickColor;
  final VoidCallback onUpdate;

  const _SettingsCard({
    required this.onBackup,
    required this.onRestore,
    required this.onReminder,
    required this.onAbout,
    required this.appVersion,
    required this.onPickColor,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Pengaturan & Data', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.ink)),
            ),
          ),
          _row(
            title: 'Warna Aksen',
            subtitle: 'Ubah tema warna aplikasi',
            actionLabel: 'Pilih',
            onAction: onPickColor,
            palette: palette,
            context: context,
          ),
          const NeuDivider(height: 2),
          _row(
            title: 'Cadangkan data',
            subtitle: 'Simpan semua data sebagai JSON',
            actionLabel: 'Cadangkan',
            onAction: onBackup,
            palette: palette,
            context: context,
          ),
          const NeuDivider(height: 2),
          _row(
            title: 'Pulihkan data',
            subtitle: 'Pulihkan dari file JSON',
            actionLabel: 'Pilih file',
            onAction: onRestore,
            palette: palette,
            context: context,
          ),
          const NeuDivider(height: 2),
          _row(
            title: 'Pengingat',
            subtitle: 'Jadwal dan notifikasi persiapan',
            actionLabel: 'Kelola',
            onAction: onReminder,
            palette: palette,
            context: context,
          ),
          const NeuDivider(height: 2),
          _row(
            title: 'Tentang aplikasi',
            subtitle: 'Wedding Management v$appVersion',
            actionLabel: 'Info',
            onAction: onAbout,
            palette: palette,
            context: context,
          ),
          const NeuDivider(height: 2),
          _row(
            title: 'Periksa pembaruan',
            subtitle: 'Cek versi terbaru yang tersedia',
            actionLabel: 'Periksa',
            onAction: onUpdate,
            palette: palette,
            context: context,
          ),
        ],
      ),
    );
  }

  Widget _row({
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
    required NeuPalette palette,
    required BuildContext context,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.ink)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: palette.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          NeuButton(
            label: actionLabel,
            variant: NeuButtonVariant.soft,
            minHeight: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}
