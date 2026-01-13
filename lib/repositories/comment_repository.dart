import '../models/comment.dart';

abstract class CommentRepository {
  // 初始化相关
  Future<void> init();
  Future<void> initAndMigrate();
  Future<bool> isDatabaseConnected();
  Future<bool> testBasicOperation();

  // 角色评价相关
  Future<List<CharacterComment>> getCharacterComments(int quoteId);
  Future<void> addCharacterComment(CharacterComment comment);
  Future<void> deleteCharacterComment(int commentId);

  // 用户评论相关
  Future<List<UserComment>> getUserComments(int quoteId);
  Future<List<UserComment>> getReplies(int commentId);
  Future<void> addUserComment(UserComment comment);
  Future<void> deleteUserComment(int commentId);
}
