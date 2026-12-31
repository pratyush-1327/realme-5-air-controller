import 'package:flutter/material.dart';
import '../../protocol/air5_constants.dart';
import '../../protocol/air5_models.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'eq_screen.dart';
import 'find_screen.dart';
import 'gestures_screen.dart';
import 'settings_screen.dart';
import 'sound_features_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatelessWidget {
  final Air5Controller ctrl;

  const HomeScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final b = ctrl.battery;
        final isAnc = ctrl.isConnected && ctrl.ancMode.isAnc;
        final isTrans = ctrl.isConnected && ctrl.ancMode == AncMode.transparency;
        final isOff = ctrl.isConnected && ctrl.ancMode == AncMode.off;

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 34),
              children: [
                _HeroHeader(ctrl: ctrl),
                if (!ctrl.isConnected &&
                    ctrl.linkDetail.isNotEmpty &&
                    ctrl.linkDetail != 'Not connected' &&
                    ctrl.linkDetail != 'Disconnected') ...[
                  const SizedBox(height: 12),
                  _NoticeBanner(
                    text: ctrl.linkDetail,
                    isError: ctrl.linkStatus == LinkStatus.error,
                    actionLabel: !ctrl.hasPermissions
                        ? 'Grant Bluetooth Permission'
                        : (!ctrl.bluetoothEnabled ? 'Open Bluetooth Settings' : null),
                    onAction: !ctrl.hasPermissions
                        ? ctrl.requestPermissionsAndConnect
                        : (!ctrl.bluetoothEnabled
                            ? () => ctrl.connect()
                            : null),
                  ),
                ],
                const SizedBox(height: 22),
                _EarbudsStage(ctrl: ctrl),
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 292),
                    padding: const EdgeInsets.fromLTRB(16, 10, 22, 10),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/buds/air5_case_blue.png',
                              width: 64,
                              height: 48,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 12),
                            const Text('Case', style: AppText.cardTitle),
                          ],
                        ),
                        BatteryReadout(
                          percent: b.caseLevel,
                          charging: b.chargingCase,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _NoiseControlCard(
                  ctrl: ctrl,
                  isAnc: isAnc,
                  isTrans: isTrans,
                  isOff: isOff,
                ),
                const SizedBox(height: 14),
                _TileGrid(ctrl: ctrl),
                const SizedBox(height: 22),
                Center(
                  child: Text(
                    b.updatedAtMs != null
                        ? 'Updated ${fmtTimeMs(b.updatedAtMs)}'
                        : 'realme Buds Air 5 · Local Bluetooth control',
                    style: const TextStyle(fontSize: 11, color: AppColors.mutedDim),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final Air5Controller ctrl;
  const _HeroHeader({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final pillLabel = switch (ctrl.linkStatus) {
      LinkStatus.connected => 'connected',
      LinkStatus.connecting => 'connecting...',
      _ => 'reconnect',
    };
    final pillBg = switch (ctrl.linkStatus) {
      LinkStatus.connected => AppColors.bluePillBg,
      LinkStatus.connecting => AppColors.warnBg,
      LinkStatus.error => AppColors.errBg,
      _ => const Color(0xFF1A2230),
    };
    final pillFg = switch (ctrl.linkStatus) {
      LinkStatus.connected => AppColors.bluePrimary,
      LinkStatus.connecting => AppColors.warnText,
      LinkStatus.error => AppColors.errText,
      _ => const Color(0xFFC5D5EE),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('realme', style: AppText.heroBrand),
          const SizedBox(height: 2),
          Text('Air 5', style: AppText.heroTitle),
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              GestureDetector(
                onTap: () {
                  if (ctrl.isConnected) {
                    ctrl.refreshLive();
                  } else if (ctrl.linkStatus == LinkStatus.connecting) {
                    ctrl.disconnect();
                  } else {
                    ctrl.connect();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: ctrl.isConnected
                          ? AppColors.bluePillBorder
                          : const Color(0x14FFFFFF),
                    ),
                  ),
                  child: Text(
                    pillLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: pillFg,
                    ),
                  ),
                ),
              ),
              if (ctrl.firmware != null)
                Text('FW ${ctrl.firmware}', style: AppText.monoMeta),
            ],
          ),
        ],
      ),
    );
  }
}

