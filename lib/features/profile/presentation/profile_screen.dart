import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart'; 
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/app/theme/theme_provider.dart';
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore data?'),
        content: const Text(
          'Semua data saat ini akan DIGANTI dengan data dari file backup. '
          'Aplikasi akan otomatis menyimpan backup data saat ini terlebih dahulu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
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
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Nanti'),
          ),
          if (result.apkUrl != null)
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                unawaited(_downloadAndInstall(context, result.apkUrl!));
              },
              child: const Text('Download'),
            )
          else
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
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
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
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
                  LinearProgressIndicator(value: value.progress),
                  const SizedBox(height: 8),
                  Text(sizeText.isEmpty ? pct : '$pct ($sizeText)'),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                cancelled = true;
                Navigator.of(ctx).pop();
              },
              child: const Text('Batal'),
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
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _showColorPicker(BuildContext context, WidgetRef ref) {
    Color selectedColor = ref.read(themeColorProvider);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih Warna Aksen'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: selectedColor,
            onColorChanged: (color) => selectedColor = color,
            pickerAreaHeightPercent: 0.7,
            enableAlpha: false,
            displayThumbColor: true,
            paletteType: PaletteType.hsvWithHue,
            labelTypes: const [],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              ref.read(themeColorProvider.notifier).setColor(selectedColor);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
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
              const SizedBox(height: 16),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.softPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite, color: Theme.of(context).colorScheme.primary, size: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      '${profile.partnerOne} & ${profile.partnerTwo}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.ink),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.softSuccess,
                          borderRadius: const BorderRadius.all(Radius.circular(20)),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          child: Text(
                            'Profil aktif',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.success),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                  backgroundColor: palette.softPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit, size: 14),
                    SizedBox(width: 4),
                    Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: palette.line),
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

  Widget _infoRow(String label, String value, AppPalette palette) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: TextStyle(fontSize: 12, color: palette.muted, fontWeight: FontWeight.w500)),
        ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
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
          Divider(height: 1, color: palette.line),
          _row(
            title: 'Backup data',
            subtitle: 'Simpan semua data sebagai JSON',
            actionLabel: 'Backup',
            onAction: onBackup,
            palette: palette,
            context: context,
          ),
          Divider(height: 1, color: palette.line),
          _row(
            title: 'Restore data',
            subtitle: 'Pulihkan dari file JSON',
            actionLabel: 'Pilih file',
            onAction: onRestore,
            palette: palette,
            context: context,
          ),
          Divider(height: 1, color: palette.line),
          _row(
            title: 'Pengingat',
            subtitle: 'Jadwal dan notifikasi persiapan',
            actionLabel: 'Kelola',
            onAction: onReminder,
            palette: palette,
            context: context,
          ),
          Divider(height: 1, color: palette.line),
          _row(
            title: 'Tentang aplikasi',
            subtitle: 'Wedding Management v$appVersion',
            actionLabel: 'Info',
            onAction: onAbout,
            trailingPill: 'Update',
            onTrailingTap: onUpdate,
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
    String? trailingPill,
    VoidCallback? onTrailingTap,
    required AppPalette palette,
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
          if (trailingPill != null)
            InkWell(
              onTap: onTrailingTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.softPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  trailingPill,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary),
                ),
              ),
            )
          else
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                backgroundColor: palette.softPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(actionLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}