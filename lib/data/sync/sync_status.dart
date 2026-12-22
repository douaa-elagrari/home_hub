import 'package:equatable/equatable.dart';

enum SyncPhase {
  /// No backend configured: data stays on this device.
  localOnly,

  /// Backend configured but the user has no remote session yet.
  waitingForAccount,
  idle,
  syncing,
  error,
}

class SyncStatus extends Equatable {
  const SyncStatus({
    required this.phase,
    this.pending = 0,
    this.lastSyncedAt,
    this.message,
  });

  final SyncPhase phase;
  final int pending;
  final DateTime? lastSyncedAt;
  final String? message;

  SyncStatus copyWith({SyncPhase? phase, int? pending, DateTime? lastSyncedAt, String? message}) =>
      SyncStatus(
        phase: phase ?? this.phase,
        pending: pending ?? this.pending,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message,
      );

  @override
  List<Object?> get props => [phase, pending, lastSyncedAt, message];
}
