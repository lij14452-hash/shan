class PersonaAnalysis {
  final int? id;
  final int quoteId;
  final String personaId;
  final String content;
  final String modelVersion;
  final DateTime? createdAt;

  PersonaAnalysis({
    this.id,
    required this.quoteId,
    required this.personaId,
    required this.content,
    this.modelVersion = '1.0',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'quote_id': quoteId,
      'persona_id': personaId,
      'content': content,
      'model_version': modelVersion,
      'created_at': createdAt?.millisecondsSinceEpoch ?? 0,
    };
  }

  static PersonaAnalysis fromMap(Map<String, dynamic> map) {
    return PersonaAnalysis(
      id: map['id'] as int?,
      quoteId: map['quote_id'] as int,
      personaId: map['persona_id'] as String,
      content: map['content'] as String,
      modelVersion: map['model_version'] as String,
      createdAt: map['created_at'] != null && map['created_at'] != 0
          ? DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int)
          : null,
    );
  }
}