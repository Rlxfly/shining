import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/pju_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/pole_map_illustration.dart';
import '../widgets/screen_header.dart';

/// Layar Perangkat & GPS:
/// - Kartu identitas hardware (ID perangkat, board, sensor, Wi-Fi + RSSI)
/// - Kartu lokasi tiang dengan peta ilustrasi CustomPaint & tombol "Perbarui koordinat GPS"
/// - Kartu pengaturan notifikasi (3 saklar) + status penyimpanan SQLite lokal
class DeviceScreen extends StatelessWidget {
  const DeviceScreen({super.key});

  void _showSnack(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _showEditDeviceIdDialog(
    BuildContext context,
    PjuProvider provider,
  ) async {
    final controller =
        TextEditingController(text: provider.settings.activeDeviceId);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti ID Perangkat'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'ID Node Firebase (/devices/{id})',
            hintText: 'Contoh: ARD-LMP-001',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPastel,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty) {
      await provider.changeActiveDeviceId(updated);
      if (context.mounted) {
        _showSnack(context, 'Perangkat aktif diubah ke $updated');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PjuProvider>();
    final info = provider.info;
    final location = provider.location;
    final settings = provider.settings;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(
            subtitle: 'Hardware & Lokasi',
            title: 'Perangkat',
          ),
          const SizedBox(height: 20),

          // Kartu identitas hardware
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary,
                      ),
                      child: const Icon(
                        Icons.memory_rounded,
                        size: 20,
                        color: AppColors.textOnPastel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Identitas perangkat',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Node aktif: ${settings.activeDeviceId}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _showEditDeviceIdDialog(context, provider),
                      child: const Text('Ubah ID'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _InfoRow(label: 'ID Perangkat', value: settings.activeDeviceId),
                _InfoRow(label: 'Board', value: info.board),
                _InfoRow(label: 'Sensor & Aktuator', value: info.sensor),
                _InfoRow(
                  label: 'Jaringan Wi-Fi',
                  value:
                      '${info.ssid} (${info.rssi} dBm • ${info.signalQualityLabel})',
                  isLast: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Kartu lokasi GPS tiang
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lokasi tiang PJU',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Catat titik koordinat GPS saat berada di dekat tiang lampu.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                PoleMapIllustration(label: location.label),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.my_location_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Koordinat: ${location.lat.toStringAsFixed(6)}, ${location.lng.toStringAsFixed(6)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  height: 50,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.withOpacityCompat(
                          AppColors.primary,
                          0.30,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: provider.isUpdatingLocation
                        ? null
                        : () async {
                            final result =
                                await provider.updatePoleGpsLocation();
                            if (!context.mounted) return;
                            if (result.isSuccess) {
                              _showSnack(
                                context,
                                'Koordinat GPS tiang berhasil diperbarui',
                              );
                            } else {
                              _showSnack(
                                context,
                                result.errorMessage ??
                                    'Gagal memperbarui lokasi GPS',
                                action: result.isPermanentlyDenied
                                    ? SnackBarAction(
                                        label: 'Pengaturan',
                                        onPressed: () => provider.locationService
                                            .openAppSettingsPage(),
                                      )
                                    : null,
                              );
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPastel,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: provider.isUpdatingLocation
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.textOnPastel,
                            ),
                          )
                        : const Icon(Icons.gps_fixed_rounded, size: 18),
                    label: Text(
                      provider.isUpdatingLocation
                          ? 'Membaca lokasi GPS...'
                          : 'Perbarui koordinat GPS',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Kartu pengaturan notifikasi & SQLite
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengaturan notifikasi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _NotificationToggleRow(
                  title: 'Lampu menyala / padam',
                  subtitle: 'Kirim notifikasi setiap status lampu berubah.',
                  value: settings.notifyLampChange,
                  onChanged: provider.setNotifyLampChange,
                ),
                Divider(height: 16, color: context.borderColor),
                _NotificationToggleRow(
                  title: 'Peringatan perangkat offline',
                  subtitle: 'Peringatkan jika Arduino offline lebih dari 10 menit.',
                  value: settings.notifyOfflineAlert,
                  onChanged: provider.setNotifyOfflineAlert,
                ),
                Divider(height: 16, color: context.borderColor),
                _NotificationToggleRow(
                  title: 'Laporan harian pukul 07.00',
                  subtitle: 'Pengingat ringkasan aktivitas PJU setiap pagi.',
                  value: settings.notifyDailyReport,
                  onChanged: provider.setNotifyDailyReport,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.withOpacityCompat(
                      AppColors.secondary,
                      0.20,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        size: 17,
                        color: AppColors.textOnPastel,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Penyimpanan lokal: SQLite aktif (${provider.totalLogCount} log)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: context.isDark
                                ? context.textPrimary
                                : AppColors.textOnPastel,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
