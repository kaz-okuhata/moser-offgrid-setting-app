import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../domain/models/moser_protocol.dart';
import '../../domain/models/watch_models.dart';

/// Native iOS (CoreBluetooth) & Android (BluetoothGatt) driver for Moser Off-Grid.
class MoserBleService {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _rtcChar;
  BluetoothCharacteristic? _cityChar;
  BluetoothCharacteristic? _alarmChar;
  BluetoothCharacteristic? _handshakeChar;
  BluetoothCharacteristic? _infoChar;
  BluetoothCharacteristic? _batteryChar;
  final Map<String, BluetoothCharacteristic> _deviceInfoChars = {};
  bool _authed = false;

  bool get isConnected => _device != null && _device!.isConnected && _authed;
  String get deviceName => _device?.platformName.isNotEmpty == true
      ? _device!.platformName
      : 'MOSER';

  static const int moserManufacturerId = 0x61C2;

  /// Wait until iOS/Android Bluetooth adapter is ON, check already-connected system devices,
  /// then scan by name ("MOSER"), manufacturer ID (0x61C2), or Moser service UUID.
  Future<List<BluetoothDevice>> findMoserWatches({
    Duration timeout = const Duration(seconds: 7),
  }) async {
    // 1. Wait for Bluetooth adapter to finish initializing (crucial on first iOS permission grant)
    try {
      await FlutterBluePlus.adapterState
          .firstWhere((s) => s == BluetoothAdapterState.on)
          .timeout(const Duration(seconds: 4));
    } catch (_) {}

    final found = <String, BluetoothDevice>{};

    // 2. Check devices already connected to iOS/Android exposing the Moser GATT service
    try {
      final sysDevices = await FlutterBluePlus.systemDevices([
        Guid(MoserProtocol.serviceUuid),
      ]);
      for (final d in sysDevices) {
        found[d.remoteId.str] = d;
      }
    } catch (_) {}

    if (found.isNotEmpty) {
      return found.values.toList();
    }

    // 3. Active BLE scan matching name, manufacturer ID 0x61C2, or Moser service UUID
    final earlyStop = Completer<void>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = (r.device.platformName.isNotEmpty
                ? r.device.platformName
                : r.advertisementData.advName)
            .toUpperCase();
        final hasMfg = r.advertisementData.manufacturerData.containsKey(moserManufacturerId);
        final hasSvc = r.advertisementData.serviceUuids
            .any((u) => u.str.toLowerCase() == MoserProtocol.serviceUuid);
        if (name.contains('MOSER') || hasMfg || hasSvc) {
          found[r.device.remoteId.str] = r.device;
          if (!earlyStop.isCompleted) {
            Future<void>.delayed(const Duration(milliseconds: 1200), () {
              if (!earlyStop.isCompleted) earlyStop.complete();
            });
          }
        }
      }
    });
    try {
      await FlutterBluePlus.startScan(timeout: timeout);
      await Future.any([
        earlyStop.future,
        Future<void>.delayed(timeout),
      ]);
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }
    return found.values.toList();
  }

  /// Connect to [device], discover characteristics sequentially, and run 0xBD handshake.
  Future<void> connectAndAuth({
    required BluetoothDevice device,
    required int userId,
    required void Function(int stepIndex) onStep,
    required String handshakeTimeoutMsg,
    required String Function(String code, int uid) authErrBuilder,
  }) async {
    _device = device;
    if (!device.isConnected) {
      onStep(2);
      await device.connect(timeout: const Duration(seconds: 12), autoConnect: false);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      _authed = false;
    }

    if (_handshakeChar == null || _rtcChar == null || _infoChar == null || _alarmChar == null || _cityChar == null) {
      onStep(3);
      final services = await device.discoverServices();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      onStep(4);
      _bindCharacteristics(services);
      _authed = false;
    }

    if (!_authed) {
      onStep(5);
      await _handshake(
        userId: userId,
        timeoutMsg: handshakeTimeoutMsg,
        authErrBuilder: authErrBuilder,
      );
      _authed = true;
    }
  }

  void _bindCharacteristics(List<BluetoothService> services) {
    _rtcChar = null;
    _cityChar = null;
    _alarmChar = null;
    _handshakeChar = null;
    _infoChar = null;
    _batteryChar = null;

    for (final svc in services) {
      final su = svc.uuid.str.toLowerCase();
      if (su == MoserProtocol.serviceUuid) {
        for (final ch in svc.characteristics) {
          switch (ch.uuid.str.toLowerCase()) {
            case MoserProtocol.rtcCharUuid:
              _rtcChar = ch;
            case MoserProtocol.cityCharUuid:
              _cityChar = ch;
            case MoserProtocol.alarmCharUuid:
              _alarmChar = ch;
            case MoserProtocol.handshakeCharUuid:
              _handshakeChar = ch;
            case MoserProtocol.infoCharUuid:
              _infoChar = ch;
          }
        }
      } else if (su == MoserProtocol.batteryServiceUuid || su == '180f') {
        for (final ch in svc.characteristics) {
          final cu = ch.uuid.str.toLowerCase();
          if (cu == MoserProtocol.batteryCharUuid || cu == '2a19') {
            _batteryChar = ch;
          }
        }
      } else if (su == MoserProtocol.deviceInfoServiceUuid || su == '180a') {
        _deviceInfoChars.clear();
        for (final ch in svc.characteristics) {
          final cu = ch.uuid.str.toLowerCase();
          if (cu == MoserProtocol.manufacturerCharUuid || cu == '2a29') {
            _deviceInfoChars['manufacturer'] = ch;
          } else if (cu == MoserProtocol.modelCharUuid || cu == '2a24') {
            _deviceInfoChars['model'] = ch;
          } else if (cu == MoserProtocol.serialCharUuid || cu == '2a25') {
            _deviceInfoChars['serial'] = ch;
          } else if (cu == MoserProtocol.firmwareCharUuid || cu == '2a26') {
            _deviceInfoChars['firmware'] = ch;
          } else if (cu == MoserProtocol.hardwareCharUuid || cu == '2a27') {
            _deviceInfoChars['hardware'] = ch;
          } else if (cu == MoserProtocol.softwareCharUuid || cu == '2a28') {
            _deviceInfoChars['software'] = ch;
          }
        }
      }
    }

    if (_handshakeChar == null || _alarmChar == null || _cityChar == null || _rtcChar == null || _infoChar == null) {
      throw StateError('Moser GATT service characteristics not found');
    }
  }

  Future<void> _handshake({
    required int userId,
    required String timeoutMsg,
    required String Function(String code, int uid) authErrBuilder,
  }) async {
    final ch = _handshakeChar!;
    await ch.setNotifyValue(true);
    final completer = Completer<String>();
    final sub = ch.onValueReceived.listen((val) {
      if (!completer.isCompleted && val.isNotEmpty) {
        completer.complete(MoserProtocol.toHex(val));
      }
    });
    try {
      await ch.write(MoserProtocol.buildHandshakePayload(userId), withoutResponse: false);
      final code = await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException(timeoutMsg),
      );
      if (code != 'aa') {
        throw StateError(authErrBuilder(code, userId));
      }
    } finally {
      await sub.cancel();
      try {
        await ch.setNotifyValue(false);
      } catch (_) {}
    }
  }

  Future<int?> readBattery() async {
    if (_batteryChar == null) return null;
    try {
      final val = await _batteryChar!.read();
      return val.isNotEmpty ? val.first : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _readUtf8Char(String key) async {
    final ch = _deviceInfoChars[key];
    if (ch == null) return null;
    try {
      final bytes = await ch.read();
      final cleaned = bytes.where((b) => b != 0).toList();
      if (cleaned.isEmpty) return null;
      return utf8.decode(cleaned, allowMalformed: true).trim();
    } catch (_) {
      return null;
    }
  }

  Future<WatchDeviceInfo?> readDeviceInfo() async {
    if (_deviceInfoChars.isEmpty) return null;
    final manufacturer = await _readUtf8Char('manufacturer');
    final model = await _readUtf8Char('model');
    final firmware = await _readUtf8Char('firmware');
    final hardware = await _readUtf8Char('hardware');
    final software = await _readUtf8Char('software');
    final serial = await _readUtf8Char('serial');
    final info = WatchDeviceInfo(
      manufacturer: manufacturer,
      model: model,
      firmware: firmware,
      hardware: hardware,
      software: software,
      serial: serial,
    );
    return info.isEmpty ? null : info;
  }

  Future<WatchStatus> readWatchStatus() async {
    DateTime? watchUtc;
    int? rtcReadAtMs;
    try {
      await _infoChar!.write([0x20], withoutResponse: false);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final raw20 = await _infoChar!.read();
      rtcReadAtMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      watchUtc = MoserProtocol.parseRtcResponse(raw20);
    } catch (_) {}

    bool? is24h;
    bool? isDst;
    GmtCity? activeCity;
    try {
      await _infoChar!.write([0x21], withoutResponse: false);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final parsed = MoserProtocol.parseSettingsResponse(await _infoChar!.read());
      is24h = parsed.timeFormat24h;
      isDst = parsed.dstEnabled;
      activeCity = parsed.activeCity;
    } catch (_) {}

    List<GmtCity> cities = const [];
    try {
      await _cityChar!.write([0x05], withoutResponse: false);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      cities = MoserProtocol.parseCitiesResponse(await _cityChar!.read());
    } catch (_) {}

    final homeCity = cities.isNotEmpty ? cities.first : null;
    final drift = (watchUtc != null && rtcReadAtMs != null)
        ? (watchUtc.millisecondsSinceEpoch ~/ 1000) - (rtcReadAtMs ~/ 1000)
        : null;

    return WatchStatus(
      watchUtc: watchUtc,
      activeCity: activeCity,
      homeCity: homeCity,
      cities: cities,
      timeFormat24h: is24h,
      dstEnabled: isDst,
      rtcDriftSec: drift,
    );
  }

  Future<List<AlarmItem>> readAlarms() async {
    await _alarmChar!.write([0xA0], withoutResponse: false);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return MoserProtocol.parseAlarmsResponse(await _alarmChar!.read());
  }

  Future<List<AlarmItem>> writeAlarm({
    required int slot,
    required int hour,
    required int minute,
    required int repeatMask,
    required bool enabled,
  }) async {
    final existing = await readAlarms();
    final indexByte = (slot - 1 < existing.length) ? existing[slot - 1].indexByte : (slot - 1);
    final payload = MoserProtocol.buildAlarmWritePayload(
      indexByte: indexByte,
      hour: hour,
      minute: minute,
      repeatMask: repeatMask,
      enabled: enabled,
    );
    final ch = _alarmChar!;
    await ch.setNotifyValue(true);
    final ack = Completer<void>();
    final sub = ch.onValueReceived.listen((val) {
      if (!ack.isCompleted && val.isNotEmpty) ack.complete();
    });
    try {
      await ch.write(payload, withoutResponse: false);
      await ack.future.timeout(const Duration(milliseconds: 2500), onTimeout: () {});
    } finally {
      await sub.cancel();
      try {
        await ch.setNotifyValue(false);
      } catch (_) {}
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return readAlarms();
  }

  Future<WatchStatus> writeCities(List<int> cityIndices) async {
    await _cityChar!.write(MoserProtocol.buildCitiesWritePayload(cityIndices), withoutResponse: false);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return readWatchStatus();
  }

  Future<WatchStatus> writePref({required bool is24hPref, required bool enabled}) async {
    await _rtcChar!.write(
      MoserProtocol.buildPrefPayload(is24hPref: is24hPref, enabled: enabled),
      withoutResponse: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return readWatchStatus();
  }

  Future<WatchStatus> syncRtc() async {
    // Align write to the exact next whole-second boundary (minus ~35ms BLE write latency)
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    var nextSecMs = ((nowMs ~/ 1000) + 1) * 1000;
    var waitMs = nextSecMs - nowMs - 35;
    if (waitMs < 50) {
      nextSecMs += 1000;
      waitMs += 1000;
    }
    await Future<void>.delayed(Duration(milliseconds: waitMs));
    final targetUtc = DateTime.fromMillisecondsSinceEpoch(nextSecMs, isUtc: true);
    await _rtcChar!.write(
      MoserProtocol.buildRtcSyncPayload(targetUtc),
      withoutResponse: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return readWatchStatus();
  }

  Future<void> disconnect() async {
    try {
      await _device?.disconnect();
    } catch (_) {}
    _authed = false;
  }
}
