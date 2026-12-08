/// Chiến lược giải quyết xung đột khi đồng bộ offline -> online.
enum ConflictStrategy {
  /// Bản ghi có dấu thời gian mới hơn thắng; nếu bằng nhau ưu tiên server.
  lastWriteWins,

  /// Luôn ưu tiên dữ liệu trên server (an toàn cho tồn kho / giá).
  serverWins,

  /// Luôn ưu tiên thao tác cục bộ của người dùng (phù hợp giỏ hàng/ghi chú).
  clientWins,
}

enum ConflictWinner { client, server }

class ConflictRecord {
  final String entityType;
  final String entityId;
  final ConflictWinner winner;
  final DateTime clientUpdatedAt;
  final DateTime serverUpdatedAt;
  final String reason;

  const ConflictRecord({
    required this.entityType,
    required this.entityId,
    required this.winner,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.reason,
  });
}

class ConflictResolutionResult {
  final ConflictWinner winner;
  final Map<String, dynamic> resolvedPayload;
  final bool hadConflict;
  final String reason;

  const ConflictResolutionResult({
    required this.winner,
    required this.resolvedPayload,
    required this.hadConflict,
    required this.reason,
  });
}

/// Bộ giải quyết xung đột đồng bộ dữ liệu cục bộ và máy chủ.
class ConflictResolver {
  const ConflictResolver();

  ConflictResolutionResult resolve({
    required Map<String, dynamic> clientPayload,
    required DateTime clientUpdatedAt,
    required Map<String, dynamic> serverPayload,
    required DateTime serverUpdatedAt,
    ConflictStrategy strategy = ConflictStrategy.lastWriteWins,
  }) {
    switch (strategy) {
      case ConflictStrategy.serverWins:
        return ConflictResolutionResult(
          winner: ConflictWinner.server,
          resolvedPayload: Map<String, dynamic>.from(serverPayload),
          hadConflict: true,
          reason: 'Chiến lược Server-Wins: giữ bản ghi từ máy chủ.',
        );

      case ConflictStrategy.clientWins:
        return ConflictResolutionResult(
          winner: ConflictWinner.client,
          resolvedPayload: Map<String, dynamic>.from(clientPayload),
          hadConflict: true,
          reason: 'Chiến lược Client-Wins: ghi đè bằng bản ghi cục bộ.',
        );

      case ConflictStrategy.lastWriteWins:
        if (clientUpdatedAt.isAfter(serverUpdatedAt)) {
          return ConflictResolutionResult(
            winner: ConflictWinner.client,
            resolvedPayload: Map<String, dynamic>.from(clientPayload),
            hadConflict: serverUpdatedAt.millisecondsSinceEpoch > 0,
            reason:
                'Last-Write-Wins: dữ liệu cục bộ mới hơn (${clientUpdatedAt.toIso8601String()}).',
          );
        }
        return ConflictResolutionResult(
          winner: ConflictWinner.server,
          resolvedPayload: Map<String, dynamic>.from(serverPayload),
          hadConflict: true,
          reason:
              'Last-Write-Wins: dữ liệu máy chủ mới hơn hoặc bằng (${serverUpdatedAt.toIso8601String()}).',
        );
    }
  }
}
