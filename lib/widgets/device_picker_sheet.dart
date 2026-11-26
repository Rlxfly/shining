import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/bluetooth_device_info.dart';
import '../providers/lamp_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';

/// Bottom sheet pemilih perangkat Bluetooth HC-05 / HC-06 yang sudah dipasangkan.
class DevicePickerSheet extends StatefulWidget {
  /// Membuat modal pemilih perangkat Bluetooth.
  const DevicePickerSheet({super.key});

  /// Membuka [DevicePickerSheet] sebagai modal bottom sheet.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const DevicePickerSheet(),
    );
  }

  @override
  State<DevicePickerSheet> createState() => _DevicePickerSheetState();
}

class _DevicePickerSheetState extends State<DevicePickerSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LampProvider>().loadPairedDevices();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final lamp = context.watch<LampProvider>();
    final lastAddress =
        context.watch<SettingsProvider>().settings.lastDeviceAddress;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lamp.isSimulationMode
                            ? 'Perangkat Simulasi'
                            : 'Pilih Perangkat Bluetooth',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lamp.isSimulationMode
                            ? 'Mode simulasi aktif tanpa alat fisik'
                            : 'Menampilkan modul HC-05/HC-06 yang sudah dipasangkan',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: lamp.isLoadingDevices
                      ? null
                      : () => lamp.loadPairedDevices(),
                  tooltip: 'Segarkan daftar perangkat',
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (lamp.isLoadingDevices)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (lamp.activeError != null && lamp.pairedDevices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Text(
                      lamp.activeError!.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => lamp.loadPairedDevices(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              )
            else if (lamp.pairedDevices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Icon(
                      Icons.bluetooth_searching_rounded,
                      size: 40,
                      color: tokens.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Belum ada perangkat terpasang. Pasangkan modul HC-05/HC-06 '
                      'terlebih dahulu di menu Bluetooth ponsel (PIN default: 1234 atau 0000).',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: lamp.pairedDevices.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final device = lamp.pairedDevices[index];
                    final isCurrent =
                        lamp.connectedDevice?.address == device.address &&
                            lamp.connectionStatus.isConnected;
                    final isLast = device.address == lastAddress;

                    return _DeviceTile(
                      device: device,
                      isCurrent: isCurrent,
                      isLastUsed: isLast,
                      isBusy: lamp.isBusy,
                      onTap: () async {
                        final ok = await lamp.connectToDevice(device);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Berhasil terhubung ke ${device.name}'
                                    : (lamp.activeError?.message ??
                                        'Gagal terhubung ke ${device.name}'),
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            if (lamp.connectionStatus.isConnected) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  await lamp.disconnect();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Koneksi perangkat diputuskan.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.link_off_rounded),
                label: const Text('Putuskan koneksi saat ini'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.isCurrent,
    required this.isLastUsed,
    required this.isBusy,
    required this.onTap,
  });

  final BluetoothDeviceInfo device;
  final bool isCurrent;
  final bool isLastUsed;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Material(
      color: isCurrent
          ? AppColors.secondary.withAlpha(65)
          : tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(
          color: isCurrent ? AppColors.primary : tokens.cardBorder,
          width: isCurrent ? 1.5 : 1.1,
        ),
      ),
      child: InkWell(
        onTap: isBusy ? null : onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? AppColors.secondary
                        : tokens.subtleSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCurrent
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_rounded,
                    color: isCurrent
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
                        device.name,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isLastUsed && !isCurrent
                            ? '${device.address} • Terakhir digunakan'
                            : device.address,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCurrent)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        color: AppColors.textOnPastel,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: tokens.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
