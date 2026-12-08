import 'dart:async';
import 'package:dngo/core/dependency/injection.dart';
import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/home_state_service.dart';
import 'package:dngo/feature/buyer/home/domain/entities/ai_chat_entity.dart';
import 'package:dngo/feature/buyer/home/domain/repositories/ai_chat_repository.dart';
import 'package:dngo/feature/buyer/home/domain/usecases/send_ai_message_usecase.dart';
import 'package:dngo/feature/buyer/home/presentation/screen/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAiChatRepository extends Mock implements AiChatRepository {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAiChatRepository mockAiRepo;
  late MockAuthService mockAuthService;

  setUp(() async {
    await clearDependencies();
    HomeStateService.reset();

    mockAiRepo = MockAiChatRepository();
    mockAuthService = MockAuthService();
    when(() => mockAuthService.getUserData()).thenAnswer((_) async => null);

    getIt.registerSingleton<AuthService>(mockAuthService);
    getIt.registerSingleton<SendAiMessageUseCase>(
      SendAiMessageUseCase(mockAiRepo),
    );
  });

  tearDown(() async {
    HomeStateService.reset();
    await clearDependencies();
  });

  group('HomeScreen AI Widget Test', () {
    testWidgets('shows loading typing indicator then AI reply', (tester) async {
      final completer = Completer<AiReplyEntity>();
      when(() => mockAiRepo.sendMessage(
            message: any(named: 'message'),
            sessionId: any(named: 'sessionId'),
            history: any(named: 'history'),
          )).thenAnswer((_) => completer.future);

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'Nấu canh chua');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(find.text('Nấu canh chua'), findsOneWidget);
      expect(HomeStateService.getHomeCubit()!.state.isTyping, isTrue);

      completer.complete(const AiReplyEntity(
        reply: 'Gợi ý cá lóc và me chua!',
        sessionId: 's1',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Gợi ý cá lóc và me chua!'), findsOneWidget);
    });

    testWidgets('shows error message with Retry button when AI fails',
        (tester) async {
      when(() => mockAiRepo.sendMessage(
            message: any(named: 'message'),
            sessionId: any(named: 'sessionId'),
            history: any(named: 'history'),
          )).thenThrow(NetworkException(message: 'Đang mất kết nối mạng'));

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'Gợi ý món sáng');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Đang mất kết nối mạng'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);

      when(() => mockAiRepo.sendMessage(
            message: any(named: 'message'),
            sessionId: any(named: 'sessionId'),
            history: any(named: 'history'),
          )).thenAnswer(
        (_) async => const AiReplyEntity(
          reply: 'Bánh mì ốp la rất tiện lợi!',
          sessionId: 's2',
        ),
      );

      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Bánh mì ốp la rất tiện lợi!'), findsOneWidget);
    });
  });
}
