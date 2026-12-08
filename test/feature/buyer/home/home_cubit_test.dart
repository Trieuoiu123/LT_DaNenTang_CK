import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/buyer/home/domain/entities/ai_chat_entity.dart';
import 'package:dngo/feature/buyer/home/domain/repositories/ai_chat_repository.dart';
import 'package:dngo/feature/buyer/home/domain/usecases/send_ai_message_usecase.dart';
import 'package:dngo/feature/buyer/home/presentation/cubit/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAiChatRepository extends Mock implements AiChatRepository {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAiChatRepository mockAiRepo;
  late MockAuthService mockAuthService;
  late HomeCubit cubit;

  setUp(() {
    mockAiRepo = MockAiChatRepository();
    mockAuthService = MockAuthService();
    when(() => mockAuthService.getUserData()).thenAnswer((_) async => null);
    cubit = HomeCubit(
      sendAiMessageUseCase: SendAiMessageUseCase(mockAiRepo),
      authService: mockAuthService,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('HomeCubit AI Chat', () {
    test('forwards conversation history and maps dish/shop suggestions',
        () async {
      when(() => mockAiRepo.sendMessage(
            message: any(named: 'message'),
            sessionId: any(named: 'sessionId'),
            history: any(named: 'history'),
          )).thenAnswer(
        (_) async => const AiReplyEntity(
          reply: 'Gợi ý nấu phở bò',
          sessionId: 'sess_1',
          responseType: 'suggestions',
          dishes: [
            AiDishEntity(
              id: 'MA01',
              title: 'Phở bò',
              image: '',
              raw: {'ma_mon_an': 'MA01'},
            ),
          ],
          shops: [AiShopEntity(id: 'GH01', name: 'Sạp Cô Ba')],
        ),
      );

      await cubit.sendMessage('Hôm nay nấu phở bò');
      await cubit.sendMessage('Cần mua thêm rau thơm');

      final captured = verify(() => mockAiRepo.sendMessage(
            message: 'Cần mua thêm rau thơm',
            sessionId: 'sess_1',
            history: captureAny(named: 'history'),
          )).captured.single as List<AiChatHistoryEntity>;

      expect(captured, hasLength(2));
      expect(captured[0].role, 'user');
      expect(captured[0].content, 'Hôm nay nấu phở bò');
      expect(captured[1].role, 'assistant');
      expect(cubit.state.chatMessages.last.monAnSuggestions, hasLength(1));
      expect(cubit.state.chatMessages.last.hint, 'Tìm thấy 1 gian hàng');
    });

    test('emits retryable error message on NetworkException and succeeds on retry',
        () async {
      when(() => mockAiRepo.sendMessage(
            message: 'Gợi ý bữa tối',
            sessionId: null,
            history: const [],
          )).thenThrow(NetworkException(message: 'Bạn đang ngoại tuyến'));

      await cubit.sendMessage('Gợi ý bữa tối');

      expect(cubit.state.chatMessages.last.isError, isTrue);
      expect(cubit.state.chatMessages.last.retryMessage, 'Gợi ý bữa tối');

      when(() => mockAiRepo.sendMessage(
            message: 'Gợi ý bữa tối',
            sessionId: null,
            history: const [],
          )).thenAnswer(
        (_) async => const AiReplyEntity(
          reply: 'Canh chua cá lóc rất hợp bữa tối!',
          sessionId: 'sess_2',
        ),
      );

      await cubit.retryLastMessage();
      expect(cubit.state.chatMessages.last.isError, isFalse);
      expect(
        cubit.state.chatMessages.last.message,
        'Canh chua cá lóc rất hợp bữa tối!',
      );
    });
  });
}
