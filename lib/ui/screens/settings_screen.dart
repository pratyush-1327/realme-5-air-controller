import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../protocol/air5_constants.dart';
import '../../services/platform_bridges.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  final Air5Controller ctrl;
  const SettingsScreen({super.key, required this.ctrl});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _cmdCtrl = TextEditingController(text: '0x010C');
  final TextEditingController _payCtrl = TextEditingController(text: '01 01');

  @override
  void dispose() {
    _cmdCtrl.dispose();
    _payCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        return SubPageScaffold(
          title: 'Settings',
          children: [
            // Device details (matches Screenshot 4: Firmware + MAC address)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DEVICE DETAILS', style: AppText.sectionCaps),
                  const SizedBox(height: 12),
                  _InfoRow('Model', 'realme Buds Air 5 (Deepsea Blue)'),
                  const CardDivider(),
                  _InfoRow('Firmware', ctrl.firmware ?? '—'),
                  const CardDivider(),
                  _InfoRow('MAC address', ctrl.deviceAddress ?? '—'),
                  const CardDivider(),
                  _InfoRow('Product ID', ctrl.productId ?? '—'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Connection & App controls
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CONNECTION & APP', style: AppText.sectionCaps),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Control link', style: AppText.rowLabel),
                            Text(ctrl.linkDetail, style: AppText.rowDesc),
                          ],
                        ),
                      ),
                      ActionButton(
                        label: ctrl.isConnected ? 'Disconnect' : 'Connect',
                        compact: true,
                        onTap: ctrl.isConnected ? ctrl.disconnect : ctrl.connect,
                      ),
                    ],
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Auto-connect',
                    subtitle: 'Connect automatically when the app opens.',
                    value: ctrl.autoConnect,
                    onChanged: ctrl.setAutoConnect,
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Background service',
                    subtitle: 'Keeps ongoing status notification & quick ANC buttons.',
                    value: ctrl.backgroundService,
                    onChanged: ctrl.setBackgroundService,
                  ),
                  const CardDivider(),
                  SettingToggleRow(
                    title: 'Low battery alert',
                    subtitle: 'Notify at 20% and 10% for either earbud.',
                    value: ctrl.lowBatteryAlert,
                    onChanged: ctrl.setLowBatteryAlert,
                  ),
                  const CardDivider(),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Widget & Tile', style: AppText.rowLabel),
                            Text('2×2 battery widget or Quick Settings ANC tile.',
                                style: AppText.rowDesc),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ActionButton(
                        label: '+ Widget',
                        compact: true,
                        onTap: () async {
                          final msg = await SystemBridge.pinWidget();
                          if (msg != null) ctrl.onToast?.call(msg);
                        },
                      ),
                      const SizedBox(width: 6),
                      ActionButton(
                        label: '+ Tile',
                        compact: true,
                        onTap: () async {
                          final msg = await SystemBridge.requestTile();
                          if (msg != null) ctrl.onToast?.call(msg);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Paired Bluetooth device picker
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PAIRED BLUETOOTH DEVICE', style: AppText.sectionCaps),
                  const SizedBox(height: 10),
                  if (ctrl.pairedDevices.isEmpty)
                    const Text('No paired Bluetooth devices found.',
                        style: AppText.rowDesc)
                  else
                    DropdownButtonFormField<String>(
                      initialValue: ctrl.pairedDevices.any(
                              (d) => d.address == ctrl.preferredAddress)
                          ? ctrl.preferredAddress
                          : null,
                      dropdownColor: AppColors.cardInner,
                      decoration: InputDecoration(
                        hintText: 'Auto-detect realme Buds Air 5',
                        filled: true,
                        fillColor: AppColors.cardInner,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      items: ctrl.pairedDevices
                          .map((d) => DropdownMenuItem(
                                value: d.address,
                                child: Text(
                                  '${d.name} (${d.address})',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppText.mono,
                                    fontSize: 12,
                                  ),
                                ),
                              ))
                          .toList(),
                      onChanged: (addr) {
                        if (addr != null) ctrl.connect(addr);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Diagnostics toggle
            SectionCard(
              child: SettingToggleRow(
                title: 'Diagnostics',
                subtitle: 'Show active UUID, capability bitmap, raw command sender & hex trace.',
                value: ctrl.showDiagnostics,
                onChanged: ctrl.setShowDiagnostics,
              ),
            ),

            if (ctrl.showDiagnostics) ...[
              const SizedBox(height: 12),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CHANNEL & HARDWARE', style: AppText.sectionCaps),
                    const SizedBox(height: 10),
                    _InfoRow('Active UUID', ctrl.activeUuid ?? '—'),
                    const SizedBox(height: 6),
                    _InfoRow('Color ID (0x010B)', ctrl.colorRaw ?? '—'),
                    const SizedBox(height: 6),
                    _InfoRow('Bitmap (0x8100)', ctrl.bitmap?.rawHex ?? '—'),
                    const CardDivider(),
                    Text('CAPABILITIES', style: AppText.sectionCaps),
                    const SizedBox(height: 8),
                    _CapRow('Custom EQ (0x0418)', ctrl.bitmap?.supports(Air5Constants.cmdSaveCustomEq)),
                    _CapRow('Dynamic Bass (0x041B)', ctrl.bitmap?.supports(Air5Constants.cmdSetBassLevel)),
                    _CapRow('Volume Enhancer (0x0407)', ctrl.bitmap?.supports(Air5Constants.cmdSetVolumeEnhancer)),
                    _CapRow('Fit Test (0x0405)', ctrl.bitmap?.supports(Air5Constants.cmdFitTest)),
                    _CapRow('Find Buds (0x0400)', ctrl.bitmap?.supports(Air5Constants.cmdFindBuds)),
                    _CapRow('Gestures (0x0401)', ctrl.bitmap?.supports(Air5Constants.cmdSetGesture)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('RAW COMMAND TESTER', style: AppText.sectionCaps),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: _cmdCtrl,
                            style: const TextStyle(fontFamily: AppText.mono, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: '0x010C',
                              filled: true,
                              fillColor: AppColors.cardInner,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _payCtrl,
                            style: const TextStyle(fontFamily: AppText.mono, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: '01 01 (hex)',
                              filled: true,
                              fillColor: AppColors.cardInner,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ActionButton(
                          label: 'Send',
                          primary: true,
                          compact: true,
                          onTap: () => ctrl.sendRaw(_cmdCtrl.text, _payCtrl.text),
                        ),
                      ],
                    ),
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
                        Text('TX / RX TRACE', style: AppText.sectionCaps),
                        Row(
                          children: [
                            ActionButton(
                              label: 'Copy',
                              compact: true,
                              onTap: () {
                                final text =
                                    ctrl.trace.map((e) => e.format()).join('\n');
                                Clipboard.setData(ClipboardData(text: text));
                                ctrl.onToast?.call('Trace copied');
                              },
                            ),
                            const SizedBox(width: 6),
                            ActionButton(
                              label: 'Clear',
                              compact: true,
                              onTap: ctrl.clearTrace,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 240),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0A0D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SingleChildScrollView(
                        reverse: true,
                        child: SelectableText(
                          ctrl.trace.isEmpty
                              ? 'No packets yet.'
                              : ctrl.trace.map((e) => e.format()).join('\n'),
                          style: const TextStyle(
                            fontFamily: AppText.mono,
                            fontSize: 10.5,
                            color: Color(0xFFD4D4D8),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.rowLabel),
        const SizedBox(width: 12),
        Flexible(
          child: SelectableText(
            value,
            textAlign: TextAlign.right,
            style: AppText.monoMeta,
          ),
        ),
      ],
    );
  }
}

class _CapRow extends StatelessWidget {
  final String label;
  final bool? supported;
  const _CapRow(this.label, this.supported);

  @override
  Widget build(BuildContext context) {
    final s = supported;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.2, color: AppColors.text)),
          PillBadge(
            text: s == null ? 'Pending' : (s ? 'OK' : 'No'),
            bg: s == true ? AppColors.bluePillBg : (s == false ? AppColors.errBg : null),
            fg: s == true ? AppColors.bluePrimary : (s == false ? AppColors.errText : null),
          ),
        ],
      ),
    );
  }
}
