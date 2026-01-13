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

  UserComment({
    this.id,
    required this.quoteId,
    required this.userId,
    required this.content,
    this.parentId,
    required this.createdAt,
  });

  factory UserComment.fromJson(Map<String, dynamic> json) {
    return UserComment(
      id: json['id'],
      quoteId: json['quote_id'],
      userId: json['user_id'],
      content: json['content'],
      parentId: json['parent_id'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at']),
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
    };
  }
}
