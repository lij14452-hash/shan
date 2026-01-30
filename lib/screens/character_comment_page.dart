
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../models/quote.dart';
import '../models/comment.dart';
import '../services/user_service.dart';

class CharacterCommentPage extends StatefulWidget {
  final Quote quote;

  const CharacterCommentPage({super.key, required this.quote});

  @override
  State<CharacterCommentPage> createState() => _CharacterCommentPageState();
}

class _CharacterCommentPageState extends State<CharacterCommentPage> {
  final UserService _userService = UserService();
  CharacterComment? _characterComment;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCharacterComment();
  }

  Future<void> _loadCharacterComment() async {
    try {
      await _userService.init();
      final characterComments =
          await _userService.getCharacterComments(widget.quote.id);
      if (characterComments.isNotEmpty) {
        setState(() {
          _characterComment = characterComments.first;
        });
      }
    } catch (e) {
      if (kDebugMode) print('加载角色评价失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('角色解读'),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quote content
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '"${widget.quote.text}"',
                          style: const TextStyle(
                            fontSize: 18,
                            fontFamily: 'Serif',
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '— ${widget.quote.author}${widget.quote.source.isNotEmpty ? '《${widget.quote.source}》' : ''}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                            fontFamily: 'Serif',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Character comment
                  const Text(
                    '角色解读',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  _characterComment != null
                      ? _buildCharacterComment(_characterComment!)
                      : const Center(
                          child: Text(
                            '暂无角色解读',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildCharacterComment(CharacterComment comment) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.blue.shade100,
                child: Text(
                  comment.characterName.substring(0, 1),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comment.characterName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    comment.characterSource,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            comment.content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              comment.tone,
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue.shade600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              _formatDate(comment.createdAt),
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
