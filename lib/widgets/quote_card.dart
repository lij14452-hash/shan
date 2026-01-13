import 'package:flutter/material.dart';
import '../models/quote.dart';

class QuoteCard extends StatelessWidget {
  final Quote quote;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onComment;
  final VoidCallback onCharacterView;
  final bool isFavorite;

  const QuoteCard({
    super.key,
    required this.quote,
    required this.onTap,
    required this.onFavorite,
    required this.onComment,
    required this.onCharacterView,
    this.isFavorite = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.85,
        height: MediaQuery.of(context).size.height * 0.6,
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
            key: ValueKey(quote.id), // 必须不同，AnimatedSwitcher 才切换
          ),
        ),
      ),
    );
  }

  Widget _buildCardContent({required Key key}) {
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '"${quote.text}"',
                style: const TextStyle(
                  fontSize: 24,
                  fontFamily: 'Serif',
                  color: Color(0xFF333333),
                  height: 1.8,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                '— ${quote.author}${quote.source.isNotEmpty ? '《${quote.source}》' : ''}',
                style: const TextStyle(
                  fontSize: 16,
                  fontFamily: 'Serif',
                  color: Color(0xFF666666),
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildActionBar(),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _ActionIcon(
          icon: isFavorite ? Icons.favorite : Icons.favorite_border,
          label: '收藏',
          color: isFavorite ? Colors.red : null,
          onTap: onFavorite,
        ),
        _ActionIcon(
          icon: Icons.comment_outlined,
          label: '评论',
          onTap: onComment,
        ),
        _ActionIcon(
          icon: Icons.bookmark_border,
          label: '角色解读',
          onTap: onCharacterView,
        ),
      ],
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 28, color: color),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
