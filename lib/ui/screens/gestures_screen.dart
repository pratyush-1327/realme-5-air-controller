import 'package:flutter/material.dart';
import '../../protocol/air5_constants.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class GesturesScreen extends StatelessWidget {
  final Air5Controller ctrl;
  const GesturesScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final mask = ctrl.holdCycleMask;
        return SubPageScaffold(
          title: 'Gesture Controls',
          children: [
            _SideCard(ctrl: ctrl, dev: 1, badge: 'L', title: 'Left Earbud'),
            const SizedBox(height: 12),
            _SideCard(ctrl: ctrl, dev: 2, badge: 'R', title: 'Right Earbud'),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('NOISE CONTROL CYCLE', style: AppText.sectionCaps),
                      const PillBadge(text: 'Shared Hold'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose which modes Touch & Hold cycles through (at least 2 required).',
                    style: AppText.rowDesc,
                  ),
                  const SizedBox(height: 14),
                  _CycleRow(
                    label: 'Noise cancellation',
                    bit: Air5Constants.ancBitDeep,
                    mask: mask,
                    enabled: ctrl.isConnected,
                    onToggle: (next) => ctrl.setHoldCycleMask(next),
                  ),
                  const CardDivider(),
                  _CycleRow(
                    label: 'Off (Normal)',
                    bit: Air5Constants.ancBitOff,
                    mask: mask,
                    enabled: ctrl.isConnected,
                    onToggle: (next) => ctrl.setHoldCycleMask(next),
                  ),
                  const CardDivider(),
                  _CycleRow(
                    label: 'Transparency',
                    bit: Air5Constants.ancBitTransparency,
                    mask: mask,
                    enabled: ctrl.isConnected,
                    onToggle: (next) => ctrl.setHoldCycleMask(next),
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

class _SideCard extends StatelessWidget {
  final Air5Controller ctrl;
  final int dev;
  final String badge;
  final String title;

  const _SideCard({
    required this.ctrl,
    required this.dev,
    required this.badge,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LrCircle(badge, size: 22),
              const SizedBox(width: 9),
              Text(title, style: AppText.cardTitle),
            ],
          ),
          const SizedBox(height: 14),
          _GestureRow(
            label: 'Double tap',
            currentFn: ctrl.gestureFor(dev, Air5Constants.actDoubleTap, fallback: Air5Constants.fnPlayPause),
            options: Air5Constants.doubleTapOptions,
            enabled: ctrl.isConnected,
            onPicked: (fn) => ctrl.updateGesture(
              dev: dev,
              act: Air5Constants.actDoubleTap,
              fn: fn,
            ),
          ),
          const CardDivider(),
          _GestureRow(
            label: 'Triple tap',
            currentFn: ctrl.gestureFor(dev, Air5Constants.actTripleTap, fallback: Air5Constants.fnNextTrack),
            options: Air5Constants.tripleTapOptions,
            enabled: ctrl.isConnected,
            onPicked: (fn) => ctrl.updateGesture(
              dev: dev,
              act: Air5Constants.actTripleTap,
              fn: fn,
            ),
          ),
          const CardDivider(),
          _GestureRow(
            label: 'Touch & hold',
            currentFn: ctrl.gestureFor(dev, Air5Constants.actHold, fallback: Air5Constants.fnAncCycle),
            options: Air5Constants.holdOptions,
            enabled: ctrl.isConnected,
            onPicked: (fn) => ctrl.updateGesture(
              dev: dev,
              act: Air5Constants.actHold,
              fn: fn,
            ),
          ),
        ],
      ),
    );
  }
}

class _GestureRow extends StatelessWidget {
  final String label;
  final int currentFn;
  final List<GestureOption> options;
  final bool enabled;
  final ValueChanged<int> onPicked;

  const _GestureRow({
    required this.label,
    required this.currentFn,
    required this.options,
    required this.enabled,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context) {
    final currentLabel = options
            .where((o) => o.fn == currentFn)
            .map((o) => o.label)
            .firstOrNull ??
        Air5Constants.gestureFnLabel(currentFn);

    return GestureDetector(
      onTap: enabled ? () => _showPicker(context) : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppText.rowLabel)),
            Text(
              currentLabel,
              style: const TextStyle(
                fontFamily: AppText.mono,
                fontSize: 12.2,
                color: AppColors.bluePrimary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.cardTitle),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final selected = opt.fn == currentFn;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt.label,
                    style: TextStyle(
                      fontFamily: AppText.mono,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.bluePrimary : AppColors.text,
                    ),
                  ),
                  trailing: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? AppColors.blueBright : AppColors.muted,
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onPicked(opt.fn);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _CycleRow extends StatelessWidget {
  final String label;
  final int bit;
  final int mask;
  final bool enabled;
  final ValueChanged<int> onToggle;

  const _CycleRow({
    required this.label,
    required this.bit,
    required this.mask,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final on = (mask & bit) != 0;
    return SettingToggleRow(
      title: label,
      value: on,
      enabled: enabled,
      onChanged: (v) {
        final next = v ? (mask | bit) : (mask & ~bit);
        onToggle(next);
      },
    );
  }
}
