import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../models/quote.dart';
import '../widgets/quote_card.dart';
import '../providers/user_provider.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Quote> _favoriteQuotes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavoriteQuotes();
  }

  Future<void> _loadFavoriteQuotes() async {
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final quotes = await userProvider.getFavoriteQuotes();
      setState(() {
        _favoriteQuotes = quotes;
      });
    } catch (e) {
      if (kDebugMode) print('加载收藏名言失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _handleRemoveFavorite(int quoteId) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    userProvider.toggleFavorite(quoteId);
    setState(() {
      _favoriteQuotes.removeWhere((quote) => quote.id == quoteId);
    });
  }

  void _handleNextQuote() {
    // 在收藏页面，点击卡片可以做其他操作，比如查看详情
    // 这里暂时留空，后续可以扩展
  }

  void _handleComment(int quoteId) {
    // 可以跳转到评论页面
    // 这里暂时留空，后续可以扩展
  }

  void _handleCharacterView(int quoteId) {
    // 可以跳转到角色解读页面
    // 这里暂时留空，后续可以扩展
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('我的收藏'),
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.black),
          ),
          body: RefreshIndicator(
            onRefresh: _loadFavoriteQuotes,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _favoriteQuotes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_border,
                              size: 80,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              '还没有收藏名言',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '去首页收藏你喜欢的名言吧',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: ClampingScrollPhysics(),
                        itemCount: _favoriteQuotes.length,
                        itemBuilder: (context, index) {
                          final quote = _favoriteQuotes[index];
                          // 从UserProvider中获取最新的收藏状态
                          final isFavorite = userProvider.isFavorite(quote.id);
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: QuoteCard(
                              quote: quote,
                              onTap: _handleNextQuote,
                              onFavorite: () => _handleRemoveFavorite(quote.id),
                              onCharacterView: () =>
                                  _handleCharacterView(quote.id),
                              isFavorite: isFavorite,
                              style: QuoteCardStyle.grid,
                            ),
                          );
                        },
                      ),
          ),
        );
      },
    );
  }
}
