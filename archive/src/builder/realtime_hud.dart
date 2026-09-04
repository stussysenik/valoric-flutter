// The multiplayer HUD — a compact connection indicator + live collaborator
// count for the status bar. A coloured dot shows the [RealtimeBus] connection
// state (green live / amber connecting / grey offline) with a soft pulse while
// connected; beside it, the number of collaborators currently on the canvas.
// It owns no transport — it just reads a bus's notifiers and repaints.

import 'package:flutter/material.dart' hide ConnectionState;

import '../realtime/presence.dart';
import '../realtime/realtime_bus.dart';
import '../realtime/realtime_transport.dart' show ConnectionState;
import 'app_theme.dart';

/// A live connection indicator + collaborator count. Binds to a [RealtimeBus];
/// the dot pulses while connected and the count tracks the roster.
///
/// The pulse is an infinite animation, so it never lets `pumpAndSettle` return
/// — set [debugDisablePulse] true in tests that pump the full screen (the same
/// idiom as Flutter's own `debugDisableShadows`).
class RealtimeHud extends StatefulWidget {
  final RealtimeBus bus;

  /// When true, the live dot holds still instead of breathing. Infinite
  /// animations hang `pumpAndSettle`, so tests that mount the full screen flip
  /// this on; production leaves it false.
  static bool debugDisablePulse = false;

  const RealtimeHud({super.key, required this.bus});

  @override
  State<RealtimeHud> createState() => _RealtimeHudState();
}

class _RealtimeHudState extends State<RealtimeHud>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    widget.bus.connection.addListener(_onState);
    _syncPulse(widget.bus.connection.value);
  }

  void _onState() => _syncPulse(widget.bus.connection.value);

  void _syncPulse(ConnectionState s) {
    if (RealtimeHud.debugDisablePulse) return;
    if (s == ConnectionState.connected) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      if (_pulse.isAnimating) {
        _pulse.stop();
        _pulse.value = 0;
      }
    }
  }

  @override
  void dispose() {
    widget.bus.connection.removeListener(_onState);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgFaintOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<ConnectionState>(
          valueListenable: widget.bus.connection,
          builder: (context, state, _) {
            final (color, label) = switch (state) {
              ConnectionState.connected =>
                (BuilderTheme.green, 'live'),
              ConnectionState.connecting ||
              ConnectionState.reconnecting =>
                (Colors.amber, 'connecting'),
              ConnectionState.offline => (fgMuted, 'offline'),
            };
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state == ConnectionState.connected)
                  FadeTransition(
                    opacity:
                        Tween<double>(begin: 0.4, end: 1.0).animate(_pulse),
                    child: _Dot(color: color),
                  )
                else
                  _Dot(color: color),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(color: fgMuted, fontSize: 11)),
              ],
            );
          },
        ),
        const SizedBox(width: 14),
        ValueListenableBuilder<Map<String, Presence>>(
          valueListenable: widget.bus.presences,
          builder: (context, roster, _) {
            final n = roster.length;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.people_outline, size: 13, color: fgMuted),
                const SizedBox(width: 4),
                Text(
                  '$n ${n == 1 ? 'collaborator' : 'collaborators'}',
                  style: TextStyle(color: fgMuted, fontSize: 11),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.6),
              blurRadius: 4,
              spreadRadius: 0.5,
            ),
          ],
        ),
      );
}
