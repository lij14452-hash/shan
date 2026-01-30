class Quote {
  final int id;
  final String text;
  final String author;
  final String source;
  final String category;
  final List<String> tags;
  final int priority;

  Quote({
    required this.id,
    required this.text,
    required this.author,
    required this.source,
    this.category = '励志',
    this.tags = const [],
    this.priority = 1,
  });

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      id: json['id'] ?? 0,
      text: json['text'] ?? '',
      author: json['author'] ?? '未知',
      source: json['source'] ?? '',
      category: json['category'] ?? '励志',
      tags: _parseTags(json['tags']),
      priority: json['priority'] ?? 1,
    );
  }

  static List<String> _parseTags(dynamic tagsData) {
    if (tagsData == null) return [];
    
    if (tagsData is String) {
      // 从数据库读取时：逗号分隔的字符串
      if (tagsData.isEmpty) return [];
      
      // 检查是否是JSON字符串形式的数组（如："[\"人生\", \"现实\"]"）
      if (tagsData.startsWith('[') && tagsData.endsWith(']')) {
        try {
          // 移除首尾引号，然后解析JSON数组
          final cleanTagsData = tagsData.replaceAll('"', '');
          final tagsList = cleanTagsData.substring(1, cleanTagsData.length - 1).split(',');
          return tagsList.map((tag) => tag.trim()).toList();
        } catch (e) {
          // 解析失败，回退到逗号分割
          return tagsData.split(',').map((tag) => tag.trim()).toList();
        }
      }
      
      // 普通逗号分隔的字符串
      return tagsData.split(',').map((tag) => tag.trim()).toList();
    } else if (tagsData is List) {
      // 从 JSON 读取时：字符串列表
      return List<String>.from(tagsData);
    }
    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'source': source,
      'category': category,
      'tags': tags,
      'priority': priority,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'source': source,
      'category': category,
      'tags': tags.join(','),
      'priority': priority,
    };
  }

  factory Quote.fromMap(Map<String, dynamic> map) {
    return Quote(
      id: map['id'] ?? 0,
      text: map['text'] ?? '',
      author: map['author'] ?? '未知',
      source: map['source'] ?? '',
      category: map['category'] ?? '励志',
      tags: _parseTags(map['tags']),
      priority: map['priority'] ?? 1,
    );
  }

  Quote copyWith({
    int? id,
    String? text,
    String? author,
    String? source,
    String? category,
    List<String>? tags,
    int? priority,
  }) {
    return Quote(
      id: id ?? this.id,
      text: text ?? this.text,
      author: author ?? this.author,
      source: source ?? this.source,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      priority: priority ?? this.priority,
    );
  }

  static Quote empty() {
    return Quote(
      id: 0,
      text: '暂无名言内容',
      author: '未知作者',
      source: '',
      category: '励志',
      tags: [],
      priority: 0,
    );
  }
}
