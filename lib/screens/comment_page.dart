import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../models/quote.dart';
import '../models/comment.dart';
import '../services/user_service.dart';
import '../providers/user_provider.dart';

class CommentPage extends StatefulWidget {
  final Quote quote;

  const CommentPage({super.key, required this.quote});

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final UserService _userService = UserService();
  List<UserComment> _userComments = [];
  CharacterComment? _characterComment;
  bool _isLoading = true;
  bool _isSubmitting = false;

  // 回复相关状态
  UserComment? _replyTarget; // 当前回复的目标对象
  Map<int, List<UserComment>> _repliesMap = {}; // 存储每个评论的回复列表
  Set<int> _expandedComments = {}; // 存储展开的评论ID

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    try {
      // 初始化用户服务
      await _userService.init();

      // 加载角色评价
      final characterComments =
          await _userService.getCharacterComments(widget.quote.id);
      if (characterComments.isNotEmpty) {
        _characterComment = characterComments.first;
      }

      // 加载用户评论
      _userComments = await _userService.getUserComments(widget.quote.id);

      // 加载每个主评论的回复
      for (var comment in _userComments) {
        if (comment.id != null) {
          final replies = await _userService.getReplies(comment.id!);
          _repliesMap[comment.id!] = replies;
        }
      }
    } catch (e) {
      if (kDebugMode) print('加载评论失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 开始回复
  void _startReply(UserComment target) {
    setState(() {
      _replyTarget = target;
    });
    _focusNode.requestFocus();
  }

  // 取消回复
  void _cancelReply() {
    setState(() {
      _replyTarget = null;
      _commentController.clear();
    });
    _focusNode.unfocus();
  }

  // 切换展开/收起回复
  void _toggleReplies(int commentId) async {
    if (_expandedComments.contains(commentId)) {
      setState(() {
        _expandedComments.remove(commentId);
      });
    } else {
      // 如果还没有加载回复，先加载
      if (!_repliesMap.containsKey(commentId)) {
        try {
          final replies = await _userService.getReplies(commentId);
          setState(() {
            _repliesMap[commentId] = replies;
            _expandedComments.add(commentId);
          });
        } catch (e) {
          if (kDebugMode) print('加载回复失败: $e');
        }
      } else {
        setState(() {
          _expandedComments.add(commentId);
        });
      }
    }
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      // 打印登录状态和用户信息
      if (kDebugMode) {
        print('当前用户登录状态: ${_userService.isLoggedIn}');
        print('当前用户: ${_userService.currentUser?.username}');
        print('Token 存在: ${_userService.currentUser != null}');
        print('回复目标: ${_replyTarget?.id}');
      }

      // 检查用户是否登录
      if (!_userService.isLoggedIn) {
        if (kDebugMode) print('提交评论失败: 用户未登录');
        // 显示登录提示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('请先登录后再发表评论'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      bool success;
      if (_replyTarget != null) {
        // 回复评论
        success = await _userService.addReply(
          _replyTarget!.id!,
          widget.quote.id,
          content,
        );
      } else {
        // 发表新评论
        success = await _userService.addUserComment(widget.quote.id, content);
      }

      if (success) {
        _commentController.clear();
        _cancelReply(); // 清空回复状态
        await _loadComments(); // 刷新评论列表
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_replyTarget != null ? '回复成功' : '评论发布成功'),
              duration: Duration(seconds: 1),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('评论发布失败，请稍后重试'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) print('提交评论失败: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('评论发布失败: ${e.toString()}'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        // 确保 userProvider 是 UserProvider 类型
        final provider = userProvider as UserProvider;
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text('评论'),
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.black),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quote title
                  Text(
                    widget.quote.text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Serif',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '— ${widget.quote.author}${widget.quote.source.isNotEmpty ? '《${widget.quote.source}》' : ''}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontFamily: 'Serif',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Character comment
                  if (_characterComment != null) ...[
                    const Text(
                      '角色解读',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_characterComment!.characterName} · ${_characterComment!.characterSource}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _characterComment!.content,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _characterComment!.tone,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // User comments header
                  const Text(
                    '用户评论',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Comments list
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _userComments.isEmpty
                            ? const Center(
                                child: Text(
                                  '暂无评论，快来发表你的看法吧！',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.builder(
                                itemCount: _userComments.length,
                                itemBuilder: (context, index) {
                                  final comment = _userComments[index];
                                  // 只显示主评论（parentId为null的）
                                  if (comment.parentId != null) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCommentItem(comment, provider),
                                      // 显示回复列表
                                      if (_expandedComments
                                              .contains(comment.id) &&
                                          _repliesMap.containsKey(comment.id))
                                        ...(_repliesMap[comment.id] ?? []).map(
                                            (reply) => _buildReplyItem(
                                                reply, provider)),
                                      // 展开/收起回复按钮
                                      if (_repliesMap.containsKey(comment.id) &&
                                          (_repliesMap[comment.id] ?? [])
                                              .isNotEmpty)
                                        GestureDetector(
                                          onTap: () =>
                                              _toggleReplies(comment.id!),
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                                left: 60, top: 4, bottom: 8),
                                            child: Text(
                                              _expandedComments
                                                      .contains(comment.id)
                                                  ? '收起回复'
                                                  : '${_repliesMap[comment.id]?.length ?? 0} 条回复',
                                              style: TextStyle(
                                                color: Colors.blue,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                  ),

                  // Comment input
                  Container(
                    // 使用 Padding 避开键盘，防止 Bottom Overflowed
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom,
                      top: 8,
                      left: 8,
                      right: 8,
                    ),
                    color: Colors.white,
                    child: Material(
                      // 解决 No Material widget found
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 回复提示条
                          if (_replyTarget != null)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              color: Colors.grey.shade100,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Row(
                                children: [
                                  const Icon(Icons.reply,
                                      size: 16, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '回复 @${_replyTarget!.userName ?? "用户"}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _cancelReply,
                                    child: const Icon(Icons.close,
                                        size: 16, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          Row(
                            children: [
                              // 显示当前用户头像
                              if (provider.isLoggedIn &&
                                  provider.currentUser != null) ...[
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(int.parse(
                                      provider.currentUser!.avatarColor
                                          .replaceAll('#', '')
                                          .padLeft(8, 'FF'),
                                      radix: 16,
                                    )),
                                    image: provider.currentUser!.avatar != null
                                        ? DecorationImage(
                                            image: provider.currentUser!.avatar!
                                                    .startsWith('http')
                                                ? NetworkImage(
                                                    '${provider.currentUser!.avatar}?t=${DateTime.now().millisecondsSinceEpoch}')
                                                : FileImage(File(provider
                                                    .currentUser!
                                                    .avatar!)) as ImageProvider,
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child: provider.currentUser!.avatar == null
                                      ? Center(
                                          child: Text(
                                            provider.currentUser!.initials,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: TextField(
                                  controller: _commentController,
                                  focusNode: _focusNode,
                                  onSubmitted: (_) => _submitComment(),
                                  decoration: InputDecoration(
                                    hintText: _replyTarget == null
                                        ? '写下你的评论...'
                                        : '回复内容...',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                  ),
                                  maxLines: 3,
                                  minLines: 1,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: _isSubmitting ? null : _submitComment,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: _isSubmitting
                                        ? Colors.grey
                                        : Colors.blue,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: _isSubmitting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : const Icon(
                                          Icons.send,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommentItem(UserComment comment, UserProvider provider) {
    // 假设评论中有用户信息，这里暂时使用当前登录用户的信息
    // 实际项目中，应该从评论数据中获取用户信息
    final currentUser = provider.currentUser;
    final userName = comment.userName ??
        currentUser?.nickname ??
        currentUser?.username ??
        '用户';
    final avatarColor = currentUser?.avatarColor ?? '#4CAF50';
    final avatarUrl = currentUser?.avatar;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户头像
          Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(int.parse(
                avatarColor.replaceAll('#', '').padLeft(8, 'FF'),
                radix: 16,
              )),
              image: avatarUrl != null
                  ? DecorationImage(
                      image: avatarUrl.startsWith('http')
                          ? NetworkImage(
                              '$avatarUrl?t=${DateTime.now().millisecondsSinceEpoch}')
                          : FileImage(File(avatarUrl)) as ImageProvider,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: avatarUrl == null
                ? Center(
                    child: Text(
                      userName.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : null,
          ),
          // 评论内容
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(comment.content),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      _formatDate(comment.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _startReply(comment),
                      child: const Text(
                        '回复',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyItem(UserComment reply, UserProvider provider) {
    final currentUser = provider.currentUser;
    final userName = reply.userName ??
        currentUser?.nickname ??
        currentUser?.username ??
        '用户';
    final avatarColor = currentUser?.avatarColor ?? '#4CAF50';
    final avatarUrl = currentUser?.avatar;

    return Padding(
      padding: const EdgeInsets.only(left: 52, top: 8, right: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 用户头像（较小）
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(int.parse(
                  avatarColor.replaceAll('#', '').padLeft(8, 'FF'),
                  radix: 16,
                )),
                image: avatarUrl != null
                    ? DecorationImage(
                        image: avatarUrl.startsWith('http')
                            ? NetworkImage(
                                '$avatarUrl?t=${DateTime.now().millisecondsSinceEpoch}')
                            : FileImage(File(avatarUrl)) as ImageProvider,
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: avatarUrl == null
                  ? Center(
                      child: Text(
                        userName.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : null,
            ),
            // 回复内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      if (reply.parentId != null) ...[
                        const SizedBox(width: 4),
                        const Text(
                          '回复',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reply.content,
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _formatDate(reply.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => _startReply(reply),
                        child: const Text(
                          '回复',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
