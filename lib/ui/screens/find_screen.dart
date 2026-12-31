import 'package:flutter/material.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FindScreen extends StatelessWidget {
  final Air5Controller ctrl;
  const FindScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        return SubPageScaffold(
          title: 'Find Earbuds',
          children: [
            // Hardware firmware ring (confirmed on Air 5: 0x0400)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('EARBUDS HARDWARE RING', style: AppText.sectionCaps),
                      const PillBadge(text: '0x0400'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Triggers the built-in locator beep directly inside both earbuds. Remove earbuds from your ears before ringing.',
                    style: AppText.rowDesc,
                  ),
                  const SizedBox(height: 14),
                  ActionButton(
                    label: ctrl.hwRinging ? 'Stop Hardware Ring' : 'Ring Both (Hardware)',
                    primary: !ctrl.hwRinging,
                    danger: ctrl.hwRinging,
                    onTap: ctrl.isConnected
                        ? () => ctrl.toggleHardwareRing(!ctrl.hwRinging)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Stereo A2DP locator tone (allows Left-only / Right-only isolation!)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('STEREO L/R AUDIO FINDER', style: AppText.sectionCaps),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardDeep,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _ModeChip(
                          label: 'Standard Chime',
                          active: ctrl.finderMode == 'chime',
                          onTap: () => ctrl.setFinderMode('chime'),
                        ),
                        _ModeChip(
                          label: 'High Pitch (Max)',
                          active: ctrl.finderMode == 'high_pitch',
                          onTap: () => ctrl.setFinderMode('high_pitch'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Plays over Bluetooth A2DP with true Left / Right isolation. Temporarily raises media volume to max and restores it on stop or after 30 s.',
                    style: AppText.rowDesc,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionButton(
                        label: 'Ring Both',
                        primary: true,
                        onTap: () => ctrl.startStereoTone('both'),
                      ),
                      ActionButton(
                        label: 'Ring Left',
                        onTap: () => ctrl.startStereoTone('left'),
                      ),
                      ActionButton(
                        label: 'Ring Right',
                        onTap: () => ctrl.startStereoTone('right'),
                      ),
                      if (ctrl.tonePlaying)
                        ActionButton(
                          label: 'Stop Ringing',
                          danger: true,
                          onTap: ctrl.stopStereoTone,
                        ),
                    ],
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

class _ModeChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.bluePrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppText.mono,
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.blueInk : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
