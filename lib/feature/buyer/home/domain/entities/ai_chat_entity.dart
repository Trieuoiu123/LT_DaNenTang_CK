class AiChatHistoryEntity {
  final String role;
  final String content;

  const AiChatHistoryEntity({
    required this.role,
    required this.content,
  });
}

class AiDishEntity {
  final String id;
  final String title;
  final String image;
  final Map<String, dynamic> raw;

  const AiDishEntity({
    required this.id,
    required this.title,
    required this.image,
    this.raw = const {},
  });
}

class AiShopEntity {
  final String id;
  final String name;
  final Map<String, dynamic> raw;

  const AiShopEntity({
    required this.id,
    required this.name,
    this.raw = const {},
  });
}

class AiReplyEntity {
  final String reply;
  final String sessionId;
  final String responseType;
  final List<AiDishEntity> dishes;
  final List<AiShopEntity> shops;

  const AiReplyEntity({
    required this.reply,
    required this.sessionId,
    this.responseType = 'text',
    this.dishes = const [],
    this.shops = const [],
  });
}
