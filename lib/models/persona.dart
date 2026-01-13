class Persona {
  final String id;
  final String displayName;
  final String? description;
  final String? toneStyle;
  final String? systemPrompt;
  final DateTime? createdAt;

  Persona({
    required this.id,
    required this.displayName,
    this.description,
    this.toneStyle,
    this.systemPrompt,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'display_name': displayName,
      'description': description,
      'tone_style': toneStyle,
      'system_prompt': systemPrompt,
      'created_at': createdAt?.millisecondsSinceEpoch ?? 0,
    };
  }

  static Persona fromMap(Map<String, dynamic> map) {
    return Persona(
      id: map['id'] as String,
      displayName: map['display_name'] as String,
      description: map['description'] as String?,
      toneStyle: map['tone_style'] as String?,
      systemPrompt: map['system_prompt'] as String?,
      createdAt: map['created_at'] != null && map['created_at'] != 0
          ? DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int)
          : null,
    );
  }
}