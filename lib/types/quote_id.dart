/// 名言ID类型
/// 用于统一名言ID的表示，支持从int和String转换
class QuoteId {
  final dynamic value;

  const QuoteId._(this.value);

  /// 从int创建QuoteId（适用于SQLite/Hive）
  factory QuoteId.fromInt(int id) {
    return QuoteId._(id);
  }

  /// 从String创建QuoteId（适用于Firebase）
  factory QuoteId.fromString(String id) {
    return QuoteId._(id);
  }

  /// 从dynamic创建QuoteId（适用于泛型情况）
  factory QuoteId.fromDynamic(dynamic id) {
    if (id is int) {
      return QuoteId.fromInt(id);
    } else if (id is String) {
      return QuoteId.fromString(id);
    }
    throw ArgumentError('ID must be either int or String');
  }

  /// 转换为int（如果可能）
  int get asInt {
    if (value is int) {
      return value;
    } else if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    throw StateError('Cannot convert ID to int');
  }

  /// 转换为String
  String get asString {
    return value.toString();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuoteId && other.value == value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'QuoteId($value)';
}
