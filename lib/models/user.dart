class User {
  final int? id;
  final String username;
  final String email;
  final String? nickname;
  final String? avatar;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final DateTime? updatedAt;
  final bool isActive;
  final String avatarColor; // 必须有值

  User({
    this.id,
    required this.username,
    required this.email,
    this.nickname,
    this.avatar,
    required this.createdAt,
    this.lastLoginAt,
    this.updatedAt,
    this.isActive = true,
    this.avatarColor = '#4CAF50', // 默认值
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      nickname: json['nickname'],
      avatar: json['avatar'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(
          json['created_at'] ?? DateTime.now().millisecondsSinceEpoch),
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['last_login_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['updated_at'])
          : null,
      isActive: (json['is_active'] ?? 1) == 1,
      avatarColor: json['avatar_color'] ?? '#4CAF50',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'nickname': nickname,
      'avatar': avatar,
      'created_at': createdAt.millisecondsSinceEpoch,
      'last_login_at': lastLoginAt?.millisecondsSinceEpoch,
      'updated_at': updatedAt?.millisecondsSinceEpoch,
      'is_active': isActive ? 1 : 0,
      'avatar_color': avatarColor,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'nickname': nickname,
      'avatar': avatar,
      'created_at': createdAt.millisecondsSinceEpoch,
      'last_login_at': lastLoginAt?.millisecondsSinceEpoch,
      'updated_at': updatedAt?.millisecondsSinceEpoch,
      'is_active': isActive ? 1 : 0,
      'avatar_color': avatarColor,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      nickname: map['nickname'],
      avatar: map['avatar'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] ?? 0),
      lastLoginAt: map['last_login_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_login_at'])
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updated_at'])
          : null,
      isActive: (map['is_active'] ?? 1) == 1,
      avatarColor: map['avatar_color'] ?? '#4CAF50',
    );
  }

  User copyWith({
    int? id,
    String? username,
    String? email,
    String? nickname,
    String? avatar,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    DateTime? updatedAt,
    bool? isActive,
    String? avatarColor,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      avatarColor: avatarColor ?? this.avatarColor,
    );
  }

  String get displayName => nickname?.isNotEmpty == true ? nickname! : username;
  String get initials =>
      displayName.split(' ').map((name) => name[0]).join('').toUpperCase();
}

class UserPreferences {
  final int? id;
  final int userId;
  final String theme; // 'light', 'dark', 'system'
  final String language; // 'zh-CN', 'en-US'
  final bool enableNotifications;
  final bool enableAnimations;
  final String defaultCategory;
  final bool autoPlay;
  final int autoPlayInterval; // 秒数

  UserPreferences({
    this.id,
    required this.userId,
    this.theme = 'system',
    this.language = 'zh-CN',
    this.enableNotifications = true,
    this.enableAnimations = true,
    this.defaultCategory = '全部',
    this.autoPlay = false,
    this.autoPlayInterval = 30,
  });

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      id: json['id'],
      userId: json['user_id'] ?? 0,
      theme: json['theme'] ?? 'system',
      language: json['language'] ?? 'zh-CN',
      enableNotifications: (json['enable_notifications'] ?? 1) == 1,
      enableAnimations: (json['enable_animations'] ?? 1) == 1,
      defaultCategory: json['default_category'] ?? '全部',
      autoPlay: (json['auto_play'] ?? 0) == 1,
      autoPlayInterval: json['auto_play_interval'] ?? 30,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'theme': theme,
      'language': language,
      'enable_notifications': enableNotifications ? 1 : 0,
      'enable_animations': enableAnimations ? 1 : 0,
      'default_category': defaultCategory,
      'auto_play': autoPlay ? 1 : 0,
      'auto_play_interval': autoPlayInterval,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'theme': theme,
      'language': language,
      'enable_notifications': enableNotifications ? 1 : 0,
      'enable_animations': enableAnimations ? 1 : 0,
      'default_category': defaultCategory,
      'auto_play': autoPlay ? 1 : 0,
      'auto_play_interval': autoPlayInterval,
    };
  }

  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    return UserPreferences(
      id: map['id'],
      userId: map['user_id'] ?? 0,
      theme: map['theme'] ?? 'system',
      language: map['language'] ?? 'zh-CN',
      enableNotifications: (map['enable_notifications'] ?? 1) == 1,
      enableAnimations: (map['enable_animations'] ?? 1) == 1,
      defaultCategory: map['default_category'] ?? '全部',
      autoPlay: (map['auto_play'] ?? 0) == 1,
      autoPlayInterval: map['auto_play_interval'] ?? 30,
    );
  }

  UserPreferences copyWith({
    int? id,
    int? userId,
    String? theme,
    String? language,
    bool? enableNotifications,
    bool? enableAnimations,
    String? defaultCategory,
    bool? autoPlay,
    int? autoPlayInterval,
  }) {
    return UserPreferences(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      theme: theme ?? this.theme,
      language: language ?? this.language,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      enableAnimations: enableAnimations ?? this.enableAnimations,
      defaultCategory: defaultCategory ?? this.defaultCategory,
      autoPlay: autoPlay ?? this.autoPlay,
      autoPlayInterval: autoPlayInterval ?? this.autoPlayInterval,
    );
  }
}

class UserFavorite {
  final int? id;
  final int userId;
  final int quoteId;
  final DateTime createdAt;

  UserFavorite({
    this.id,
    required this.userId,
    required this.quoteId,
    required this.createdAt,
  });

  factory UserFavorite.fromJson(Map<String, dynamic> json) {
    return UserFavorite(
      id: json['id'],
      userId: json['user_id'],
      quoteId: json['quote_id'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'quote_id': quoteId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'quote_id': quoteId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory UserFavorite.fromMap(Map<String, dynamic> map) {
    return UserFavorite(
      id: map['id'],
      userId: map['user_id'] ?? 0,
      quoteId: map['quote_id'] ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] ?? 0),
    );
  }
}

class UserReadingHistory {
  final int? id;
  final int userId;
  final int quoteId;
  final DateTime readAt;
  final int readingDuration; // 秒数

  UserReadingHistory({
    this.id,
    required this.userId,
    required this.quoteId,
    required this.readAt,
    this.readingDuration = 0,
  });

  factory UserReadingHistory.fromJson(Map<String, dynamic> json) {
    return UserReadingHistory(
      id: json['id'],
      userId: json['user_id'],
      quoteId: json['quote_id'],
      readAt: DateTime.fromMillisecondsSinceEpoch(json['read_at']),
      readingDuration: json['reading_duration'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'quote_id': quoteId,
      'read_at': readAt.millisecondsSinceEpoch,
      'reading_duration': readingDuration,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'quote_id': quoteId,
      'read_at': readAt.millisecondsSinceEpoch,
      'reading_duration': readingDuration,
    };
  }

  factory UserReadingHistory.fromMap(Map<String, dynamic> map) {
    return UserReadingHistory(
      id: map['id'],
      userId: map['user_id'] ?? 0,
      quoteId: map['quote_id'] ?? 0,
      readAt: DateTime.fromMillisecondsSinceEpoch(map['read_at'] ?? 0),
      readingDuration: map['reading_duration'] ?? 0,
    );
  }
}
