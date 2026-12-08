import 'package:dngo/core/offline/conflict_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const resolver = ConflictResolver();

  group('ConflictResolver', () {
    test('lastWriteWins picks client when client timestamp is newer', () {
      final result = resolver.resolve(
        clientPayload: {'quantity': 5},
        clientUpdatedAt: DateTime(2026, 12, 8, 10, 5),
        serverPayload: {'quantity': 2},
        serverUpdatedAt: DateTime(2026, 12, 8, 10, 0),
      );

      expect(result.winner, ConflictWinner.client);
      expect(result.resolvedPayload['quantity'], 5);
      expect(result.hadConflict, isTrue);
    });

    test('lastWriteWins picks server when server timestamp is newer or equal', () {
      final result = resolver.resolve(
        clientPayload: {'quantity': 5},
        clientUpdatedAt: DateTime(2026, 12, 8, 10, 0),
        serverPayload: {'quantity': 3},
        serverUpdatedAt: DateTime(2026, 12, 8, 10, 0),
      );

      expect(result.winner, ConflictWinner.server);
      expect(result.resolvedPayload['quantity'], 3);
    });

    test('serverWins always keeps server payload', () {
      final result = resolver.resolve(
        clientPayload: {'quantity': 9},
        clientUpdatedAt: DateTime(2026, 12, 8, 12, 0),
        serverPayload: {'quantity': 1},
        serverUpdatedAt: DateTime(2026, 12, 8, 10, 0),
        strategy: ConflictStrategy.serverWins,
      );

      expect(result.winner, ConflictWinner.server);
      expect(result.resolvedPayload['quantity'], 1);
    });

    test('clientWins always keeps client payload', () {
      final result = resolver.resolve(
        clientPayload: {'quantity': 7},
        clientUpdatedAt: DateTime(2026, 12, 8, 9, 0),
        serverPayload: {'quantity': 1},
        serverUpdatedAt: DateTime(2026, 12, 8, 10, 0),
        strategy: ConflictStrategy.clientWins,
      );

      expect(result.winner, ConflictWinner.client);
      expect(result.resolvedPayload['quantity'], 7);
    });
  });
}
