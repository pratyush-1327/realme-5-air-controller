import 'package:flutter/material.dart';
import '../../protocol/air5_constants.dart';
import '../../protocol/air5_models.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class EqScreen extends StatefulWidget {
  final Air5Controller ctrl;
  const EqScreen({super.key, required this.ctrl});

  @override
  State<EqScreen> createState() => _EqScreenState();
}

class _EqScreenState extends State<EqScreen> {
  int _tab = 0; // 0 = Earbuds 6-Band (realme Link style!), 1 = Phone Pro EQ 10-Band
  CustomEqPreset? _editing;
  final TextEditingController _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _openEditor(CustomEqPreset preset) {
    setState(() {
      _editing = preset.copyWith(gains: List<int>.from(preset.gains));
      _nameCtrl.text = preset.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        return SubPageScaffold(
          title: 'EQ mode',
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _TabBtn(
                    label: 'Earbuds · 6-Band',
                    active: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  _TabBtn(
                    label: 'Pro EQ · 10-Band',
                    active: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_tab == 0) _buildBudsTab(ctrl) else _buildProTab(ctrl),
          ],
        );
      },
    );
  }

  Widget _buildBudsTab(Air5Controller ctrl) {
    return Column(
      children: [
        // Exact 4 realme Link presets (Serenade, Original sound, Clear Bass, Deep Bass)
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('SOUND EFFECTS', style: AppText.sectionCaps),
                  const PillBadge(text: 'On Earbuds'),
                ],
              ),
              const SizedBox(height: 12),
              ...Air5Constants.builtInEqPresets.map((p) {
                final active = ctrl.currentEqId == p.id;
                final icon = switch (p.id) {
                  2 => Icons.mic_rounded,
                  0 => Icons.tune_rounded,
                  _ => Icons.speaker_rounded,
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: ctrl.isConnected ? () => ctrl.selectBuiltInEq(p.id) : null,
                    child: Opacity(
                      opacity: ctrl.isConnected ? 1.0 : 0.45,
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: active ? AppColors.bluePrimary : AppColors.cardInner,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: active ? AppColors.bluePrimary : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.blueInk.withValues(alpha: 0.14)
                                    : const Color(0xFF2B2E36),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                icon,
                                size: 20,
                                color: active ? AppColors.blueInk : AppColors.text,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: TextStyle(
                                      fontFamily: AppText.mono,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: active ? AppColors.blueInk : AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    p.desc,
                                    style: TextStyle(
                                      fontSize: 11.4,
                                      color: active
                                          ? AppColors.blueInk.withValues(alpha: 0.72)
                                          : AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              active
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 20,
                              color: active ? AppColors.blueInk : AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Custom 6-band Equalizer (matches realme Link screenshot!)
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('CUSTOM EQUALIZER (MAX 3)', style: AppText.sectionCaps),
                  if (ctrl.customEqs.length < Air5Constants.eqMaxCustomSlots)
                    ActionButton(
                      label: '+ New',
                      compact: true,
                      onTap: ctrl.isConnected
                          ? () => _openEditor(
                                CustomEqPreset(
                                  id: 0,
                                  name: 'Custom${ctrl.customEqs.length + 1}',
                                  gains: [0, 0, 0, 0, 0, 0],
                                ),
                              )
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (ctrl.customEqs.isEmpty)
                const Text(
                  'No custom profiles saved on earbuds yet.',
                  style: AppText.rowDesc,
                )
              else
                ...ctrl.customEqs.map((c) {
                  final active = ctrl.currentEqId == c.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppColors.cardInner,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? AppColors.blueBright : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: ctrl.isConnected
                                ? () => ctrl.saveCustomEq(Air5Constants.eqActionSave, c)
                                : null,
                            child: Icon(
                              active
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: active ? AppColors.blueBright : AppColors.muted,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: ctrl.isConnected
                                  ? () => ctrl.saveCustomEq(Air5Constants.eqActionSave, c)
                                  : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name, style: AppText.rowLabel),
                                  Text(
                                    c.gains
                                        .map((g) => g > 0 ? '+$g' : '$g')
                                        .join('  '),
                                    style: AppText.monoMeta,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ActionButton(
                            label: 'Edit',
                            compact: true,
                            onTap: ctrl.isConnected ? () => _openEditor(c) : null,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              if (_editing != null) ...[
                const CardDivider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('CURVE EDITOR', style: AppText.sectionCaps),
                    GestureDetector(
                      onTap: () => setState(() {
                        _editing = _editing!.copyWith(gains: [0, 0, 0, 0, 0, 0]);
                      }),
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          fontFamily: AppText.mono,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.blueBright,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameCtrl,
                  maxLength: 20,
                  style: const TextStyle(fontFamily: AppText.mono, fontSize: 13),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Profile name',
                    filled: true,
                    fillColor: AppColors.cardInner,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 14),
                _InteractiveEqCurve(
                  gains: _editing!.gains,
                  onBandChanged: (idx, val) {
                    setState(() {
                      _editing!.gains[idx] = val;
                    });
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionButton(
                      label: 'Save & Apply',
                      primary: true,
                      compact: true,
                      onTap: () async {
                        final p = _editing!.copyWith(name: _nameCtrl.text.trim());
                        final act = p.id == 0
                            ? Air5Constants.eqActionCreate
                            : Air5Constants.eqActionSave;
                        await ctrl.saveCustomEq(act, p);
                        setState(() => _editing = null);
                      },
                    ),
                    if (_editing!.id != 0)
                      ActionButton(
                        label: 'Delete',
                        danger: true,
                        compact: true,
                        onTap: () async {
                          await ctrl.saveCustomEq(
                            Air5Constants.eqActionDelete,
                            _editing!,
                          );
                          setState(() => _editing = null);
                        },
                      ),
                    ActionButton(
                      label: 'Cancel',
                      compact: true,
                      onTap: () => setState(() => _editing = null),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Curated Air 5 curves
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('CURATED AIR 5 CURVES', style: AppText.sectionCaps),
                  const PillBadge(text: '1-Tap'),
                ],
              ),
              const SizedBox(height: 12),
              ...Air5Constants.communityEqCurves.map((cc) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.cardInner,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(cc.name, style: AppText.rowLabel),
                              PillBadge(text: cc.tag),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(cc.desc, style: AppText.rowDesc),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                cc.gains
                                    .map((g) => g > 0 ? '+$g' : '$g')
                                    .join('  '),
                                style: AppText.monoMeta,
                              ),
                              ActionButton(
                                label: 'Load',
                                compact: true,
                                onTap: ctrl.isConnected
                                    ? () {
                                        final reuseId = ctrl.customEqs.length >= 3
                                            ? ctrl.customEqs.first.id
                                            : 0;
                                        _openEditor(CustomEqPreset(
                                          id: reuseId,
                                          name: cc.name,
                                          gains: List<int>.from(cc.gains),
                                        ));
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProTab(Air5Controller ctrl) {
    final pe = ctrl.proEqState;
    final enabled = pe['enabled'] == true;
    final active = pe['active'] == true;
    final preamp = ((pe['preampDb'] as num?) ?? -3.0).toDouble();
    final peakDb = ((pe['peakDb'] as num?) ?? 0.0).toDouble();
    final headroomOk = pe['headroomOk'] != false;
    final gains = (pe['gains'] as List?)?.map((e) => (e as num).toDouble()).toList() ??
        List<double>.filled(10, 0.0);
    final labels = (pe['labels'] as List?)?.cast<String>() ??
        ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];
    final presets = (pe['presets'] as List?)?.cast<Map>() ?? [];
    final presetId = pe['presetId'] as String? ?? 'air5_fix';

    return Column(
      children: [
        SectionCard(
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Phone-Side Pro EQ', style: AppText.rowLabel),
                    SizedBox(height: 2),
                    Text('10-band DSP with preamp & limiter', style: AppText.rowDesc),
                  ],
                ),
              ),
              PillBadge(
                text: active ? 'Active' : (enabled ? 'Standby' : 'Off'),
                bg: active
                    ? AppColors.bluePillBg
                    : (enabled ? AppColors.warnBg : const Color(0xFF24262C)),
                fg: active
                    ? AppColors.bluePrimary
                    : (enabled ? AppColors.warnText : AppColors.muted),
              ),
              const SizedBox(width: 10),
              Air5Switch(value: enabled, onChanged: ctrl.setProEqEnabled),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('10-BAND EQUALIZER', style: AppText.sectionCaps),
                  Row(
                    children: [
                      ActionButton(
                        label: 'Auto',
                        compact: true,
                        onTap: ctrl.proEqAutoPreamp,
                      ),
                      const SizedBox(width: 6),
                      ActionButton(
                        label: 'Flat',
                        compact: true,
                        onTap: () => ctrl.applyProEqPreset('flat'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                decoration: BoxDecoration(
                  color: AppColors.cardDeep,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PREAMP', style: AppText.sectionCaps),
                        Text(
                          '${preamp > 0 ? '+' : ''}${preamp.toStringAsFixed(1)} dB',
                          style: const TextStyle(
                            fontFamily: AppText.mono,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        PillBadge(
                          text: 'Peak ${peakDb.toStringAsFixed(1)} dB',
                          bg: headroomOk ? AppColors.bluePillBg : AppColors.warnBg,
                          fg: headroomOk ? AppColors.bluePrimary : AppColors.warnText,
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.blueBright,
                        inactiveTrackColor: AppColors.circleIdle,
                        thumbColor: AppColors.bluePrimary,
                      ),
                      child: Slider(
                        min: -12,
                        max: 6,
                        divisions: 36,
                        value: preamp.clamp(-12, 6),
                        onChanged: ctrl.setProEqPreamp,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardDeep,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: List.generate(labels.length, (i) {
                    final g = gains[i];
                    return Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${g > 0 ? '+' : ''}${g.round()}',
                            style: const TextStyle(
                              fontFamily: AppText.mono,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(
                            height: 132,
                            child: RotatedBox(
                              quarterTurns: -1,
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  activeTrackColor: AppColors.blueBright,
                                  inactiveTrackColor: AppColors.circleIdle,
                                  thumbColor: AppColors.bluePrimary,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6,
                                  ),
                                  overlayShape: SliderComponentShape.noOverlay,
                                ),
                                child: Slider(
                                  min: -12,
                                  max: 12,
                                  divisions: 48,
                                  value: g.clamp(-12, 12),
                                  onChanged: (v) => ctrl.setProEqBand(i, v),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            labels[i],
                            style: const TextStyle(
                              fontFamily: AppText.mono,
                              fontSize: 9,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PRO PRESETS', style: AppText.sectionCaps),
              const SizedBox(height: 12),
              ...presets.map((p) {
                final id = p['id'] as String? ?? '';
                final activeP = id == presetId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => ctrl.applyProEqPreset(id),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: activeP ? AppColors.bluePrimary : AppColors.cardInner,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                p['name'] as String? ?? '',
                                style: TextStyle(
                                  fontFamily: AppText.mono,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: activeP ? AppColors.blueInk : AppColors.text,
                                ),
                              ),
                              PillBadge(
                                text: p['tag'] as String? ?? '',
                                bg: activeP
                                    ? AppColors.blueInk.withValues(alpha: 0.14)
                                    : null,
                                fg: activeP ? AppColors.blueInk : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            p['desc'] as String? ?? '',
                            style: TextStyle(
                              fontSize: 11.6,
                              color: activeP
                                  ? AppColors.blueInk.withValues(alpha: 0.72)
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DSP OPTIONS', style: AppText.sectionCaps),
              const SizedBox(height: 12),
              SettingToggleRow(
                title: 'Global Mode',
                subtitle: 'Process all apps (YouTube, Spotify, etc.).',
                value: pe['globalMode'] != false,
                onChanged: (v) => ctrl.setProEqOption('global', v),
              ),
              const CardDivider(),
              SettingToggleRow(
                title: 'Anti-Clip Limiter',
                subtitle: 'Smoothly catches peaks above -1 dB.',
                value: pe['limiter'] != false,
                onChanged: (v) => ctrl.setProEqOption('limiter', v),
              ),
              const CardDivider(),
              SettingToggleRow(
                title: 'Only When Air 5 Connected',
                subtitle: 'Auto-disables on disconnect so phone speakers stay untouched.',
                value: pe['onlyConnected'] != false,
                onChanged: (v) => ctrl.setProEqOption('only_connected', v),
              ),
              const CardDivider(),
              SettingToggleRow(
                title: 'Auto-Flatten Earbuds EQ',
                subtitle: 'Keeps earbuds on Original sound while Pro EQ runs.',
                value: pe['autoFlatten'] != false,
                onChanged: (v) => ctrl.setProEqOption('auto_flatten', v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.bluePrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppText.mono,
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.blueInk : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive realme-Link-style 6-band EQ curve editor with smooth blue fill.
class _InteractiveEqCurve extends StatelessWidget {
  final List<int> gains;
  final void Function(int index, int db) onBandChanged;

  const _InteractiveEqCurve({
    required this.gains,
    required this.onBandChanged,
  });

  void _handleTouch(Offset local, Size size) {
    const padLeft = 36.0;
    const padRight = 14.0;
    const padTop = 16.0;
    const padBottom = 34.0;
    final graphW = size.width - padLeft - padRight;
    final graphH = size.height - padTop - padBottom;
    if (graphW <= 0 || graphH <= 0) return;

    final relX = ((local.dx - padLeft) / graphW).clamp(0.0, 1.0);
    final idx = (relX * (gains.length - 1)).round().clamp(0, gains.length - 1);
    final relY = ((local.dy - padTop) / graphH).clamp(0.0, 1.0);
    final db = (6 - relY * 12).round().clamp(-6, 6);
    onBandChanged(idx, db);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 196,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardDeep,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onTapDown: (d) => _handleTouch(d.localPosition, size),
            onPanUpdate: (d) => _handleTouch(d.localPosition, size),
            child: CustomPaint(
              size: size,
              painter: _EqCurvePainter(gains),
            ),
          );
        },
      ),
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  final List<int> gains;
  _EqCurvePainter(this.gains);

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 36.0;
    const padRight = 14.0;
    const padTop = 16.0;
    const padBottom = 34.0;
    final gw = size.width - padLeft - padRight;
    final gh = size.height - padTop - padBottom;
    final bottomY = padTop + gh;

    final gridPaint = Paint()
      ..color = const Color(0x1FFFFFFF)
      ..strokeWidth = 1;
    final zeroPaint = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 1;

    // Horizontal axis labels (+6dB / 0dB / -6dB)
    void drawLabel(String text, Offset pos, Color color, {TextAlign align = TextAlign.left}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: AppText.mono, fontSize: 9.5, color: color),
        ),
        textDirection: TextDirection.ltr,
        textAlign: align,
      )..layout();
      tp.paint(canvas, pos);
    }

    drawLabel('+6', Offset(8, padTop - 6), AppColors.mutedDim);
    drawLabel('0', Offset(12, padTop + gh / 2 - 6), AppColors.muted);
    drawLabel('-6', Offset(8, bottomY - 6), AppColors.mutedDim);
    canvas.drawLine(Offset(padLeft, padTop + gh / 2), Offset(padLeft + gw, padTop + gh / 2), zeroPaint);

    // Points
    final pts = <Offset>[];
    for (var i = 0; i < gains.length; i++) {
      final x = padLeft + gw * (i / (gains.length - 1));
      final y = padTop + gh * ((6 - gains[i]) / 12.0);
      pts.add(Offset(x, y));
      canvas.drawLine(Offset(x, padTop), Offset(x, bottomY), gridPaint);
      drawLabel(
        Air5Constants.eqBandLabels[i],
        Offset(x - 10, bottomY + 10),
        AppColors.muted,
      );
    }

    // Smooth curve path
    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    // Gradient fill under curve
    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, bottomY)
      ..lineTo(pts.first.dx, bottomY)
      ..close();
    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x664C8DF6), Color(0x054C8DF6)],
      ).createShader(Rect.fromLTWH(padLeft, padTop, gw, gh));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = AppColors.blueBright
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;
    canvas.drawPath(linePath, strokePaint);

    // Interactive nodes
    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], 6.5, Paint()..color = AppColors.blueBright);
      canvas.drawCircle(pts[i], 3.8, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) => true;
}
