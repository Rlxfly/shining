import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/device_state.dart';
import '../providers/pju_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import '../widgets/sync_status_card.dart';

/// Layar Kontrol & Kalibrasi:
/// 1. Kartu pilih mode (Otomatis / Manual)
/// 2. Kartu sakelar manual (Nyalakan / Padamkan)
/// 3. Kartu kalibrasi ambang cahaya (slider 0-100% + tombol kirim konfigurasi)
/// 4. Kartu status sinkronisasi (round-trip Firebase <-> ESP8266 <-> Arduino)
class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  double? _sliderDraft;

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PjuProvider>();
    final status = provider.status;
    final disabled = provider.controlsDisabled ||
        provider.syncStatus.phase == SyncPhase.sending;

    final displayedThreshold =
        (_sliderDraft ?? status.threshold.toDouble()).round().clamp(0, 100);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(
            subtitle: 'Kendali & Kalibrasi',
            title: 'Kontrol Lampu',
          ),
          const SizedBox(height: 20),

          // Kartu 1: Pilih mode
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode operasi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih kendali otomatis oleh sensor LDR atau manual lewat aplikasi.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ModeChoiceButton(
                        title: 'Otomatis',
                        subtitle: 'Sensor LDR',
                        icon: Icons.wb_twilight_rounded,
                        isSelected: status.mode == ControlMode.auto,
                        disabled: disabled,
                        onTap: () async {
                          if (status.mode == ControlMode.auto) return;
                          final ok = await provider.changeMode(ControlMode.auto);
                          if (!context.mounted) return;
                          if (ok) {
                            _showSnack(context, 'Mode Otomatis (Sensor LDR) aktif');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ModeChoiceButton(
                        title: 'Manual',
                        subtitle: 'Remote app',
                        icon: Icons.touch_app_outlined,
                        isSelected: status.mode == ControlMode.manual,
                        disabled: disabled,
                        onTap: () async {
                          if (status.mode == ControlMode.manual) return;
                          final ok =
                              await provider.changeMode(ControlMode.manual);
                          if (!context.mounted) return;
                          if (ok) {
                            _showSnack(context, 'Mode Manual (Remote app) aktif');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Kartu 2: Sakelar manual
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sakelar manual',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (status.mode == ControlMode.auto)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.withOpacityCompat(
                            AppColors.accent,
                            0.25,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Mode Otomatis aktif',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.isDark
                                ? context.textPrimary
                                : AppColors.textOnPastel,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status.mode == ControlMode.auto
                      ? 'Dikendalikan sensor LDR. Pindah ke mode Manual dulu untuk menyalakan/memadamkan.'
                      : 'Kendalikan relay lampu secara langsung melalui ESP8266.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: disabled
                              ? null
                              : () async {
                                  if (status.mode == ControlMode.auto) {
                                    _showSnack(
                                      context,
                                      'Pindah ke mode Manual dulu',
                                    );
                                    return;
                                  }
                                  final ok = await provider.setLamp(LampState.on);
                                  if (!context.mounted) return;
                                  if (ok) {
                                    _showSnack(context, 'Lampu dinyalakan');
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: AppColors.textOnPastel,
                            disabledBackgroundColor: AppColors.withOpacityCompat(
                              AppColors.secondary,
                              0.35,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.lightbulb_rounded, size: 19),
                          label: const Text(
                            'Nyalakan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: disabled
                              ? null
                              : () async {
                                  if (status.mode == ControlMode.auto) {
                                    _showSnack(
                                      context,
                                      'Pindah ke mode Manual dulu',
                                    );
                                    return;
                                  }
                                  final ok =
                                      await provider.setLamp(LampState.off);
                                  if (!context.mounted) return;
                                  if (ok) {
                                    _showSnack(context, 'Lampu dipadamkan');
                                  }
                                },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: context.softNeutralSurface,
                            foregroundColor: context.textPrimary,
                            side: BorderSide(color: context.borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(
                            Icons.power_settings_new_rounded,
                            size: 19,
                          ),
                          label: const Text(
                            'Padamkan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Kartu 3: Kalibrasi ambang cahaya
          PjuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Kalibrasi ambang cahaya',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$displayedThreshold%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textOnPastel,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Lampu otomatis menyala saat persentase cahaya LDR berada di bawah atau sama dengan nilai ambang.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Slider(
                  value: displayedThreshold.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 100,
                  label: '$displayedThreshold%',
                  onChanged: disabled
                      ? null
                      : (val) => setState(() => _sliderDraft = val),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '0% (gelap)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '100% (terang)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 52,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: disabled
                        ? null
                        : [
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
                    onPressed: disabled
                        ? null
                        : () async {
                            final ok = await provider
                                .sendThresholdCalibration(displayedThreshold);
                            if (!context.mounted) return;
                            if (ok) {
                              setState(() => _sliderDraft = null);
                              _showSnack(
                                context,
                                'Ambang $displayedThreshold% diterapkan oleh Arduino',
                              );
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPastel,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text(
                      'Kirim konfigurasi ke Arduino',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Kartu 4: Status sinkronisasi round-trip
          SyncStatusCard(
            syncStatus: provider.syncStatus,
            onRetry: provider.lastFailedCommand != null
                ? () => provider.retryLastCommand()
                : null,
          ),
        ],
      ),
    );
  }
}

class _ModeChoiceButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final bool disabled;
  final VoidCallback onTap;

  const _ModeChoiceButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary : context.softNeutralSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.primary : context.borderColor,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 20,
                color:
                    isSelected ? AppColors.textOnPastel : context.textPrimary,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color:
                      isSelected ? AppColors.textOnPastel : context.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? AppColors.withOpacityCompat(AppColors.textOnPastel, 0.8)
                      : context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
