import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/comment.dart';
import '../models/quote.dart';
import 'comment_page.dart';

// 消息通知模型
class ReplyMessage {
  final int id;
  final String fromUserName;
  final String replyContent;
  final String? originalComment;
  final String sentenceText;
  final int quoteId;
  final DateTime time;

  ReplyMessage({
    required this.id,
    required this.fromUserName,
    required this.replyContent,
    this.originalComment,
    required this.sentenceText,
    required this.quoteId,
    required this.time,
  });

  factory ReplyMessage.fromUserComment(UserComment comment) {
    return ReplyMessage(
      id: comment.id!,
      fromUserName: comment.userName ?? '用户',
      replyContent: comment.content,
      originalComment: null, // 需要从后端获取原评论内容
      sentenceText: '', // 需要从后端获取句子内容
      quoteId: comment.quoteId,
      time: comment.createdAt,
    );
  }
}

class RepliesScreen extends StatefulWidget {
  const RepliesScreen({super.key});

  @override
  State<RepliesScreen> createState() => _RepliesScreenState();
}

class _RepliesScreenState extends State<RepliesScreen> {
  List<ReplyMessage> _replyMessages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReplies();
  }

  Future<void> _loadReplies() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final replies = await userProvider.getReceivedReplies();

    // 转换为 ReplyMessage 列表
    final messages = replies
        .map((comment) => ReplyMessage.fromUserComment(comment))
        .toList();

    setState(() {
      _replyMessages = messages;
      _isLoading = false;
    });
  }

  // 处理回复
  void _handleReply(ReplyMessage message) {
    // 导航到对应句子的评论页面
    final quote = Quote(
      id: message.quoteId,
      text: message.sentenceText,
      author: '',
      source: '',
      category: '',
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommentPage(quote: quote),
      ),
    );
  }

  // 构建回复项
  Widget _buildReplyItem(ReplyMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一行：用户信息
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue.shade100,
                child: Text(
                  message.fromUserName.isNotEmpty
                      ? message.fromUserName[0]
                      : '用',
                  style: const TextStyle(fontSize: 14, color: Colors.blue),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                message.fromUserName,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(width: 8),
              Text(
                "回复了你",
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const Spacer(),
              Text(
                '${message.time.month}月${message.time.day}日',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 第二行：回复的内容
          Text(
            message.replyContent,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 12),
          // 第三行：你的原内容（灰色引用块）
          if (message.originalComment != null &&
              message.originalComment!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border(
                    left: BorderSide(color: Colors.grey.shade200, width: 3)),
              ),
              child: Text(
                '${message.originalComment}',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 13, height: 1.4),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          // 关联的句子
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              message.sentenceText.isNotEmpty ? message.sentenceText : '关联句子',
              style: TextStyle(
                color: Colors.blue.shade700,
                fontSize: 13,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // 底部操作栏
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: () => _handleReply(message),
                child: const Text('查看详情'),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _handleReply(message),
                child: const Text('回复'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: RefreshIndicator(
        onRefresh: _loadReplies,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _replyMessages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.reply_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '还没有人回复你的评论',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '去首页发表评论，等待他人的回复吧',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _replyMessages.length,
                    itemBuilder: (context, index) {
                      final message = _replyMessages[index];
                      return _buildReplyItem(message);
                    },
                  ),
      ),
    );
  }
}
