import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/services/ble_service.dart';
import '../../../theme/hbkg_style.dart';
import 'package:provider/provider.dart';

class BleConnectionCard extends StatefulWidget {
  final bool isCompact;

  const BleConnectionCard({super.key, this.isCompact = false});

  @override
  State<BleConnectionCard> createState() => _BleConnectionCardState();
}

class _BleConnectionCardState extends State<BleConnectionCard> {
  final BleService _bleService = BleService.instance;

  @override
  void initState() {
    super.initState();
    _bleService.addListener(_onBleChanged);
  }

  @override
  void dispose() {
    _bleService.removeListener(_onBleChanged);
    super.dispose();
  }

  void _onBleChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isScanning = _bleService.isScanning;
    final isConnected = _bleService.isConnected;
    final results = _bleService.scanResults;
    final appState = context.watch<AppState>();

    return Card(
      child: Padding(
        padding: EdgeInsets.all(widget.isCompact ? 12.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: isConnected
                      ? HbkgColors.greenLive.withValues(alpha: 0.2)
                      : (_bleService.isBluetoothOn
                          ? HbkgColors.blueSecondary.withValues(alpha: 0.15)
                          : Colors.grey.withValues(alpha: 0.2)),
                  child: Icon(
                    isConnected
                        ? Icons.bluetooth_connected
                        : (_bleService.isBluetoothOn ? Icons.bluetooth : Icons.bluetooth_disabled),
                    size: 18,
                    color: isConnected
                        ? HbkgColors.greenLive
                        : (_bleService.isBluetoothOn ? HbkgColors.blueSecondary : Colors.grey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bluetooth Low Energy (BLE) Discovery',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isConnected
                            ? 'Connected to ${_bleService.connectedDevice?.platformName ?? "Instrument"}'
                            : (_bleService.isBluetoothOn
                                ? 'Scan for nearby HBK 2255 / B&K 2245 sound level meters'
                                : 'Bluetooth is currently off or unsupported on host'),
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                ),
                // Action Buttons
                if (!_bleService.isBluetoothOn && _bleService.isSupported)
                  FilledButton.tonal(
                    onPressed: () => _bleService.turnOnBluetooth(),
                    child: const Text('Turn On', style: TextStyle(fontSize: 12)),
                  )
                else if (isConnected)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.link_off, size: 14),
                    label: const Text('Disconnect', style: TextStyle(fontSize: 11)),
                    onPressed: () => _bleService.disconnectDevice(),
                  )
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.blueSecondary,
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: isScanning
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : const Icon(Icons.search, size: 15),
                    label: Text(
                      isScanning ? 'Scanning...' : 'Scan BLE',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    onPressed: isScanning ? () => _bleService.stopScan() : () => _bleService.startScan(),
                  ),
              ],
            ),

            if (_bleService.statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 14, color: HbkgColors.blueSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _bleService.statusMessage!,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Connected Device Details & A-GPS Broadcast Section
            if (isConnected) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: HbkgColors.greenLive.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: HbkgColors.greenLive.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle, size: 16, color: HbkgColors.greenLive),
                        const SizedBox(width: 8),
                        Text(
                          'BLE LINK ACTIVE: ${_bleService.connectedDevice?.platformName ?? "SLM"}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Remote device ID: ${_bleService.connectedDevice?.remoteId.str ?? "---"}',
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          icon: _bleService.isTransmittingAgps
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.satellite_alt, size: 14),
                          label: const Text('Transmit A-GPS to SLM', style: TextStyle(fontSize: 11)),
                          onPressed: _bleService.isTransmittingAgps
                              ? null
                              : () async {
                                  final lat = appState.metadata.latitude ?? 6.927079;
                                  final lon = appState.metadata.longitude ?? 79.861244;
                                  await _bleService.transmitAgps(latitude: lat, longitude: lon);
                                },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            // Discovered Devices List
            if (!isConnected && results.isNotEmpty) ...[
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Discovered BLE Devices (${results.length})',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  if (isScanning)
                    const Text('Scanning...', style: TextStyle(fontSize: 11, color: HbkgColors.blueSecondary)),
                ],
              ),
              const SizedBox(height: 6),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length > 5 ? 5 : results.length,
                separatorBuilder: (context, index) => const Divider(height: 8),
                itemBuilder: (context, index) {
                  final result = results[index];
                  final name = result.device.platformName.isNotEmpty ? result.device.platformName : 'Unknown Peripheral';
                  final isHbk = name.contains('2255') || name.contains('2245') || name.contains('HBK') || name.contains('BK');

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: isHbk
                          ? HbkgColors.greenLive.withValues(alpha: 0.2)
                          : Colors.grey.withValues(alpha: 0.15),
                      child: Icon(
                        isHbk ? Icons.sensors : Icons.bluetooth,
                        size: 14,
                        color: isHbk ? HbkgColors.greenLive : Colors.grey,
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isHbk ? FontWeight.bold : FontWeight.normal,
                            color: isHbk ? (isDark ? Colors.white : Colors.black) : Colors.grey,
                          ),
                        ),
                        if (isHbk) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: HbkgColors.greenLive.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Text('SLM', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      'ID: ${result.device.remoteId.str} • RSSI: ${result.rssi} dBm',
                      style: const TextStyle(fontSize: 10),
                    ),
                    trailing: FilledButton(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _bleService.connectToDevice(result.device),
                      child: const Text('Connect', style: TextStyle(fontSize: 11)),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
