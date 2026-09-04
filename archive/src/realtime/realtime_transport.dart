// The realtime transport seam — the boundary between the sync algebra and the
// wire. Mirrors the `Generator` seam in `ai/`: an abstract interface with two
// implementations, one offline (default) and one live, selected by the caller.
//
// A transport owns one inbound stream of [SyncEvent]s and a [send] for outbound
// events. It reports its [ConnectionState] so the UI can show live/connecting/
// offline. The bus never knows or care whether events arrive over SSE or are
// synthesised locally — it just folds the stream.

import 'sync_event.dart';

/// Where the transport currently is in its connect lifecycle. The connection
/// HUD renders this; the bus uses it to gate outbound sends.
enum ConnectionState { connecting, connected, reconnecting, offline }

/// A realtime transport: one inbound event stream, one outbound send, one
/// connection state. Implementations are re-entrant and must tolerate being
/// connect()ed again after a drop — SSE reconnects, the simulator re-seeds.
abstract class RealtimeTransport {
  /// Inbound events from the wire (or the simulator). The bus folds these.
  Stream<SyncEvent> get events;

  /// The current connection state — drive the HUD from this.
  ConnectionState get state;

  /// A stream of state changes, so the UI can rebuild the moment the
  /// connection flips (live → reconnecting → live).
  Stream<ConnectionState> get onStateChanged;

  /// Open the transport. Idempotent: calling connect() on an already-connected
  /// transport is a no-op. On failure it must land in [ConnectionState.offline]
  /// rather than throw — the bus degrades to solo mode, it never crashes.
  Future<void> connect();

  /// Push an outbound event. If not connected the implementation may drop or
  /// buffer — the bus treats [send] as best-effort.
  void send(SyncEvent event);

  /// Close the transport and release resources (cancel timers, abort HTTP).
  Future<void> dispose();
}
