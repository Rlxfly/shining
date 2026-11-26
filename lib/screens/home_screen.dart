import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_status.dart';
import '../providers/lamp_provider.dart';
import '../providers/riwayat_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_chip.dart';
import '../widgets/device_picker_sheet.dart';
import '../widgets/error_banner_card.dart';
import '../widgets/metric_small_card.dart';
import '../widgets/power_button.dart';
import '../widgets/status_hero_card.dart';

/// Halaman Beranda utama: sapaan, koneksi, status lampu, mode, kontrol daya,
/// nilai LDR/ambang batas, serta tombol "Cek status" & "Kirim laporan".
class HomeScreen extends StatelessWidget {
  /// Membuat halaman [HomeScreen].
  const HomeScreen({super.key});

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Rect? _shareOrigin(BuildContext context) {
    final renderObject = context.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      return renderObject.localToGlobal(Offset.zero) & renderObject.size;
    }
    return null;
  }

  Future<void> _showQuickThresholdSheet(
    BuildContext context,
    LampProvider lamp,
  ) async {
    var draft = lamp.effectiveThreshold.toDouble();
    final tokens = AppThemeTokens.of(context);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Atur Ambang Batas Cahaya',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Nilai saat ini: ${draft.round()} (rentang 100 - 900). '
                      'Jika LDR di bawah nilai ini, lampu menyala otomatis.',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Slider(
                      min: 100,
                      max: 900,
                      divisions: 80,
                      value: draft,
                      label: draft.round().toString(),
                      onChanged: (val) => setModalState(() => draft = val),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        final ok = await lamp.updateThreshold(draft.round());
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Ambang batas diatur ke ${draft.round()}'
                                    : (lamp.activeError?.message ??
                                        'Gagal mengirim ambang batas'),
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Simpan & Kirim ke Arduino'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final lamp = context.watch<LampProvider>();
    final settings = context.watch<SettingsProvider>().settings;
    final riwayat = context.read<RiwayatProvider>();

    final status = lamp.latestStatus;
    final isConnected = lamp.connectionStatus.isConnected;
    final currentMode = status?.mode ?? LampMode.auto;
    final currentThreshold = lamp.effectiveThreshold;
    final deviceLabel =
        lamp.connectedDevice?.name ?? settings.lastDeviceName;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          if (isConnected) {
            await lamp.refreshStatus();
          } else {
            await lamp.tryAutoReconnect();
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Sapaan + Judul + Chip Status Koneksi
                  Text(
                    _greetingText(),
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Lampu Jalan Otomatis',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConnectionChip(
                      status: lamp.connectionStatus,
                      deviceName: deviceLabel,
                      isSimulationMode: lamp.isSimulationMode,
                      onTap: () => DevicePickerSheet.show(context),
                    ),
                  ),

                  // Penanganan Error Jelas (Bluetooth mati / izin / putus / timeout 3 dtk)
                  if (lamp.activeError != null) ...[
                    const SizedBox(height: 16),
                    ErrorBannerCard(
                      error: lamp.activeError!,
                      onRetry: () => lamp.retryLastAction(),
                      onOpenSettings: lamp.activeError!.canOpenSettings
                          ? () => lamp.openSystemAppSettings()
                          : null,
                      onDismiss: () => lamp.clearError(),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // 2. Kartu Status Berwarna 0xFF808EFF
                  StatusHeroCard(
                    status: status,
                    isConnected: isConnected,
                  ),

                  const SizedBox(height: 20),

                  // 3. Pilihan Mode Otomatis / Manual (SegmentedButton)
                  SegmentedButton<LampMode>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<LampMode>>[
                      ButtonSegment<LampMode>(
                        value: LampMode.auto,
                        icon: Icon(Icons.auto_mode_rounded),
                        label: Text('Otomatis'),
                      ),
                      ButtonSegment<LampMode>(
                        value: LampMode.manual,
                        icon: Icon(Icons.touch_app_rounded),
                        label: Text('Manual'),
                      ),
                    ],
                    selected: <LampMode>{currentMode},
                    onSelectionChanged: isConnected && !lamp.isBusy
                        ? (selection) async {
                            final nextMode = selection.first;
                            if (nextMode == currentMode) return;
                            final ok = await lamp.setMode(nextMode);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Mode diubah ke ${nextMode.labelId}'
                                        : (lamp.activeError?.message ??
                                            'Gagal mengubah mode'),
                                  ),
                                ),
                              );
                            }
                          }
                        : null,
                  ),

                  const SizedBox(height: 24),

                  // 4. Tombol Daya Bulat Besar (92 px)
                  Center(
                    child: PowerButton(
                      isLampOn: status?.isLampOn ?? false,
                      mode: currentMode,
                      isConnected: isConnected,
                      isBusy: lamp.isBusy,
                      onPressed: () async {
                        final ok = await lamp.toggleLampManual();
                        if (context.mounted) {
                          final isNowOn = lamp.latestStatus?.isLampOn ?? false;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? (isNowOn
                                        ? 'Lampu berhasil dinyalakan'
                                        : 'Lampu berhasil dimatikan')
                                    : (lamp.activeError?.message ??
                                        'Perintah lampu gagal'),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 5. Dua Kartu Kecil (Nilai LDR & Ambang Batas)
                  Row(
                    children: [
                      Expanded(
                        child: MetricSmallCard(
                          icon: Icons.wb_sunny_outlined,
                          label: 'Nilai LDR',
                          value: status != null ? '${status.ldrValue}' : '--',
                          subtitle: status != null
                              ? '${status.lightConditionLabel} (0 - 1023)'
                              : 'Menunggu data',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricSmallCard(
                          icon: Icons.tune_rounded,
                          label: 'Ambang Batas',
                          value: '$currentThreshold',
                          subtitle: 'Ketuk untuk atur',
                          onTap: () => _showQuickThresholdSheet(context, lamp),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 6. Dua Tombol Utama: "Cek status" & "Kirim laporan"
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: lamp.isBusy
                              ? null
                              : () async {
                                  if (!isConnected) {
                                    await DevicePickerSheet.show(context);
                                    return;
                                  }
                                  final ok = await lamp.refreshStatus();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Status terbaru berhasil diterima'
                                              : (lamp.activeError?.message ??
                                                  'Gagal memperbarui status'),
                                        ),
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.sync_rounded, size: 19),
                          label: const Text('Cek status'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Builder(
                          builder: (btnCtx) => FilledButton.icon(
                            onPressed: () async {
                              await riwayat.shareSummaryReport(
                                sharePositionOrigin: _shareOrigin(btnCtx),
                              );
                            },
                            icon: const Icon(Icons.share_rounded, size: 19),
                            label: const Text('Kirim laporan'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
