import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../domain/models/moser_protocol.dart';
import '../../domain/models/watch_models.dart';

/// Represents a discovered Moser Off-Grid watch with optional 4-char MAC suffix (#XXXX) & RSSI.
class DiscoveredWatch {
  const DiscoveredWatch({
    required this.device,
    required this.name,
    this.code4,
    this.rssi = -99,
    this.isSaved = false,
  });

  final BluetoothDevice device;
  final String name;
  final String? code4;
  final int rssi;
  final bool isSaved;

  String get displayLabel => code4 != null ? '$name (#$code4)' : name;
}

class MoserAuthException implements Exception {
  const MoserAuthException(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => message;
}

class MoserNotFoundException implements Exception {
  const MoserNotFoundException(this.message);
  final String message;

  @override
  String toString() => message;
}

class MoserBluetoothOffException implements Exception {
  const MoserBluetoothOffException();

  @override
  String toString() => 'Bluetooth must be turned on';
}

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
  StreamSubscription<BluetoothConnectionState>? _connSub;
  void Function()? onDisconnected;
  bool _authed = false;
  DateTime? _lastGattClosedAt;
  Future<void> _gate = Future<void>.value();
  int _sessionEpoch = 0;

  /// Android Calibre D10 handshake fails if a new session starts too soon
  /// after the previous GATT close. 5.8s succeeded; 2.8s failed on device.
  static const Duration androidReconnectSettle = Duration(seconds: 6);

  @visibleForTesting
  static Duration androidReconnectSettleRemaining({
    required DateTime? lastClosedAt,
    required DateTime now,
    Duration settle = androidReconnectSettle,
  }) {
    if (lastClosedAt == null) return Duration.zero;
    final left = settle - now.difference(lastClosedAt);
    return left.isNegative ? Duration.zero : left;
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _gate.then((_) => action());
    _gate = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> _waitAndroidReconnectSettle() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final left = androidReconnectSettleRemaining(
      lastClosedAt: _lastGattClosedAt,
      now: DateTime.now(),
    );
    if (left > Duration.zero) {
      await Future<void>.delayed(left);
    }
  }

  void _markGattClosed() {
    _lastGattClosedAt = DateTime.now();
  }

  bool _sessionCancelled(int epoch) => epoch != _sessionEpoch;

  Future<bool> _abortIfCancelled(int epoch, BluetoothDevice device) async {
    if (!_sessionCancelled(epoch)) return false;
    try {
      await device.disconnect();
    } catch (_) {}
    _markGattClosed();
    _clearSession(keepDevice: false);
    return true;
  }

  bool get isConnected => _device != null && _device!.isConnected && _authed;
  String get deviceName => _device?.platformName.isNotEmpty == true
      ? _device!.platformName
      : 'MOSER';

  static const int moserManufacturerId = 0x61C2;

  static String? extractCode4(Map<int, List<int>> mfgData) {
    final bytes = mfgData[moserManufacturerId];
    if (bytes == null || bytes.length < 2) return null;
    final b1 = bytes[bytes.length - 2].toRadixString(16).padLeft(2, '0');
    final b2 = bytes[bytes.length - 1].toRadixString(16).padLeft(2, '0');
    return '$b1$b2'.toUpperCase();
  }

  static bool isBluetoothOffError(Object error) {
    if (error is MoserBluetoothOffException) return true;
    final text = error.toString().toLowerCase();
    return text.contains('bluetooth must be turned on') ||
        text.contains('cbmanagerstatepoweredoff');
  }

