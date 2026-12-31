import 'package:flutter/material.dart';
import '../theme.dart';

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class SubPageScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const SubPageScaffold({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.text,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppText.mono,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }
}

class Air5Switch extends StatelessWidget {
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const Air5Switch({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? () => onChanged(!value) : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 27,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? AppColors.blueTrack : AppColors.switchOffTrack,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              color: value ? AppColors.blueBright : AppColors.switchOffThumb,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class PillBadge extends StatelessWidget {
  final String text;
  final Color? bg;
  final Color? fg;

  const PillBadge({
    super.key,
    required this.text,
    this.bg,
    this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg ?? const Color(0xFF24262C),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg ?? const Color(0xFFB4B6BC),
        ),
      ),
    );
  }
}

class BatteryPillIcon extends StatelessWidget {
  final int? percent;
  final bool charging;

  const BatteryPillIcon({
    super.key,
    required this.percent,
    this.charging = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = percent;
    final empty = pct == null;
    final low = !empty && pct <= 20 && !charging;
    final color = empty
        ? AppColors.mutedDim
        : (low ? AppColors.err : AppColors.blueBright);
    final fillFrac = empty ? 0.0 : (pct.clamp(0, 100) / 100.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 11,
          padding: const EdgeInsets.all(1.6),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 1.4),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fillFrac,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 2,
          height: 4.5,
          margin: const EdgeInsets.only(left: 1),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(1)),
          ),
        ),
      ],
    );
  }
}

class BatteryReadout extends StatelessWidget {
  final int? percent;
  final bool charging;
  final bool valueFirst;

  const BatteryReadout({
    super.key,
    required this.percent,
    this.charging = false,
    this.valueFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final txt = Text(
      percent == null ? '—' : '$percent%',
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFFE5E5EA),
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
    final icon = BatteryPillIcon(percent: percent, charging: charging);
    final bolt = charging
        ? const Padding(
            padding: EdgeInsets.only(left: 2),
            child: Icon(Icons.bolt_rounded, size: 13, color: AppColors.blueBright),
          )
        : const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: valueFirst
          ? [txt, bolt, const SizedBox(width: 6), icon]
          : [icon, const SizedBox(width: 6), txt, bolt],
    );
  }
}

class LrCircle extends StatelessWidget {
  final String label;
  final double size;

  const LrCircle(this.label, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFE5E5EA),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: size * 0.5,
          fontWeight: FontWeight.w800,
          color: Colors.black,
        ),
      ),
    );
  }
}

class ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool danger;
  final bool compact;

  const ActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.danger = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = primary
        ? AppColors.bluePrimary
        : (danger ? AppColors.errBg : AppColors.cardInner);
    final fg = primary
        ? AppColors.blueInk
        : (danger ? AppColors.errText : AppColors.text);

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.42 : 1.0,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: compact ? 7 : 11,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(compact ? 12 : 14),
            border: primary || danger ? null : Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppText.mono,
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class SettingToggleRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const SettingToggleRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.rowLabel),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.rowDesc),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Air5Switch(value: value, enabled: enabled, onChanged: onChanged),
      ],
    );
  }
}

class CardDivider extends StatelessWidget {
  const CardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Divider(height: 1, thickness: 1, color: AppColors.divider),
    );
  }
}

String fmtDuration(int minutes) {
  if (minutes <= 0) return '0m';
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return '${h}h ${m}m';
}

String fmtTimeMs(int? ms) {
  if (ms == null) return '—';
  final dt = DateTime.fromMillisecondsSinceEpoch(ms);
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${months[dt.month - 1]} ${dt.day}, $hh:$mm';
}
