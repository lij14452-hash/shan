import 'dart:io';

import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../packages/screenshot/screenshot.dart';

import 'package:path_provider/path_provider.dart';
import '../models/quote.dart';
import '../screens/comment_page.dart';
import '../services/su_shi_ai_service.dart';
import '../services/yan_su_ai_service.dart';
import '../services/user_service.dart';
import '../providers/ai_content_provider.dart';

enum QuoteCardStyle {
  fullscreen, // 全屏卡片（用于HomeScreen）
  grid, // 网格卡片（用于SentencesListScreen）
}

class QuoteCard extends StatefulWidget {
  final Quote quote;
  final VoidCallback onTap;
  final VoidCallback? onPrevious;
  final VoidCallback onFavorite;
  final VoidCallback onCharacterView;
  final bool isFavorite;
  final QuoteCardStyle style;
  final Color? textColor;

  const QuoteCard({
    super.key,
    required this.quote,
    required this.onTap,
    this.onPrevious,
    required this.onFavorite,
    required this.onCharacterView,
    this.isFavorite = false,
    this.style = QuoteCardStyle.fullscreen,
    this.textColor,
  });

  @override
  State<QuoteCard> createState() => _QuoteCardState();
}

class _QuoteCardState extends State<QuoteCard>
    with SingleTickerProviderStateMixin {
  bool _showComments = false;
  bool _showCharacterView = false;
  bool _showYansuComment = false;
  bool _isLoadingCharacterView = false;
  bool _isLoadingYansuComment = false;
  bool _isSubmitting = false;
  bool _isLoadingComments = false;
  int _commentCount = 0;
  String? _characterView;
  String? _yansuComment;
  AnimationController? _breathingController;
  Animation<double>? _breathingAnimation;
  final TextEditingController _commentController = TextEditingController();
  List<Map<String, dynamic>> _localComments = [];

  // 截图控制器
  final ScreenshotController _screenshotController = ScreenshotController();
  // 言溯AI服务
  final YanSuAIService _yanSuAIService = YanSuAIService();
  // 苏轼AI服务
  final SuShiAIService _suShiAIService = SuShiAIService();
  // 用户服务
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    // 初始化呼吸动画控制器
    _breathingController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _breathingAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _breathingController!, curve: Curves.easeInOut),
    );
    // 初始化时加载评论，确保评论永久显示在相应的句子中
    _loadComments();
  }

  @override
  void dispose() {
    _breathingController?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant QuoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 当quote改变时，重置评论相关状态并重新加载评论
    if (oldWidget.quote.id != widget.quote.id) {
      setState(() {
        _showComments = false;
        _commentCount = 0;
        _localComments = [];
        _isLoadingComments = false;
        _isSubmitting = false;
        _commentController.clear();
        // 重置言溯点评状态，切换到下一页时自动收起
        _showYansuComment = false;
        _isLoadingYansuComment = false;
        _yansuComment = null;
        // 重置你的小苏状态，切换到下一页时自动收起
        _showCharacterView = false;
        _isLoadingCharacterView = false;
        _characterView = null;
      });
      // 重新加载新句子的评论
      _loadComments();
    }
  }

  // 收藏名言
  void _onSave() {
    widget.onFavorite();
  }

  // 获取言溯点评
  void _getYansuComment() async {
    setState(() {
      _isLoadingYansuComment = true;
      _showYansuComment = true;
      _yansuComment = ''; // 清空之前的点评
    });

    // 启动呼吸动画
    _breathingController?.forward();

    try {
      final aiContentProvider =
          Provider.of<AIContentProvider>(context, listen: false);
      await aiContentProvider.generateYansuComment(
        quote: widget.quote.text,
        onStreamData: (chunk) {
          if (mounted) {
            setState(() {
              _yansuComment = (_yansuComment ?? '') + chunk;
            });
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('获取言溯点评失败: $e');
      }
      setState(() {
        _yansuComment = '抱歉，暂时无法获取言溯点评。请稍后再试。';
      });
    } finally {
      setState(() {
        _isLoadingYansuComment = false;
      });
      // 停止呼吸动画
      _breathingController?.reverse();
    }
  }

  // 获取角色解读（保留兼容）
  void _getCharacterView() async {
    setState(() {
      _isLoadingCharacterView = true;
      _showCharacterView = true;
      _characterView = ''; // 清空之前的解读
    });

    // 启动呼吸动画
    _breathingController?.forward();

    try {
      final aiContentProvider =
          Provider.of<AIContentProvider>(context, listen: false);
      await aiContentProvider.generateCharacterView(
        quote: widget.quote.text,
        onStreamData: (chunk) {
          if (mounted) {
            setState(() {
              _characterView = (_characterView ?? '') + chunk;
            });
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('获取角色解读失败: $e');
      }
      setState(() {
        _characterView = '抱歉，暂时无法获取角色解读。请稍后再试。';
      });
    } finally {
      setState(() {
        _isLoadingCharacterView = false;
      });
      // 停止呼吸动画
      _breathingController?.reverse();
    }
  }

  // 获取苏轼对这句话的看法
  void _getSuShiView() async {
    setState(() {
      _isLoadingCharacterView = true;
      _showCharacterView = true;
      _characterView = ''; // 清空之前的解读
    });

    // 启动呼吸动画
    _breathingController?.forward();

    try {
      // 调用苏轼AI服务获取看法
      final result = await _suShiAIService.getSushiComment(widget.quote.text);
      if (result != null) {
        setState(() {
          _characterView = result;
        });
      } else {
        setState(() {
          _characterView = '老夫今日思绪万千，改日再与君细谈此句。';
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('获取苏轼看法失败: $e');
      }
      setState(() {
        _characterView = '抱歉，暂时无法获取苏轼的看法。请稍后再试。';
      });
    } finally {
      setState(() {
        _isLoadingCharacterView = false;
      });
      // 停止呼吸动画
      _breathingController?.reverse();
    }
  }

  // 加载评论列表
  void _loadComments() async {
    // 打印调试信息
    if (kDebugMode) {
      print('=== 加载评论开始 ===');
      print('句子ID: ${widget.quote.id}');
      print('句子内容: ${widget.quote.text}');
    }

    setState(() {
      _isLoadingComments = true;
      // 重置评论列表，确保不会累积之前的评论
      _localComments = [];
      _commentCount = 0;
    });

    try {
      final comments = await _userService.getUserComments(widget.quote.id);

      // 打印调试信息
      if (kDebugMode) {
        print('加载到的评论数量: ${comments.length}');
        for (var i = 0; i < comments.length; i++) {
          print('评论 $i: ${comments[i].content}');
        }
      }

      setState(() {
        _commentCount = comments.length;
        _localComments = comments
            .map((comment) => {
                  'username': comment.userName ?? '用户', // 显示用户名
                  'userAvatar': comment.userAvatar, // 显示用户头像
                  'content': comment.content,
                  'createdAt': comment.createdAt,
                })
            .toList();
      });

      // 当没有评论时，自动触发言溯 AI 生成第一条点评
      if (comments.isEmpty && _showComments) {
        _getYansuComment();
      }
    } catch (e) {
      if (kDebugMode) {
        print('加载评论失败: $e');
      }
    } finally {
      setState(() {
        _isLoadingComments = false;
      });
    }
  }

  // 提交评论
  void _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    // 打印调试信息
    if (kDebugMode) {
      print('=== 提交评论开始 ===');
      print('句子ID: ${widget.quote.id}');
      print('句子内容: ${widget.quote.text}');
      print('评论内容: $content');
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final success =
          await _userService.addUserComment(widget.quote.id, content);

      // 打印调试信息
      if (kDebugMode) {
        print('评论提交结果: $success');
      }

      if (success) {
        // 评论成功，清空输入框
        _commentController.clear();
        // 显示成功提示
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('评论发布成功')),
        );
        // 刷新本地评论列表
        _loadComments();
      } else {
        // 评论失败
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('评论发布失败，请稍后重试')),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('提交评论失败: $e');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('评论发布失败，请稍后重试')),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onVerticalDragEnd: widget.style == QuoteCardStyle.fullscreen
          ? (details) {
              // 仅在全屏模式下启用滑动手势
              if (widget.onPrevious != null &&
                  details.primaryVelocity != null) {
                if (details.primaryVelocity! < 0) {
                  // 向上滑动
                  widget.onPrevious!();
                } else if (details.primaryVelocity! > 0) {
                  // 向下滑动
                  widget.onTap();
                }
              }
            }
          : null,
      child: widget.style == QuoteCardStyle.fullscreen
          ? Center(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.9,
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                  minWidth: 300,
                  minHeight: 350, // 降低最小高度要求，避免与maxHeight冲突
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: (child, animation) {
                    final scaleAnim =
                        Tween<double>(begin: 0.9, end: 1.0).animate(animation);
                    final fadeAnim = animation;
                    return FadeTransition(
                      opacity: fadeAnim,
                      child: ScaleTransition(scale: scaleAnim, child: child),
                    );
                  },
                  child: _buildCardContent(
                    key: ValueKey(widget.quote.id), // 必须不同，AnimatedSwitcher 才切换
                  ),
                ),
              ),
            )
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, animation) {
                final scaleAnim =
                    Tween<double>(begin: 0.9, end: 1.0).animate(animation);
                final fadeAnim = animation;
                return FadeTransition(
                  opacity: fadeAnim,
                  child: ScaleTransition(scale: scaleAnim, child: child),
                );
              },
              child: _buildCardContent(
                key: ValueKey(widget.quote.id), // 必须不同，AnimatedSwitcher 才切换
              ),
            ),
    );
  }

  Widget _buildCardContent({required Key key}) {
    final textColor = widget.textColor ?? const Color(0xFF333333);
    final secondaryTextColor =
        widget.textColor?.withOpacity(0.8) ?? const Color(0xFF666666);

    return Screenshot(
      controller: _screenshotController,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: widget.style == QuoteCardStyle.fullscreen
                ? BorderRadius.circular(24)
                : BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                key: key,
                decoration: BoxDecoration(
                  color: widget.textColor != null
                      ? Colors.white.withOpacity(0.1)
                      : Colors.white.withOpacity(0.9),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                  ),
                  borderRadius: widget.style == QuoteCardStyle.fullscreen
                      ? BorderRadius.circular(24)
                      : BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius:
                          widget.style == QuoteCardStyle.fullscreen ? 20 : 10,
                      spreadRadius:
                          widget.style == QuoteCardStyle.fullscreen ? 5 : 2,
                    ),
                  ],
                ),
                padding: widget.style == QuoteCardStyle.fullscreen
                    ? const EdgeInsets.all(32)
                    : const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '"${widget.quote.text}"',
                            style: TextStyle(
                              fontSize:
                                  widget.style == QuoteCardStyle.fullscreen
                                      ? 24
                                      : 18,
                              fontFamily: 'Serif',
                              color: textColor,
                              height: widget.style == QuoteCardStyle.fullscreen
                                  ? 1.8
                                  : 1.5,
                              shadows: widget.textColor != null
                                  ? [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.5),
                                        offset: Offset(1, 1),
                                        blurRadius: 2,
                                      ),
                                    ]
                                  : null,
                            ),
                            textAlign: TextAlign.center,
                            // 取消maxLines限制，让文字完全显示
                            maxLines: null,
                            overflow: null,
                          ),
                          SizedBox(
                              height: widget.style == QuoteCardStyle.fullscreen
                                  ? 32
                                  : 12),
                          Text(
                            '— ${widget.quote.author}${widget.quote.source.isNotEmpty ? '《${widget.quote.source}》' : ''}',
                            style: TextStyle(
                              fontSize:
                                  widget.style == QuoteCardStyle.fullscreen
                                      ? 16
                                      : 14,
                              fontFamily: 'Serif',
                              color: secondaryTextColor,
                              fontStyle: FontStyle.italic,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: widget.style == QuoteCardStyle.fullscreen
                                ? null
                                : 1,
                            overflow: widget.style == QuoteCardStyle.fullscreen
                                ? null
                                : TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      SizedBox(
                          height: widget.style == QuoteCardStyle.fullscreen
                              ? 24
                              : 12),
                      _buildActionBar(),
                      SizedBox(
                          height: widget.style == QuoteCardStyle.fullscreen
                              ? 12
                              : 8),

                      // 评论区展开
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: _showComments
                            ? _buildCommentSection()
                            : const SizedBox(),
                      ),

                      // 角色解读区展开
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: _showCharacterView
                            ? _buildCharacterViewSection()
                            : const SizedBox(),
                      ),

                      // 言溯点评区展开
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: _showYansuComment
                            ? _buildYansuCommentSection()
                            : const SizedBox(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // 添加水印
          Positioned(
            right: 8,
            bottom: 8,
            child: Text(
              "SentenSense",
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.8),
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    blurRadius: 2,
                    color: Colors.black.withOpacity(0.5),
                    offset: const Offset(1, 1),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 构建评论区
  Widget _buildCommentSection() {
    final textColor = widget.textColor ?? const Color(0xFF333333);
    final secondaryTextColor =
        widget.textColor?.withOpacity(0.8) ?? const Color(0xFF666666);
    final commentBgColor = widget.textColor != null
        ? Colors.grey[800]?.withOpacity(0.5)
        : Colors.grey[50];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: commentBgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      constraints: const BoxConstraints(maxHeight: 300),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '评论区',
              style: TextStyle(
                fontSize: widget.style == QuoteCardStyle.fullscreen ? 16 : 14,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),

            // 评论列表
            if (_isLoadingComments)
              Center(
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: textColor),
              )
            else if (_localComments.isEmpty)
              Text(
                '暂无评论，快来发表你的看法吧！',
                style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: secondaryTextColor,
                ),
              )
            else
              Column(
                children: _localComments
                    .map((comment) => _buildCommentItem(
                          comment['username'] as String,
                          comment['content'] as String,
                          userAvatar: comment['userAvatar'] as String?,
                        ))
                    .toList(),
              ),

            // 查看更多评论
            GestureDetector(
              onTap: () {
                // 跳转到评论详情页
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CommentPage(quote: widget.quote),
                  ),
                );
              },
              child: Text(
                '查看更多评论',
                style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: Colors.blue.shade400,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // 评论输入框
            TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: '写下你的评论...',
                hintStyle: TextStyle(color: secondaryTextColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: secondaryTextColor),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                suffixIcon: IconButton(
                  icon: _isSubmitting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.blue)))
                      : Icon(Icons.send, color: textColor),
                  onPressed: _isSubmitting ? null : _submitComment,
                  iconSize: 18,
                ),
              ),
              maxLines: 2,
              style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: textColor),
            ),
          ],
        ),
      ),
    );
  }

  // 构建评论项
  Widget _buildCommentItem(String username, String content,
      {String? userAvatar}) {
    final textColor = widget.textColor ?? const Color(0xFF333333);
    final secondaryTextColor =
        widget.textColor?.withOpacity(0.8) ?? const Color(0xFF666666);
    final avatarBgColor =
        widget.textColor != null ? Colors.grey[700] : Colors.grey[200];
    final avatarTextColor =
        widget.textColor != null ? Colors.grey[300] : Colors.grey[600];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户头像
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: avatarBgColor,
              borderRadius: BorderRadius.circular(16),
              image: userAvatar != null && userAvatar.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(userAvatar),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: userAvatar == null || userAvatar.isEmpty
                ? Center(
                    child: Text(
                      username.isNotEmpty ? username[0] : 'U',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: avatarTextColor,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          // 评论内容
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: TextStyle(
                    fontSize:
                        widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                    fontWeight: FontWeight.bold,
                    color: secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: TextStyle(
                    fontSize:
                        widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                    color: textColor,
                    height: 1.5,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建角色解读区
  Widget _buildCharacterViewSection() {
    final textColor = widget.textColor ?? const Color(0xFF333333);
    final secondaryTextColor =
        widget.textColor?.withOpacity(0.8) ?? const Color(0xFF666666);
    final sectionBgColor = widget.textColor != null
        ? Colors.blue[900]?.withOpacity(0.3)
        : Colors.blue[50];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: sectionBgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      constraints: const BoxConstraints(maxHeight: 200),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '你的小苏',
              style: TextStyle(
                fontSize: widget.style == QuoteCardStyle.fullscreen ? 16 : 14,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoadingCharacterView)
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _breathingAnimation!,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _breathingAnimation!.value,
                        child: Icon(Icons.lightbulb_outline, color: textColor),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'AI 正在思考...',
                    style: TextStyle(
                      fontSize:
                          widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                      color: secondaryTextColor,
                    ),
                  ),
                ],
              )
            else if (_characterView != null)
              Text(
                _characterView!,
                style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: secondaryTextColor,
                  height: 1.5,
                ),
              )
            else
              Text(
                '点击上方的"你的小苏"按钮获取苏轼对这句话的看法',
                style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: secondaryTextColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 构建言溯点评区
  Widget _buildYansuCommentSection() {
    final textColor = widget.textColor ?? const Color(0xFF333333);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // 使用半透明深蓝色，契合言溯冷静神秘的人设
        color: Colors.blue[900]?.withOpacity(0.7),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
      ),
      constraints: const BoxConstraints(maxHeight: 300),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: Colors.blueAccent, size: 20),
                SizedBox(width: 8),
                Text("言溯点评",
                    style: TextStyle(
                        color: Colors.white70, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 12),
            if (_isLoadingYansuComment)
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _breathingAnimation!,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _breathingAnimation!.value,
                        child: Icon(Icons.lightbulb_outline,
                            color: Colors.blueAccent),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'AI 正在思考...',
                    style: TextStyle(
                      fontSize:
                          widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              )
            else if (_yansuComment != null)
              Text(
                _yansuComment!,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.5,
                  letterSpacing: 1.1,
                ),
              )
            else
              Text(
                '点击上方的"言溯点评"按钮获取麻辣点评',
                style: TextStyle(
                  fontSize: widget.style == QuoteCardStyle.fullscreen ? 14 : 12,
                  color: Colors.white70,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBar() {
    final textColor = widget.textColor ?? const Color(0xFF333333);

    final actionIcons = <_ActionIcon>[
      if (widget.style == QuoteCardStyle.fullscreen &&
          widget.onPrevious != null)
        _ActionIcon(
          icon: Icons.arrow_back,
          label: '上一个',
          color: textColor,
          onTap: widget.onPrevious!,
          size: widget.style == QuoteCardStyle.fullscreen ? 28 : 18,
          fontSize: widget.style == QuoteCardStyle.fullscreen ? 12 : 8,
        ),
      _ActionIcon(
        icon: _showComments ? Icons.comment : Icons.comment_outlined,
        label: '评论',
        color: textColor,
        onTap: () {
          setState(() {
            _showComments = !_showComments;
          });
          // 无论展开还是收起评论区，都重新加载评论列表，确保显示最新评论和评论个数
          _loadComments();
        },
        size: widget.style == QuoteCardStyle.fullscreen ? 28 : 18,
        fontSize: widget.style == QuoteCardStyle.fullscreen ? 12 : 8,
        badgeCount: _commentCount,
      ),
      _ActionIcon(
        icon: Icons.bookmark_border,
        label: widget.style == QuoteCardStyle.fullscreen ? '你的小苏' : '小苏',
        color: textColor,
        onTap: () {
          setState(() {
            _showCharacterView = !_showCharacterView;
          });
          if (_showCharacterView) {
            _getSuShiView();
          }
        },
        size: widget.style == QuoteCardStyle.fullscreen ? 28 : 18,
        fontSize: widget.style == QuoteCardStyle.fullscreen ? 12 : 8,
      ),
      _ActionIcon(
        icon: Icons.psychology,
        label: widget.style == QuoteCardStyle.fullscreen ? '言溯点评' : '言溯',
        color: textColor,
        onTap: () {
          setState(() {
            _showYansuComment = !_showYansuComment;
          });
          if (_showYansuComment) {
            _getYansuComment();
          }
        },
        size: widget.style == QuoteCardStyle.fullscreen ? 28 : 18,
        fontSize: widget.style == QuoteCardStyle.fullscreen ? 12 : 8,
      ),
      _ActionIcon(
        icon: widget.isFavorite ? Icons.favorite : Icons.favorite_border,
        label: widget.isFavorite ? '已收藏' : '收藏',
        color: widget.isFavorite ? Colors.red : textColor,
        onTap: _onSave,
        size: widget.style == QuoteCardStyle.fullscreen ? 28 : 18,
        fontSize: widget.style == QuoteCardStyle.fullscreen ? 12 : 8,
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: actionIcons,
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;
  final double size;
  final double fontSize;
  final int? badgeCount; // 新增：徽章数量

  const _ActionIcon({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
    this.size = 18,
    this.fontSize = 8,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          // 显示图标和徽章
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: size, color: color),
              if (badgeCount != null && badgeCount! > 0)
                Positioned(
                  right: -6, // 向右偏移一点
                  top: -4, // 向上偏移一点
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 4, vertical: 1), // 极窄填充
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeCount! > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        fontSize: 9, // 重点：字号一定要小，9号最显精致
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: fontSize / 2),
          Text(label, style: TextStyle(fontSize: fontSize, color: color)),
        ],
      ),
    );
  }
}
