import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../packages/screenshot/screenshot.dart';
import '../models/quote.dart';

class SaveCard extends StatefulWidget {
  final Quote quote;
  final bool isSaved;
  final VoidCallback onSave;
  final VoidCallback onClose;

  const SaveCard({
    super.key,
    required this.quote,
    required this.isSaved,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<SaveCard> createState() => _SaveCardState();
}

class _SaveCardState extends State<SaveCard> {
  final ScreenshotController _screenshotController = ScreenshotController();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth * 0.8;
    final cardHeight = cardWidth * 9 / 16; // 16:9比例

    return Center(
      child: Container(
        width: cardWidth,
        height: cardHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Screenshot(
          controller: _screenshotController,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 背景渐变
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF667eea).withAlpha(230),
                      const Color(0xFF764ba2).withAlpha(230),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),

              // 装饰元素
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withAlpha(10),
                  ),
                ),
              ),
              Positioned(
                bottom: -30,
                left: -30,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withAlpha(10),
                  ),
                ),
              ),

              // 卡片内容
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 引号图标
                    const Icon(
                      Icons.format_quote,
                      size: 48,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 24),

                    // 名言内容
                    Text(
                      '"${widget.quote.text}"',
                      style: const TextStyle(
                        fontSize: 20,
                        fontFamily: 'Serif',
                        color: Colors.white,
                        height: 1.6,
                        fontWeight: FontWeight.w300,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // 作者信息
                    Text(
                      '— ${widget.quote.author}${widget.quote.source.isNotEmpty ? '《${widget.quote.source}》' : ''}',
                      style: TextStyle(
                        fontSize: 16,
                        fontFamily: 'Serif',
                        color: Colors.white.withAlpha(230),
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // 水印
              Positioned(
                right: 16,
                bottom: 16,
                child: Text(
                  'SentenSense',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withAlpha(180),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 保存卡片弹出框
class SaveCardDialog extends StatefulWidget {
  final Quote quote;
  final bool isSaved;
  final VoidCallback onSave;

  const SaveCardDialog({
    super.key,
    required this.quote,
    required this.isSaved,
    required this.onSave,
  });

  @override
  State<SaveCardDialog> createState() => _SaveCardDialogState();
}

class _SaveCardDialogState extends State<SaveCardDialog> {
  bool _isSharing = false;
  String _shareLink = '';

  @override
  void initState() {
    super.initState();
    // 生成分享链接
    _generateShareLink();
  }

  void _generateShareLink() {
    // 生成基于quote.id的分享链接
    setState(() {
      _shareLink = 'https://sentensense.app/quote/${widget.quote.id}';
    });
  }

  Future<void> _shareCard() async {
    if (!mounted) return;

    setState(() {
      _isSharing = true;
    });

    try {
      // 这里简化处理，只显示提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分享功能已触发')),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('分享失败: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分享失败，请稍后重试')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 卡片标题
            const Text(
              '保存名言',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 24),

            // 16:9卡片
            SaveCard(
              quote: widget.quote,
              isSaved: widget.isSaved,
              onSave: widget.onSave,
              onClose: () => Navigator.pop(context),
            ),
            const SizedBox(height: 32),

            // 分享链接显示
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link, color: Color(0xFF667eea), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _shareLink,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                        fontFamily: 'Monospace',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      // 简化处理，只显示提示
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('链接已复制')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy,
                        color: Color(0xFF667eea), size: 18),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 操作按钮
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // 分享按钮
                ElevatedButton.icon(
                  onPressed: _isSharing ? null : _shareCard,
                  icon: _isSharing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.share, color: Colors.white),
                  label:
                      const Text('分享', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),

                // 保存按钮
                ElevatedButton.icon(
                  onPressed: widget.onSave,
                  icon: Icon(
                    widget.isSaved ? Icons.favorite : Icons.favorite_border,
                    color: Colors.white,
                  ),
                  label: Text(
                    widget.isSaved ? '已保存' : '保存',
                    style: const TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isSaved
                        ? const Color(0xFFff6b6b)
                        : const Color(0xFF4ecdc4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 关闭按钮
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                '关闭',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
