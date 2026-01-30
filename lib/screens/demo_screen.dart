import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../providers/user_provider.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({Key? key}) : super(key: key);

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  List<Comment> comments = [];
  TextEditingController commentController = TextEditingController();
  File? _avatarImage;
  bool isRefreshing = false;

  @override
  void initState() {
    super.initState();
    // 模拟评论数据
    loadComments();
  }

  void loadComments() {
    // 模拟从网络或数据库加载评论
    setState(() {
      comments = [
        Comment(
          id: '1',
          username: '张三',
          avatar: 'https://picsum.photos/id/1005/100/100',
          content: '这是一个很好的应用！',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          isLiked: true,
          likesCount: 12,
          replies: [
            Comment(
              id: '1-1',
              username: '李四',
              avatar: 'https://picsum.photos/id/1012/100/100',
              content: '我也这么认为',
              timestamp: DateTime.now().subtract(const Duration(hours: 1)),
              isLiked: false,
              likesCount: 3,
            ),
          ],
        ),
        Comment(
          id: '2',
          username: '王五',
          avatar: 'https://picsum.photos/id/1025/100/100',
          content: '界面设计得很美观',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          isLiked: false,
          likesCount: 5,
        ),
      ];
    });
  }

  Future<void> _refreshComments() async {
    setState(() {
      isRefreshing = true;
    });
    // 模拟网络请求延迟
    await Future.delayed(const Duration(seconds: 2));
    // 加载新评论
    loadComments();
    setState(() {
      isRefreshing = false;
    });
  }

  void addComment(String content) {
    if (content.isEmpty) return;

    final newComment = Comment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      username: '我',
      avatar: _avatarImage != null
          ? _avatarImage!.path
          : 'https://picsum.photos/id/1001/100/100',
      content: content,
      timestamp: DateTime.now(),
      isLiked: false,
      likesCount: 0,
    );

    setState(() {
      comments.insert(0, newComment);
      commentController.clear();
    });
  }

  void toggleLike(String commentId) {
    setState(() {
      _toggleLikeRecursive(comments, commentId);
    });
  }

  void _toggleLikeRecursive(List<Comment> commentList, String commentId) {
    for (int i = 0; i < commentList.length; i++) {
      if (commentList[i].id == commentId) {
        commentList[i] = commentList[i].copyWith(
          isLiked: !commentList[i].isLiked,
          likesCount: commentList[i].isLiked
              ? commentList[i].likesCount - 1
              : commentList[i].likesCount + 1,
        );
        return;
      }
      if (commentList[i].replies.isNotEmpty) {
        _toggleLikeRecursive(commentList[i].replies, commentId);
      }
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _avatarImage = File(image.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('功能演示'),
        actions: [
          // 用户信息和头像上传
          GestureDetector(
            onTap: _pickImage,
            child: CircleAvatar(
              backgroundImage: _avatarImage != null
                  ? FileImage(_avatarImage!)
                  : const NetworkImage('https://picsum.photos/id/1001/100/100')
                      as ImageProvider,
              radius: 20,
              child: _avatarImage == null
                  ? const Icon(Icons.add_a_photo, size: 18, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // 用户信息编辑
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '用户信息',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    labelText: '昵称',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    // 更新用户昵称
                    userProvider.updateProfile(nickname: value);
                  },
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // 下拉刷新的评论列表
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshComments,
              child: ListView.builder(
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  return CommentWidget(
                    comment: comments[index],
                    onLike: toggleLike,
                    onReply: () {
                      // 处理回复功能
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('回复功能开发中...')),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // 评论输入框
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: commentController,
                    decoration: const InputDecoration(
                      hintText: '写下你的评论...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    maxLines: null,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    addComment(commentController.text);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 评论模型
class Comment {
  final String id;
  final String username;
  final String avatar;
  final String content;
  final DateTime timestamp;
  final bool isLiked;
  final int likesCount;
  final List<Comment> replies;

  Comment({
    required this.id,
    required this.username,
    required this.avatar,
    required this.content,
    required this.timestamp,
    this.isLiked = false,
    this.likesCount = 0,
    this.replies = const [],
  });

  Comment copyWith({
    String? id,
    String? username,
    String? avatar,
    String? content,
    DateTime? timestamp,
    bool? isLiked,
    int? likesCount,
    List<Comment>? replies,
  }) {
    return Comment(
      id: id ?? this.id,
      username: username ?? this.username,
      avatar: avatar ?? this.avatar,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isLiked: isLiked ?? this.isLiked,
      likesCount: likesCount ?? this.likesCount,
      replies: replies ?? this.replies,
    );
  }
}

// 评论组件
class CommentWidget extends StatelessWidget {
  final Comment comment;
  final Function(String) onLike;
  final Function() onReply;

  const CommentWidget({
    Key? key,
    required this.comment,
    required this.onLike,
    required this.onReply,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 评论头部（头像、用户名、时间）
          Row(
            children: [
              CircleAvatar(
                backgroundImage: comment.avatar.startsWith('http')
                    ? NetworkImage(comment.avatar)
                    : FileImage(File(comment.avatar)) as ImageProvider,
                radius: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.username,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _formatTimestamp(comment.timestamp),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // 评论内容
          Padding(
            padding: const EdgeInsets.only(left: 60, top: 8, right: 16),
            child: Text(comment.content),
          ),

          // 评论操作（点赞、回复）
          Padding(
            padding: const EdgeInsets.only(left: 60, top: 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => onLike(comment.id),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        size: 16,
                        color: comment.isLiked ? Colors.red : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${comment.likesCount}',
                        style: TextStyle(
                          fontSize: 14,
                          color: comment.isLiked ? Colors.red : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                GestureDetector(
                  onTap: onReply,
                  child: Row(
                    children: const [
                      Icon(Icons.reply, size: 16, color: Colors.grey),
                      SizedBox(width: 4),
                      Text('回复',
                          style: TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 回复列表
          if (comment.replies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 60, top: 8),
              child: Column(
                children: comment.replies.map((reply) {
                  return CommentWidget(
                    comment: reply,
                    onLike: onLike,
                    onReply: () {},
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return '刚刚';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}小时前';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}天前';
    } else {
      return '${timestamp.month}/${timestamp.day}';
    }
  }
}