  /// Wait until the adapter is on, or fail immediately when Bluetooth is off.
  Future<void> _ensureAdapterOn() async {
    try {
      final state = await FlutterBluePlus.adapterState
          .firstWhere(
            (s) =>
                s == BluetoothAdapterState.on ||
                s == BluetoothAdapterState.off ||
                s == BluetoothAdapterState.turningOff ||
                s == BluetoothAdapterState.unauthorized ||
                s == BluetoothAdapterState.unavailable,
          )
          .timeout(const Duration(seconds: 4));
      if (state == BluetoothAdapterState.on) return;
      if (state == BluetoothAdapterState.off ||
          state == BluetoothAdapterState.turningOff) {
        throw const MoserBluetoothOffException();
      }
    } on MoserBluetoothOffException {
      rethrow;
    } catch (_) {}
    if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
      throw const MoserBluetoothOffException();
    }
  }

  /// Attempt fast direct reconnect to a previously remembered watch ID without scanning.
  Future<BluetoothDevice?> tryFastDirectDevice(String savedRemoteId) {
    return _enqueue(() async {
      final epoch = _sessionEpoch;
      await _ensureAdapterOn();
      if (_sessionCancelled(epoch)) return null;
      try {
        final sysDevices = await FlutterBluePlus.systemDevices([
          Guid(MoserProtocol.serviceUuid),
        ]);
        if (_sessionCancelled(epoch)) return null;
        for (final d in sysDevices) {
          if (d.remoteId.str == savedRemoteId) return d;
        }
        await _waitAndroidReconnectSettle();
        if (_sessionCancelled(epoch)) return null;
        final direct = BluetoothDevice.fromId(savedRemoteId);
        await direct.connect(timeout: const Duration(seconds: 4), autoConnect: false);
        if (_sessionCancelled(epoch)) {
          try {
            await direct.disconnect();
          } catch (_) {}
          return null;
        }
        return direct;
      } catch (e) {
        if (isBluetoothOffError(e)) {
          throw const MoserBluetoothOffException();
        }
        return null;
      }
    });
  }

  /// Scan by name ("MOSER"), manufacturer ID (0x61C2), or Moser service UUID.
  /// Returns discovered watches sorted by saved-watch first, then strongest RSSI (closest first).
  Future<List<DiscoveredWatch>> findMoserWatches({
    String? savedRemoteId,
    Duration timeout = const Duration(seconds: 7),
  }) async {
    await _ensureAdapterOn();

    final found = <String, DiscoveredWatch>{};

    // Check devices already connected to iOS/Android exposing the Moser GATT service
    try {
      final sysDevices = await FlutterBluePlus.systemDevices([
        Guid(MoserProtocol.serviceUuid),
      ]);
      for (final d in sysDevices) {
        final name = d.platformName.isNotEmpty ? d.platformName : 'Calibre D10 Watch';
        found[d.remoteId.str] = DiscoveredWatch(
          device: d,
          name: name,
          rssi: -40,
          isSaved: d.remoteId.str == savedRemoteId,
        );
      }
    } catch (_) {}

    if (found.isNotEmpty) {
      return found.values.toList();
    }

    // Active BLE scan matching name, manufacturer ID 0x61C2, or Moser service UUID
    final earlyStop = Completer<void>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final rawName = r.device.platformName.isNotEmpty
            ? r.device.platformName
            : r.advertisementData.advName;
        final upper = rawName.toUpperCase();
        final hasMfg = r.advertisementData.manufacturerData.containsKey(moserManufacturerId);
        final hasSvc = r.advertisementData.serviceUuids
            .any((u) => u.str.toLowerCase() == MoserProtocol.serviceUuid);
        if (upper.contains('MOSER') || hasMfg || hasSvc) {
          final id = r.device.remoteId.str;
          final code4 = extractCode4(r.advertisementData.manufacturerData);
          final existing = found[id];
          found[id] = DiscoveredWatch(
            device: r.device,
            name: rawName.isNotEmpty ? rawName : (existing?.name ?? 'Calibre D10 Watch'),
            code4: code4 ?? existing?.code4,
            rssi: r.rssi,
            isSaved: id == savedRemoteId,
          );
          if (!earlyStop.isCompleted) {
            Future<void>.delayed(const Duration(milliseconds: 1400), () {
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
    } catch (e) {
      if (isBluetoothOffError(e)) {
        throw const MoserBluetoothOffException();
      }
      rethrow;
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }
    final list = found.values.toList()
      ..sort((a, b) {
        if (a.isSaved != b.isSaved) return a.isSaved ? -1 : 1;
        return b.rssi.compareTo(a.rssi);
      });
    return list;
  }

  /// Connect to [device], discover characteristics sequentially, and run 0xBD handshake.
  Future<void> connectAndAuth({
    required BluetoothDevice device,
    required int userId,
    required void Function(int stepIndex) onStep,
    required String handshakeTimeoutMsg,
    required String Function(String code, int uid) authErrBuilder,
  }) {
    return _enqueue(() async {
      final epoch = _sessionEpoch;
      try {
        await _ensureAdapterOn();
        if (await _abortIfCancelled(epoch, device)) return;
        _device = device;
        await _connSub?.cancel();
        _connSub = device.connectionState.listen((state) {
          if (state == BluetoothConnectionState.disconnected && _authed) {
            _markGattClosed();
            _clearSession(keepDevice: true);
            onDisconnected?.call();
          }
        });

        // A previous handshake failure can leave GATT open without auth.
        // Reusing that session makes every later retry fail until the process dies.
        if (!_authed && device.isConnected && _handshakeChar != null) {
          try {
            await device.disconnect();
          } catch (_) {}
          _markGattClosed();
          _clearCharacteristics();
        }

        if (!device.isConnected) {
          onStep(2);
          await _waitAndroidReconnectSettle();
          if (await _abortIfCancelled(epoch, device)) return;
          await device.connect(timeout: const Duration(seconds: 12), autoConnect: false);
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (await _abortIfCancelled(epoch, device)) return;
          _authed = false;
        }

        // FBP requires discoverServices after every new connection.
        if (!_authed) {
          await _waitAndroidReconnectSettle();
          if (await _abortIfCancelled(epoch, device)) return;
          onStep(3);
          final services = await device.discoverServices();
          await Future<void>.delayed(const Duration(milliseconds: 200));
          if (await _abortIfCancelled(epoch, device)) return;
          onStep(4);
          _bindCharacteristics(services);
          onStep(5);
          await _handshake(
            userId: userId,
            timeoutMsg: handshakeTimeoutMsg,
            authErrBuilder: authErrBuilder,
          );
          if (await _abortIfCancelled(epoch, device)) return;
          _authed = true;
        }
      } catch (e) {
        if (_sessionCancelled(epoch)) return;
        await _disconnectNow();
        rethrow;
      }
    });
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
    final completer = Completer<String>();
    var acceptNotify = false;
    // Listen before enabling notify so a fast watch reply is not dropped.
    final sub = ch.onValueReceived.listen((val) {
      if (!acceptNotify || completer.isCompleted || val.isEmpty) return;
      completer.complete(MoserProtocol.handshakeStatusHex(val));
    });
    try {
      await ch.setNotifyValue(true);
      acceptNotify = true;
      await ch.write(MoserProtocol.buildHandshakePayload(userId), withoutResponse: false);
      final code = await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException(timeoutMsg),
      );
      if (code != 'aa') {
        throw MoserAuthException(code, authErrBuilder(code, userId));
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
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return readWatchStatus();
  }

  Future<WatchStatus> writePref({required bool is24hPref, required bool enabled}) async {
    await _rtcChar!.write(
      MoserProtocol.buildPrefPayload(is24hPref: is24hPref, enabled: enabled),
      withoutResponse: false,
    );
    // Calibre D10 can take >220ms to commit 0x24/0x25 into the 0x21 status register.
    // Poll up to 3 times so we catch the committed state without snapping the toggle back.
    WatchStatus status = const WatchStatus();
    for (final waitMs in const [350, 450, 600]) {
      await Future<void>.delayed(Duration(milliseconds: waitMs));
      status = await readWatchStatus();
      final actual = is24hPref ? status.timeFormat24h : status.dstEnabled;
      if (actual == enabled) break;
    }
    return status;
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
    _sessionEpoch++;
    await _disconnectNow();
  }

  Future<void> _disconnectNow() async {
    await _connSub?.cancel();
    _connSub = null;
    try {
      await _device?.disconnect();
    } catch (_) {}
    _markGattClosed();
    _clearSession(keepDevice: false);
  }

  void _clearCharacteristics() {
    _rtcChar = null;
    _cityChar = null;
    _alarmChar = null;
    _handshakeChar = null;
    _infoChar = null;
    _batteryChar = null;
    _deviceInfoChars.clear();
  }

  void _clearSession({required bool keepDevice}) {
    _authed = false;
    _clearCharacteristics();
    if (!keepDevice) {
      _device = null;
    }
  }
}
