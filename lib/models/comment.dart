class CharacterComment {
  final int? id;
  final int quoteId;
  final String characterName;
  final String characterSource;
  final String content;
  final String tone;
  final DateTime createdAt;

  CharacterComment({
    this.id,
    required this.quoteId,
    required this.characterName,
    required this.characterSource,
    required this.content,
    required this.tone,
    required this.createdAt,
  });

  factory CharacterComment.fromJson(Map<String, dynamic> json) {
    return CharacterComment(
      id: json['id'],
      quoteId: json['quote_id'],
      characterName: json['character_name'],
      characterSource: json['character_source'],
      content: json['content'],
      tone: json['tone'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'quote_id': quoteId,
      'character_name': characterName,
      'character_source': characterSource,
      'content': content,
      'tone': tone,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}

class UserComment {
  final int? id;
  final int quoteId;
  final int userId;
  final String content;
  final int? parentId;
  final DateTime createdAt;
  final String? userName;
  final String? userAvatar;

  UserComment({
    this.id,
    required this.quoteId,
    required this.userId,
    required this.content,
    this.parentId,
    required this.createdAt,
    this.userName,
    this.userAvatar,
  });

  factory UserComment.fromJson(Map<String, dynamic> json) {
    // 处理created_at字段，支持ISO格式字符串和毫秒时间戳
    DateTime createdAt;
    final createdAtValue = json['created_at'];
    if (createdAtValue is String) {
      // 尝试解析ISO格式字符串
      createdAt = DateTime.parse(createdAtValue);
    } else if (createdAtValue is int) {
      // 尝试解析毫秒时间戳
      createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtValue);
    } else {
      // 默认使用当前时间
      createdAt = DateTime.now();
    }

    return UserComment(
      id: json['id'],
      quoteId: json['quote_id'],
      userId: json['user_id'],
      content: json['content'],
      parentId: json['parent_id'],
      createdAt: createdAt,
      userName: json['nickname'] ?? json['user_name'],
      userAvatar: json['avatar'] ?? json['user_avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'quote_id': quoteId,
      'user_id': userId,
      'content': content,
      'parent_id': parentId,
      'created_at': createdAt.millisecondsSinceEpoch,
      'user_name': userName,
      'user_avatar': userAvatar,
    };
  }
}
