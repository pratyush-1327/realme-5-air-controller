import 'package:flutter/material.dart';
import '../../protocol/air5_constants.dart';
import '../../protocol/air5_models.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Combines Sound Effects & More features from the user's realme Link screenshots:
/// Dynamic Bass (-5..+5 discrete stepped slider), Volume enhancer, Game mode,
/// Earbud fit test, Auto play/pause, Auto-answer, and Find my phone.
class SoundFeaturesScreen extends StatelessWidget {
  final Air5Controller ctrl;
  const SoundFeaturesScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final bassOn = ctrl.features[Air5Constants.featDynamicBass] ?? true;
        final gameOn = ctrl.features[Air5Constants.featGameMode] ?? false;
        final wearOn = ctrl.features[Air5Constants.featWearDetect] ?? false;
        final autoAnsOn = ctrl.features[Air5Constants.featAutoAnswer] ?? false;
        final findPhoneOn = ctrl.features[Air5Constants.featFindPhone] ?? false;

        return SubPageScaffold(
          title: 'Sound & Features',
          children: [
            // Sound Effects card (matches Screenshot 1)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SOUND EFFECTS', style: AppText.sectionCaps),
                  const SizedBox(height: 14),
                  SettingToggleRow(
                    title: 'Dynamic bass',
                    subtitle: 'Adjust low-frequency impact (-5 to +5).',
                    value: bassOn,
                    enabled: ctrl.isConnected,
                    onChanged: (v) =>
                        ctrl.setFeature(Air5Constants.featDynamicBass, v),
                  ),
                  const SizedBox(height: 14),
                  _SteppedBassSlider(
                    value: ctrl.bassLevel,
                    enabled: ctrl.isConnected && bassOn,
                    onChanged: ctrl.setBassLevel,
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Volume enhancer',
                    subtitle: 'Further increase the volume of your audio device.',
                    value: ctrl.volumeEnhancer,
                    enabled: ctrl.isConnected,
                    onChanged: ctrl.setVolumeEnhancer,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Other card (matches Screenshot 1)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('OTHER', style: AppText.sectionCaps),
                  const SizedBox(height: 14),
                  SettingToggleRow(
                    title: 'Game mode',
                    subtitle:
                        'Reduced latency for seamlessly synchronised sound and visuals.',
                    value: gameOn,
                    enabled: ctrl.isConnected,
                    onChanged: (v) =>
                        ctrl.setFeature(Air5Constants.featGameMode, v),
                  ),
                  if (ctrl.canFitTest) ...[
                    const CardDivider(),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Earbud fit test', style: AppText.rowLabel),
                              SizedBox(height: 2),
                              Text(
                                'Check if your ear tips form a good seal.',
                                style: AppText.rowDesc,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ActionButton(
                          label: ctrl.fitTesting ? 'Testing...' : 'Start',
                          compact: true,
                          primary: !ctrl.fitTesting,
                          onTap: ctrl.isConnected
                              ? (ctrl.fitTesting
                                  ? ctrl.stopFitTest
                                  : ctrl.startFitTest)
                              : null,
                        ),
                      ],
                    ),
                    if (ctrl.fitLeft != FitResult.none ||
                        ctrl.fitRight != FitResult.none) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _FitChip(side: 'L', result: ctrl.fitLeft),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _FitChip(side: 'R', result: ctrl.fitRight),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // More card (matches Screenshot 3)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MORE', style: AppText.sectionCaps),
                  const SizedBox(height: 14),
                  SettingToggleRow(
                    title: 'Auto play/pause',
                    subtitle:
                        'Remove either earbud to pause audio. Wear it again to resume.',
                    value: wearOn,
                    enabled: ctrl.isConnected,
                    onChanged: (v) =>
                        ctrl.setFeature(Air5Constants.featWearDetect, v),
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Auto-answer',
                    subtitle:
                        'Take either earbud out of the case and wear it to answer calls.',
                    value: autoAnsOn,
                    enabled: ctrl.isConnected,
                    onChanged: (v) =>
                        ctrl.setFeature(Air5Constants.featAutoAnswer, v),
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Find my phone',
                    subtitle:
                        'Allows an earbud gesture to ring this phone when nearby.',
                    value: findPhoneOn,
                    enabled: ctrl.isConnected,
                    onChanged: (v) =>
                        ctrl.setFeature(Air5Constants.featFindPhone, v),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Stepped blue dot slider (-5 to +5) styled after the user's realme Link screenshot.
class _SteppedBassSlider extends StatelessWidget {
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const _SteppedBassSlider({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final frac = (value - (-5)) / 10.0;
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              void pick(double dx) {
                if (!enabled) return;
                final idx = ((dx / w) * 10).round().clamp(0, 10);
                onChanged(idx - 5);
              }

              return GestureDetector(
                onTapDown: (d) => pick(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                child: SizedBox(
                  height: 30,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Track background
                      Container(
                        height: 18,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFF282B34),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      // Active blue pill track
                      FractionallySizedBox(
                        widthFactor: frac.clamp(0.06, 1.0),
                        child: Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppColors.blueBright,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      // 11 step dots (-5..5)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(11, (i) {
                            final step = i - 5;
                            final isCurrent = step == value;
                            return Container(
                              width: isCurrent ? 14 : 4,
                              height: isCurrent ? 14 : 4,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? Colors.white
                                    : (step < value
                                        ? Colors.white.withValues(alpha: 0.7)
                                        : AppColors.mutedDim),
                                shape: BoxShape.circle,
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('-5', style: AppText.monoMeta),
              Text(
                value == 0 ? '0' : (value > 0 ? '+$value' : '$value'),
                style: const TextStyle(
                  fontFamily: AppText.mono,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.bluePrimary,
                ),
              ),
              Text('5', style: AppText.monoMeta),
            ],
          ),
        ],
      ),
    );
  }
}

class _FitChip extends StatelessWidget {
  final String side;
  final FitResult result;
  const _FitChip({required this.side, required this.result});

  @override
  Widget build(BuildContext context) {
    final good = result == FitResult.good;
    final avg = result == FitResult.average;
    final fg = good
        ? AppColors.bluePrimary
        : (avg ? AppColors.warnText : AppColors.errText);
    final bg = good
        ? AppColors.bluePillBg
        : (avg ? AppColors.warnBg : AppColors.errBg);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          LrCircle(side, size: 18),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              result.label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
