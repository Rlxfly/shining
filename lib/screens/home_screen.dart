import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/device_state.dart';
import '../providers/pju_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/hero_status_card.dart';
import '../widgets/pastel_segmented_control.dart';
import '../widgets/power_halo_button.dart';
import '../widgets/screen_header.dart';

/// Layar Beranda: sapaan sesuai jam, chip koneksi, kartu hero status,
/// segmented Otomatis/Manual, tombol daya halo 104 px, dan Cek status / Kirim laporan.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _showSnack(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PjuProvider>();
    final status = provider.status;
    final isOffline = provider.isOffline || provider.isDeviceHeartbeatOffline;
    final isBusy = provider.syncStatus.phase == SyncPhase.sending;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            subtitle: _greetingByHour(),
            title: 'Lampu Jalan',
            trailing: _ConnectionChip(
              deviceId: provider.settings.activeDeviceId,
              isOffline: isOffline,
              isMock: provider.isMockMode,
            ),
          ),

          if (provider.errorBanner != null || isOffline) ...[
            const SizedBox(height: 14),
            _StatusNoticeBanner(
              message: provider.errorBanner ??
                  'Perangkat tidak mengirim heartbeat > 30 detik. Seluruh kontrol dinonaktifkan.',
            ),
          ],

          const SizedBox(height: 20),

          // Kartu hero status lampu & intensitas cahaya LDR
          HeroStatusCard(
            status: status,
            isOffline: isOffline,
          ),

          const SizedBox(height: 20),

          // Segmented control Otomatis / Manual
          PastelSegmentedControl<ControlMode>(
            enabled: !provider.controlsDisabled && !isBusy,
            selectedValue: status.mode,
            items: const [
              SegmentedItem(value: ControlMode.auto, label: 'Otomatis'),
              SegmentedItem(value: ControlMode.manual, label: 'Manual'),
            ],
            onChanged: (mode) async {
              if (mode == status.mode) return;
              final ok = await provider.changeMode(mode);
              if (!context.mounted) return;
              if (ok) {
                _showSnack(context, 'Mode diubah ke ${mode.label}');
              } else {
                _showSnack(
                  context,
                  provider.syncStatus.message,
                  action: SnackBarAction(
                    label: 'Coba lagi',
                    onPressed: () => provider.retryLastCommand(),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 24),

          // Tombol daya bulat 104 px dengan tiga lingkaran halo bertingkat
          Center(
            child: PowerHaloButton(
              isLampOn: status.lamp == LampState.on,
              isManualMode: status.mode == ControlMode.manual,
              isOffline: provider.controlsDisabled,
              isBusy: isBusy,
              onTap: () async {
                if (provider.controlsDisabled) {
                  _showSnack(
                    context,
                    'Perangkat sedang offline atau tidak ada internet.',
                  );
                  return;
                }
                if (status.mode == ControlMode.auto) {
                  _showSnack(context, 'Pindah ke mode Manual dulu');
                  return;
                }

                final target = status.lamp == LampState.on
                    ? LampState.off
                    : LampState.on;
                final ok = await provider.setLamp(target);
                if (!context.mounted) return;
                if (ok) {
                  _showSnack(
                    context,
                    target == LampState.on
                        ? 'Lampu berhasil dinyalakan'
                        : 'Lampu berhasil dipadamkan',
                  );
                } else {
                  _showSnack(
                    context,
                    provider.syncStatus.message,
                    action: SnackBarAction(
                      label: 'Coba lagi',
                      onPressed: () => provider.retryLastCommand(),
                    ),
                  );
                }
              },
            ),
          ),

          const SizedBox(height: 26),

          // Dua tombol aksi bawah: Cek status & Kirim laporan
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: provider.isCheckingStatus
                        ? null
                        : () async {
                            final err = await provider.checkStatusNow();
                            if (!context.mounted) return;
                            if (err != null) {
                              _showSnack(context, err);
                            } else {
                              _showSnack(context, 'Status terbaru berhasil dimuat');
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: context.cardColor,
                      foregroundColor: context.textPrimary,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: provider.isCheckingStatus
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.textPrimary,
                            ),
                          )
                        : const Icon(Icons.sync_rounded, size: 19),
                    label: const Text(
                      'Cek status',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.withOpacityCompat(
                          AppColors.primary,
                          0.34,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: () async {
                      await provider.shareActivityReport();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPastel,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: 19),
                    label: const Text(
                      'Kirim laporan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConnectionChip extends StatelessWidget {
  final String deviceId;
  final bool isOffline;
  final bool isMock;

  const _ConnectionChip({
    required this.deviceId,
    required this.isOffline,
    required this.isMock,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isOffline
        ? (context.isDark
            ? AppColors.withOpacityCompat(AppColors.danger, 0.28)
            : AppColors.dangerSoft)
        : AppColors.secondary;

    final dotColor = isOffline ? AppColors.danger : const Color(0xFF16A34A);

    final textColor =
        isOffline && context.isDark ? Colors.white : AppColors.textOnPastel;

    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            isOffline
                ? 'Offline'
                : (isMock ? '$deviceId • Sim' : deviceId),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusNoticeBanner extends StatelessWidget {
  final String message;

  const _StatusNoticeBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.isDark
            ? AppColors.withOpacityCompat(AppColors.danger, 0.20)
            : AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.withOpacityCompat(AppColors.danger, 0.40),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 19,
            color: AppColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.isDark ? Colors.white : AppColors.textOnPastel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