class _EarbudsStage extends StatelessWidget {
  final Air5Controller ctrl;
  const _EarbudsStage({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final b = ctrl.battery;
    return SizedBox(
      height: 214,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Transform.translate(
                offset: const Offset(0, 14),
                child: Image.asset(
                  'assets/buds/air5_left_blue.png',
                  height: 142,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 10),
              Transform.translate(
                offset: const Offset(0, -14),
                child: Image.asset(
                  'assets/buds/air5_right_blue.png',
                  height: 142,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
          Positioned(
            left: 4,
            bottom: 18,
            child: Column(
              children: [
                const LrCircle('L'),
                const SizedBox(height: 7),
                BatteryReadout(percent: b.left, charging: b.chargingLeft),
                if (ctrl.wearLeft != WearStatus.unknown) ...[
                  const SizedBox(height: 3),
                  Text(
                    ctrl.wearLeft.label,
                    style: const TextStyle(fontSize: 10, color: AppColors.mutedDim),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: 4,
            bottom: 18,
            child: Column(
              children: [
                const LrCircle('R'),
                const SizedBox(height: 7),
                BatteryReadout(
                  percent: b.right,
                  charging: b.chargingRight,
                  valueFirst: true,
                ),
                if (ctrl.wearRight != WearStatus.unknown) ...[
                  const SizedBox(height: 3),
                  Text(
                    ctrl.wearRight.label,
                    style: const TextStyle(fontSize: 10, color: AppColors.mutedDim),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoiseControlCard extends StatelessWidget {
  final Air5Controller ctrl;
  final bool isAnc;
  final bool isTrans;
  final bool isOff;

  const _NoiseControlCard({
    required this.ctrl,
    required this.isAnc,
    required this.isTrans,
    required this.isOff,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = ctrl.isConnected;
    final windOn = ctrl.features[Air5Constants.featWindNoise] ?? false;
    final voiceOn = ctrl.features[Air5Constants.featVoiceBoost] ?? false;

    return SectionCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Noise Control', style: AppText.cardTitle),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _NcCircleButton(
                  icon: Icons.noise_control_off_rounded,
                  label: 'Noise Cancel',
                  active: isAnc,
                  enabled: enabled,
                  onTap: () => ctrl.setAncMode(ctrl.lastAncLevel),
                ),
              ),
              Expanded(
                child: _NcCircleButton(
                  icon: Icons.person_rounded,
                  label: 'Normal',
                  active: isOff,
                  enabled: enabled,
                  onTap: () => ctrl.setAncMode(AncMode.off),
                ),
              ),
              Expanded(
                child: _NcCircleButton(
                  icon: Icons.hearing_rounded,
                  label: 'Transparent',
                  active: isTrans,
                  enabled: enabled,
                  onTap: () => ctrl.setAncMode(AncMode.transparency),
                ),
              ),
            ],
          ),
          if (isAnc || isTrans) ...[
            const SizedBox(height: 18),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 16),
          ],
          if (isAnc) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CANCELLATION LEVEL', style: AppText.sectionCaps),
                if (ctrl.ancMode == AncMode.ancSmart && ctrl.smartLevel != null)
                  PillBadge(
                    text: 'Active: ${ctrl.smartLevel!.label}',
                    bg: AppColors.bluePillBg,
                    fg: AppColors.bluePrimary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.cardDeep,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  AncMode.ancLight,
                  AncMode.ancModerate,
                  AncMode.ancDeep,
                  AncMode.ancSmart,
                ].map((m) {
                  final active = ctrl.ancMode == m;
                  return Expanded(
                    child: GestureDetector(
                      onTap: enabled ? () => ctrl.setAncMode(m) : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: active ? AppColors.bluePrimary : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          m.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppText.mono,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.blueInk : AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (isTrans) ...[
            SettingToggleRow(
              title: 'Enhance Voice',
              subtitle: voiceOn ? 'Enabled' : 'Makes voices clearer',
              value: voiceOn,
              enabled: enabled,
              onChanged: (v) => ctrl.setFeature(Air5Constants.featVoiceBoost, v),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 14),
          ],
          if (isAnc || isTrans)
            SettingToggleRow(
              title: 'Wind Noise Reduction',
              subtitle: windOn ? 'Enabled' : 'Softens wind around microphones',
              value: windOn,
              enabled: enabled,
              onChanged: (v) => ctrl.setFeature(Air5Constants.featWindNoise, v),
            ),
        ],
      ),
    );
  }
}

class _NcCircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  const _NcCircleButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: active ? AppColors.bluePrimary : AppColors.circleIdle,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 28,
                color: active ? AppColors.blueInk : Colors.white,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppText.mono,
                fontSize: 11,
                color: Color(0xFFE5E5EA),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  final Air5Controller ctrl;
  const _TileGrid({required this.ctrl});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final mappedCount = ctrl.gestures
        .where((g) => g.button == Air5Constants.buttonPrimary && g.func != 0)
        .length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _NavTile(
                title: 'EQ mode',
                subtitle: ctrl.currentEqLabel(),
                onTap: () => _open(context, EqScreen(ctrl: ctrl)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NavTile(
                title: 'Gesture\nControls',
                subtitle: mappedCount > 0 ? '$mappedCount mapped' : 'Configure',
                onTap: () => _open(context, GesturesScreen(ctrl: ctrl)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _NavTile(
                title: 'Find\nEarbuds',
                subtitle: (ctrl.hwRinging || ctrl.tonePlaying) ? 'Ringing' : 'Ring',
                warn: ctrl.hwRinging || ctrl.tonePlaying,
                onTap: () => _open(context, FindScreen(ctrl: ctrl)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NavTile(
                title: 'Sound &\nFeatures',
                subtitle: 'Bass ${ctrl.bassLevel > 0 ? '+${ctrl.bassLevel}' : '${ctrl.bassLevel}'}',
                onTap: () => _open(context, SoundFeaturesScreen(ctrl: ctrl)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _NavTile(
                title: 'Usage\nStats',
                subtitle: ctrl.usage.totalMinutes > 0
                    ? fmtDuration(ctrl.usage.totalMinutes)
                    : 'History',
                onTap: () => _open(context, StatsScreen(ctrl: ctrl)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NavTile(
                title: 'Settings',
                subtitle: ctrl.firmware != null ? 'FW ${ctrl.firmware}' : 'Preferences',
                onTap: () => _open(context, SettingsScreen(ctrl: ctrl)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool warn;
  final VoidCallback onTap;

  const _NavTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 132,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: AppText.mono,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
                height: 1.24,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppText.mono,
                      fontSize: 12,
                      color: warn ? AppColors.warn : AppColors.muted,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: warn ? AppColors.warn : AppColors.muted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final String text;
  final bool isError;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _NoticeBanner({
    required this.text,
    required this.isError,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isError ? const Color(0xFF1A1212) : const Color(0xFF1B1710),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isError ? const Color(0x59FF453A) : const Color(0x59F59E0B),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.2,
              color: isError ? AppColors.errText : AppColors.warnText,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 10),
          ActionButton(label: actionLabel!, primary: true, onTap: onAction),
        ],
      ],
    );
  }
}
