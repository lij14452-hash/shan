import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/quote_provider.dart';
import '../providers/user_provider.dart';
import '../providers/weather_provider.dart';
import '../providers/weather_scene_provider.dart';
import '../widgets/quote_card.dart';

class SentencesListScreen extends StatefulWidget {
  const SentencesListScreen({super.key});

  @override
  State<SentencesListScreen> createState() => _SentencesListScreenState();
}

class _SentencesListScreenState extends State<SentencesListScreen> {
  final _scrollController = ScrollController();
  int _visibleItemsCount = 20; // 初始可见项目数量
  final int _loadMoreItemsCount = 10; // 每次加载更多的项目数量

  @override
  void initState() {
    super.initState();

    // 监听滚动位置，实现无限加载
    _scrollController.addListener(() {
      if (_scrollController.position.pixels ==
          _scrollController.position.maxScrollExtent) {
        _loadMoreItems();
      }
    });

    // 确保quote provider已初始化
    final quoteProvider = Provider.of<QuoteProvider>(context, listen: false);
    if (!quoteProvider.isReady) {
      quoteProvider.init();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // 加载更多项目
  void _loadMoreItems() {
    setState(() {
      _visibleItemsCount += _loadMoreItemsCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final weatherProvider = Provider.of<WeatherProvider>(context);
    final weatherSceneProvider = Provider.of<WeatherSceneProvider>(context);
    final isRainy = weatherProvider.isRainy;
    final textColor = weatherSceneProvider.getTextColor(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('所有句子', style: TextStyle(color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textColor,
      ),
      backgroundColor: weatherSceneProvider.getBackgroundColor(context),
      body: Stack(
        children: [
          // 晴天渐变背景
          if (!isRainy)
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF9E3), // 晨曦黄
                    Color(0xFFE0F2F7), // 晴空蓝
                  ],
                ),
              ),
            ),

          // 晴天阳光光影
          if (!isRainy)
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.4),
                      Colors.white.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),

          // 句子列表
          Consumer<QuoteProvider>(
            builder: (context, quoteProvider, child) {
              if (!quoteProvider.isReady || quoteProvider.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final allQuotes = quoteProvider.allQuotes;

              return RefreshIndicator(
                onRefresh: () async {
                  // 重置可见项目数量
                  setState(() {
                    _visibleItemsCount = 20;
                  });
                },
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _visibleItemsCount +
                      (allQuotes.length > _visibleItemsCount ? 1 : 0),
                  itemBuilder: (context, index) {
                    // 如果到达列表末尾且还有更多项目，显示加载指示器
                    if (index == _visibleItemsCount) {
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    // 确保索引不超出范围
                    if (index >= allQuotes.length) {
                      return null;
                    }

                    final quote = allQuotes[index];
                    final userProvider =
                        Provider.of<UserProvider>(context, listen: true);
                    final isFavorite = userProvider.isFavorite(quote.id);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: QuoteCard(
                        quote: quote,
                        onTap: () {/* 点击卡片的处理逻辑 */},
                        onFavorite: () {
                          userProvider.toggleFavorite(quote.id);
                        },
                        onCharacterView: () {/* 打开角色解读的处理逻辑 */},
                        isFavorite: isFavorite,
                        style: QuoteCardStyle.grid,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
