import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../engine/guard_game.dart';

sealed class BattleEffect {
  const BattleEffect(this.duration);
  final Duration duration;
}

class DeploymentEffect extends BattleEffect {
  const DeploymentEffect(this.lane) : super(const Duration(milliseconds: 360));
  final int lane;
}

class HitEffect extends BattleEffect {
  HitEffect(this.shot, this.roadProgress)
    : lane = shot.lane,
      super(const Duration(milliseconds: 420));

  final int lane;
  final ThreatShot shot;
  final double roadProgress;
}

class BreachEffect extends BattleEffect {
  const BreachEffect() : super(const Duration(milliseconds: 380));
}

typedef EffectFrame = ({BattleEffect effect, double age});
typedef _TimedEffect = ({BattleEffect effect, Duration start});

class BattleEffects extends ChangeNotifier {
  BattleEffects(TickerProvider vsync) {
    _ticker = vsync.createTicker(_advance);
  }

  late final Ticker _ticker;
  final _entries = <_TimedEffect>[];
  Duration _now = Duration.zero;

  Iterable<EffectFrame> get visible sync* {
    for (final entry in _entries) {
      final elapsed = _now - entry.start;
      if (!elapsed.isNegative) {
        yield (
          effect: entry.effect,
          age: (elapsed.inMicroseconds / entry.effect.duration.inMicroseconds)
              .clamp(0, 1),
        );
      }
    }
  }

  void add(BattleEffect effect, {Duration delay = Duration.zero}) {
    _entries.add((effect: effect, start: _now + delay));
    if (!_ticker.isActive) _ticker.start();
  }

  /// A new combat tick supersedes delayed contacts that missed their frame.
  void discardUnstarted() {
    _entries.removeWhere((entry) => entry.start > _now);
  }

  void _advance(Duration now) {
    _now = now;
    _entries.removeWhere((entry) => now >= entry.start + entry.effect.duration);
    if (_entries.isEmpty) _stop();
    notifyListeners();
  }

  void clear() {
    if (_entries.isEmpty) return;
    _entries.clear();
    _stop();
    notifyListeners();
  }

  void _stop() {
    _ticker.stop();
    _now = Duration.zero;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
