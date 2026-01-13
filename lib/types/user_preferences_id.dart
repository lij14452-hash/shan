/// 用户偏好设置ID类型
/// 用于统一用户偏好设置ID的表示，支持从int和String转换
class UserPreferencesId {
  final dynamic value;

  const UserPreferencesId._(this.value);

  /// 从int创建UserPreferencesId（适用于SQLite/Hive）
  factory UserPreferencesId.fromInt(int id) {
    return UserPreferencesId._(id);
  }

  /// 从String创建UserPreferencesId（适用于Firebase）
  factory UserPreferencesId.fromString(String id) {
    return UserPreferencesId._(id);
  }

  /// 从dynamic创建UserPreferencesId（适用于泛型情况）
  factory UserPreferencesId.fromDynamic(dynamic id) {
    if (id is int) {
      return UserPreferencesId.fromInt(id);
    } else if (id is String) {
      return UserPreferencesId.fromString(id);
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
    return other is UserPreferencesId && other.value == value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'UserPreferencesId($value)';
}
