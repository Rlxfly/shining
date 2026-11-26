import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/lamp_provider.dart';
import '../providers/riwayat_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/device_picker_sheet.dart';

/// Halaman Pengaturan: koneksi Bluetooth, slider ambang batas LDR (100-900),
/// saklar notifikasi, simpan riwayat otomatis, mode simulasi, dan mode gelap.
class SettingsScreen extends StatefulWidget {
  /// Membuat halaman [SettingsScreen].
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _draggingThreshold;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final lamp = context.watch<LampProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final riwayat = context.read<RiwayatProvider>();
    final settings = settingsProvider.settings;

    final isConnected = lamp.connectionStatus.isConnected;
    final sliderValue =
        (_draggingThreshold ?? lamp.effectiveThreshold.toDouble())
            .clamp(100.0, 900.0);

    final activeDeviceName = lamp.connectedDevice?.name ??
        settings.lastDeviceName ??
        'Belum ada perangkat';
    final activeAddress =
        lamp.connectedDevice?.address ?? settings.lastDeviceAddress ?? '-';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Kartu Koneksi Perangkat
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isConnected
                                    ? AppColors.secondary
                                    : tokens.subtleSurface,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                lamp.isSimulationMode
                                    ? Icons.memory_rounded
                                    : (isConnected
                                        ? Icons.bluetooth_connected_rounded
                                        : Icons.bluetooth_rounded),
                                color: isConnected
                                    ? AppColors.textOnPastel
                                    : tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeDeviceName,
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isConnected
                                        ? 'Terhubung • $activeAddress'
                                        : 'Terputus • Alamat: $activeAddress',
                                    style: TextStyle(
                                      color: tokens.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => DevicePickerSheet.show(context),
                                icon: const Icon(Icons.search_rounded, size: 19),
                                label: Text(
                                  isConnected ? 'Ganti' : 'Pilih Perangkat',
                                ),
                              ),
                            ),
                            if (isConnected) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    await lamp.disconnect();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Koneksi perangkat diputuskan.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.link_off_rounded,
                                    size: 19,
                                  ),
                                  label: const Text('Putuskan'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Slider Ambang Batas Cahaya (100 - 900)
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Ambang Batas Cahaya (LDR)',
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${sliderValue.round()}',
                                style: const TextStyle(
                                  color: AppColors.textOnPastel,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pada mode Otomatis, lampu menyala jika pembacaan LDR di bawah ${sliderValue.round()} (gelap) dan padam saat lebih terang.',
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          min: 100,
                          max: 900,
                          divisions: 80,
                          value: sliderValue,
                          label: sliderValue.round().toString(),
                          onChanged: (val) {
                            setState(() => _draggingThreshold = val);
                          },
                          onChangeEnd: (val) async {
                            final target = val.round();
                            setState(() => _draggingThreshold = null);
                            final ok = await lamp.updateThreshold(target);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? (isConnected
                                            ? 'Ambang batas $target dikirim ke Arduino'
                                            : 'Ambang batas $target disimpan lokal')
                                        : (lamp.activeError?.message ??
                                            'Gagal memperbarui ambang batas'),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '100 (Sangat Gelap)',
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              '900 (Terang)',
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. Saklar Preferensi & Mode Simulasi / Mode Gelap
                  _SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: settings.notificationsEnabled,
                          onChanged: (val) async {
                            await settingsProvider
                                .setNotificationsEnabled(val);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    val
                                        ? 'Notifikasi lokal diaktifkan'
                                        : 'Notifikasi lokal dimatikan',
                                  ),
                                ),
                              );
                            }
                          },
                          title: Text(
                            'Notifikasi Lokal',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Beri tahu saat lampu menyala/padam atau Bluetooth terputus',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          value: settings.autoSaveHistory,
                          onChanged: (val) async {
                            await settingsProvider.setAutoSaveHistory(val);
                          },
                          title: Text(
                            'Simpan Riwayat Otomatis',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Catat perubahan status/mode serta log berkala tiap 5 menit',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          value: settings.simulationMode,
                          onChanged: (val) async {
                            await lamp.setSimulationMode(val);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    val
                                        ? 'Mode simulasi aktif (tanpa alat Arduino)'
                                        : 'Mode Bluetooth nyata diaktifkan',
                                  ),
                                ),
                              );
                            }
                          },
                          title: Text(
                            'Mode Simulasi (Demo)',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Buat data LDR dan balasan Arduino palsu untuk pengujian tanpa alat',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        if (settings.simulationMode) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await riwayat.seedDemoData24Hours(
                                  threshold: settings.threshold,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Data demo 24 jam berhasil dibuat di Laporan.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.auto_graph_rounded),
                              label: const Text(
                                'Isi Data Contoh Grafik 24 Jam',
                              ),
                            ),
                          ),
                        ],
                        const Divider(),
                        SwitchListTile(
                          value: settings.darkMode,
                          onChanged: (val) => settingsProvider.setDarkMode(val),
                          title: Text(
                            'Mode Gelap',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Gunakan tampilan latar gelap yang nyaman di malam hari',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Informasi Perangkat & Protokol
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.accent.withAlpha(48),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: AppColors.textOnPastel,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Informasi Komunikasi Hardware',
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• Perangkat: Arduino Uno (ATmega328P), Sensor LDR, Modul Relay, Bluetooth HC-05/HC-06 (9600 baud).\n'
                          '• Koneksi Bluetooth Classic serial (RFCOMM/SPP) ditujukan untuk Android.\n'
                          '• Perintah serial: STATUS?, LAMP:ON, LAMP:OFF, MODE:AUTO, MODE:MANUAL, THR:100..900.',
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: tokens.cardBorder, width: 1.2),
      ),
      child: child,
    );
  }
}
