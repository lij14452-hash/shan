/// 用户ID类型
/// 用于统一用户ID的表示，支持从int和String转换
class UserId {
  final dynamic value;

  const UserId._(this.value);

  /// 从int创建UserId（适用于SQLite/Hive）
  factory UserId.fromInt(int id) {
    return UserId._(id);
  }

  /// 从String创建UserId（适用于Firebase）
  factory UserId.fromString(String id) {
    return UserId._(id);
  }

  /// 从dynamic创建UserId（适用于泛型情况）
  factory UserId.fromDynamic(dynamic id) {
    if (id is int) {
      return UserId.fromInt(id);
    } else if (id is String) {
      return UserId.fromString(id);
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
    return other is UserId && other.value == value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'UserId($value)';
}
