import 'dart:convert';
import 'platform_bridges.dart';

class SessionRecord {
  final int startMs;
  final int endMs;
  final int? startLeft;
  final int? startRight;
  final int? endLeft;
  final int? endRight;

  const SessionRecord({
    required this.startMs,
    required this.endMs,
    this.startLeft,
    this.startRight,
    this.endLeft,
    this.endRight,
  });

  int get durationMinutes => ((endMs - startMs) / 60000).round().clamp(0, 1440);

  Map<String, dynamic> toJson() => {
        's': startMs,
        'e': endMs,
        'sl': startLeft,
        'sr': startRight,
        'el': endLeft,
        'er': endRight,
      };

  static SessionRecord fromJson(Map<String, dynamic> j) => SessionRecord(
        startMs: (j['s'] as num).toInt(),
        endMs: (j['e'] as num).toInt(),
        startLeft: (j['sl'] as num?)?.toInt(),
        startRight: (j['sr'] as num?)?.toInt(),
        endLeft: (j['el'] as num?)?.toInt(),
        endRight: (j['er'] as num?)?.toInt(),
      );
}

class BatterySample {
  final int timeMs;
  final int? left;
  final int? right;
  final int? caseLvl;

  const BatterySample({
    required this.timeMs,
    this.left,
    this.right,
    this.caseLvl,
  });

  Map<String, dynamic> toJson() => {
        't': timeMs,
        'l': left,
        'r': right,
        'c': caseLvl,
      };

  static BatterySample fromJson(Map<String, dynamic> j) => BatterySample(
        timeMs: (j['t'] as num).toInt(),
        left: (j['l'] as num?)?.toInt(),
        right: (j['r'] as num?)?.toInt(),
        caseLvl: (j['c'] as num?)?.toInt(),
      );
}

/// Local-only, strictly capped usage & battery history logger (mirrors T310-X).
/// Caps: 180 days, 120 sessions, 240 battery samples (~30-40 KB max forever).
class UsageLogger {
  static const int _maxDays = 180;
  static const int _maxSessions = 120;
  static const int _maxSamples = 240;

  Map<String, int> dailyMinutes = {};
  List<SessionRecord> sessions = [];
  List<BatterySample> samples = [];
  int totalLeftMinutes = 0;
  int totalRightMinutes = 0;
  int? lastConnectedMs;
  int? lastDisconnectedMs;

  int? _activeStartMs;
  int? _startLeft;
  int? _startRight;
  int? _lastLeft;
  int? _lastRight;
  int _lastSampleMs = 0;

  void loadFromJson(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final dm = j['daily'] as Map<String, dynamic>?;
      if (dm != null) {
        dailyMinutes = dm.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      final sl = j['sessions'] as List<dynamic>?;
      if (sl != null) {
        sessions = sl
            .whereType<Map<String, dynamic>>()
            .map(SessionRecord.fromJson)
            .toList();
      }
      final bs = j['samples'] as List<dynamic>?;
      if (bs != null) {
        samples = bs
            .whereType<Map<String, dynamic>>()
            .map(BatterySample.fromJson)
            .toList();
      }
      totalLeftMinutes = (j['totL'] as num?)?.toInt() ?? 0;
      totalRightMinutes = (j['totR'] as num?)?.toInt() ?? 0;
      lastConnectedMs = (j['lc'] as num?)?.toInt();
      lastDisconnectedMs = (j['ld'] as num?)?.toInt();
    } catch (_) {
      // Ignore corrupt cache safely.
    }
  }

  Future<void> _persist() async {
    if (dailyMinutes.length > _maxDays) {
      final sorted = dailyMinutes.keys.toList()..sort();
      for (final k in sorted.take(dailyMinutes.length - _maxDays)) {
        dailyMinutes.remove(k);
      }
    }
    if (sessions.length > _maxSessions) {
      sessions = sessions.sublist(sessions.length - _maxSessions);
    }
    if (samples.length > _maxSamples) {
      samples = samples.sublist(samples.length - _maxSamples);
    }
    final payload = jsonEncode({
      'daily': dailyMinutes,
      'sessions': sessions.map((e) => e.toJson()).toList(),
      'samples': samples.map((e) => e.toJson()).toList(),
      'totL': totalLeftMinutes,
      'totR': totalRightMinutes,
      'lc': lastConnectedMs,
      'ld': lastDisconnectedMs,
    });
    await SystemBridge.savePref('usage_log', payload);
  }

  void onConnected() {
    final now = DateTime.now().millisecondsSinceEpoch;
    lastConnectedMs = now;
    _activeStartMs ??= now;
    _persist();
  }

  void onBattery(int? left, int? right, int? caseLvl) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_activeStartMs != null) {
      _startLeft ??= left;
      _startRight ??= right;
    }
    _lastLeft = left ?? _lastLeft;
    _lastRight = right ?? _lastRight;

    // Sample at most once every 5 minutes unless battery changed significantly
    final shouldSample = samples.isEmpty ||
        now - _lastSampleMs >= 300000 ||
        (samples.last.left != left) ||
        (samples.last.right != right);
    if (shouldSample && (left != null || right != null || caseLvl != null)) {
      _lastSampleMs = now;
      samples.add(BatterySample(
        timeMs: now,
        left: left,
        right: right,
        caseLvl: caseLvl,
      ));
      _persist();
    }
  }

  void onDisconnected() {
    final now = DateTime.now().millisecondsSinceEpoch;
    lastDisconnectedMs = now;
    final start = _activeStartMs;
    _activeStartMs = null;
    if (start != null && now - start >= 60000) {
      final mins = ((now - start) / 60000).round();
      final key = _dayKey(DateTime.fromMillisecondsSinceEpoch(now));
      dailyMinutes[key] = (dailyMinutes[key] ?? 0) + mins;
      if (_startLeft != null || _lastLeft != null) totalLeftMinutes += mins;
      if (_startRight != null || _lastRight != null) totalRightMinutes += mins;
      sessions.add(SessionRecord(
        startMs: start,
        endMs: now,
        startLeft: _startLeft,
        startRight: _startRight,
        endLeft: _lastLeft,
        endRight: _lastRight,
      ));
    }
    _startLeft = null;
    _startRight = null;
    _persist();
  }

  Future<void> clear() async {
    dailyMinutes.clear();
    sessions.clear();
    samples.clear();
    totalLeftMinutes = 0;
    totalRightMinutes = 0;
    lastConnectedMs = null;
    lastDisconnectedMs = null;
    await _persist();
  }

  int get totalMinutes {
    var sum = 0;
    for (final v in dailyMinutes.values) {
      sum += v;
    }
    return sum;
  }

  double? get drainPerHour {
    var drop = 0;
    var hours = 0.0;
    for (final s in sessions) {
      if (s.startLeft != null && s.endLeft != null && s.endLeft! < s.startLeft!) {
        final d = s.startLeft! - s.endLeft!;
        final h = (s.endMs - s.startMs) / 3600000.0;
        if (h >= 0.1) {
          drop += d;
          hours += h;
        }
      }
    }
    if (hours < 0.25 || drop <= 0) return null;
    return drop / hours;
  }

  List<MapEntry<String, int>> last7Days() {
    final now = DateTime.now();
    final out = <MapEntry<String, int>>[];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (var i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = _dayKey(d);
      out.add(MapEntry(weekdays[d.weekday - 1], dailyMinutes[key] ?? 0));
    }
    return out;
  }

  static String _dayKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
