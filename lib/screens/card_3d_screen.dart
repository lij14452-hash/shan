import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../providers/user_provider.dart';
import '../providers/weather_provider.dart';
import '../providers/weather_scene_provider.dart';
import '../services/quote_service.dart';
import 'home_screen.dart';

// 名言数据模型
class Quote {
  final int id;
  final String text;
  final String author;
  final String analysis;
  bool isFavorite;

  Quote({
    required this.id,
    required this.text,
    required this.author,
    this.analysis = '',
    this.isFavorite = false,
  });

  factory Quote.fromMap(Map<String, dynamic> map) {
    return Quote(
      id: int.parse(map['id'].toString()),
      text: map['text'].toString(),
      author: map['author'].toString(),
      analysis: map['analysis']?.toString() ?? '',
      isFavorite: map['isFavorite'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'analysis': analysis,
      'isFavorite': isFavorite,
    };
  }
}

class Card3DScreen extends StatefulWidget {
  const Card3DScreen({super.key});

  @override
  State<Card3DScreen> createState() => _Card3DScreenState();
}

class _Card3DScreenState extends State<Card3DScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;

  // 记录 FastAPI 连接状态
  bool _isFastAPIConnected = false;
  String _fastAPIError = '';

  // 增加一个"处理中"锁，防止重复点击刷新
  bool _isSyncing = false;

  // 模拟卡牌内容（名言）
  List<Quote> cardList = [];

  // 动画相关变量
  List<Animation<double>> rotateAnimations = [];
  List<Animation<double>> translateXAnimations = [];
  List<Animation<double>> scaleAnimations = [];
  List<Animation<double>> opacityAnimations = [];
  List<Matrix4> baseTransforms = [];
  bool isExpanded = false;
  int currentIndex = 0;
  Quote? _selectedQuote;

  final QuoteService _quoteService = QuoteService();

  final List<Color> cardColors = [
    const Color(0xFFff9a9e),
    const Color(0xFFfad0c4),
    const Color(0xFFfad0c4),
    const Color(0xFFa1c4fd),
    const Color(0xFFc2e9fb),
    const Color(0xFFd0e6a5),
  ];

  // 默认数据，用于预加载
  final List<Map<String, String>> _defaultCardList = [
    {'text': '人生自古谁无死，留取丹心照汗青。', 'author': '文天祥'},
    {'text': '天生我材必有用，千金散尽还复来。', 'author': '李白'},
    {'text': '海内存知己，天涯若比邻。', 'author': '王勃'},
    {'text': '会当凌绝顶，一览众山小。', 'author': '杜甫'},
    {'text': '不识庐山真面目，只缘身在此山中。', 'author': '苏轼'},
  ];

  @override
  void initState() {
    super.initState();
    print("Card3DScreen 初始化...");

    // 进场动画控制器
    _mainController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 600),
    )..forward();

    // 预加载默认数据
    print("预加载默认数据...");
    _loadDefaultData();
    // 异步加载一言数据
    print("异步加载一言数据...");
    _loadDataFromHitokoto();
  }

  Future<void> _loadDataFromHitokoto() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      print("开始获取多源数据...");
      final List<Quote> newCards = [];

      // 获取 5 条数据（这里会调用你刚才改好的 QuoteService，自带去重和多源）
      for (int i = 0; i < 5; i++) {
        // 这里的 _quoteService 已经是你改好的那个支持电影台词的版本
        final q = await _quoteService.fetchMixedQuote();
        if (q != null) {
          newCards.add(Quote(
            id: q.id,
            text: q.text,
            author: q.author,
            analysis: '',
            isFavorite: false,
          ));
        }
        await Future.delayed(Duration(milliseconds: 200));
      }

      if (newCards.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          // 直接覆盖，不要叠加，防止复读机
          cardList = newCards;
          _isFastAPIConnected = true;
          _fastAPIError = '';
        });

        // 关键：确保在数据 setState 后，重新初始化动画数据
        _initializeAnimations(MediaQuery.of(context).size.width);
        _mainController.reset();
        _mainController.forward();
      }
    } catch (e) {
      print("加载失败: $e");
    } finally {
      _isSyncing = false;
    }
  }

  void _loadDefaultData() {
    print("使用默认数据...");
    final newCards = _defaultCardList
        .asMap()
        .entries
        .map((entry) => Quote(
              id: entry.key + 1,
              text: entry.value['text'] ?? '',
              author: entry.value['author'] ?? '',
              isFavorite: false,
            ))
        .toList();

    setState(() {
      // 随机打乱默认数据顺序
      newCards.shuffle();
      cardList = newCards;
      print("默认数据加载完成，共 ${cardList.length} 张卡牌");
    });

    // 数据加载后，在下一帧初始化动画
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (cardList.isNotEmpty) {
        _initializeAnimations(MediaQuery.of(context).size.width);
        _playFanOutAnimation();
        print("默认数据动画初始化并播放完成");
      }
    });
  }

  void _initializeAnimations(double screenWidth) {
    rotateAnimations.clear();
    translateXAnimations.clear();
    scaleAnimations.clear();
    opacityAnimations.clear();
    baseTransforms = [];

    // 计算中心点，实现左右对称分布
    double centerIndex = (cardList.length - 1) / 2;
    // 动态计算间距，基于屏幕宽度的百分比
    double spacing = screenWidth * 0.12;

    for (int i = 0; i < cardList.length; i++) {
      double relativeIndex =
          i - centerIndex; // 关键：计算相对于中心的索引 (如 -2, -1, 0, 1, 2)

      double start = (i * 0.05).clamp(0.0, 0.4);
      double end = (start + 0.6).clamp(0.0, 1.0);

      final curve = CurvedAnimation(
        parent: _mainController,
        curve: Interval(start, end, curve: Curves.easeOutQuart),
      );

      // 1. 旋转：左右对称旋转
      rotateAnimations.add(
          Tween<double>(begin: 0.0, end: relativeIndex * 0.12).animate(curve));

      // 2. 位移：以中心为 0，向两边散开
      translateXAnimations.add(
          Tween<double>(begin: 0.0, end: relativeIndex * spacing)
              .animate(curve));

      // 3. 缩放：中间最大，两边微缩，增强层级感
      double targetScale = 1.0 - (relativeIndex.abs() * 0.04);
      scaleAnimations.add(
          Tween<double>(begin: 0.8, end: targetScale.clamp(0.7, 1.0))
              .animate(curve));

      // 4. 透明度：安全范围 clamp
      opacityAnimations.add(Tween<double>(begin: 0.0, end: 1.0).animate(curve));

      // 5. 静态变换：增加 Z 轴深度，减少垂直偏移以保持居中
      double verticalOffset = relativeIndex.abs() * 5.0; // 减少垂直偏移，保持居中
      final baseTransform = Matrix4.identity()
        ..setEntry(3, 2, 0.001)
        ..translate(0.0, verticalOffset, -relativeIndex.abs() * 10.0)
        ..rotateX(0.05); // 减少旋转角度，保持居中
      baseTransforms.add(baseTransform);
    }
  }

  void _playFanOutAnimation() {
    isExpanded = true;
    _mainController.reset();
    _mainController.forward();
  }

  void _playFanInAnimation() {
    isExpanded = false;
    _mainController.reverse();
  }

  void _toggleAnimation() {
    if (isExpanded) {
      _playFanInAnimation();
    } else {
      _playFanOutAnimation();
    }
  }

  Future<bool> _toggleFavorite(String quoteId) async {
    try {
      // 使用UserProvider来处理收藏，确保与应用其他部分保持一致
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final success = await userProvider.toggleFavorite(int.parse(quoteId));
      return success;
    } catch (e) {
      print("收藏操作出错: $e");
      return false;
    }
  }

  Matrix4 _getCardTransform(int index) {
    // 防御性编程：如果动画列表还没准备好，返回单位矩阵
    if (baseTransforms.length <= index ||
        translateXAnimations.length <= index ||
        rotateAnimations.length <= index) {
      return Matrix4.identity();
    }

    return baseTransforms[index].clone()
      ..translate(translateXAnimations[index].value, 0.0, 0.0)
      ..rotateY(rotateAnimations[index].value)
      ..scale(
          scaleAnimations.length > index ? scaleAnimations[index].value : 1.0);
  }

  Widget _buildCardContent(Quote card, int index, double cardWidth) {
    // 保持宽高比为 2:3
    double cardHeight = cardWidth * 1.5;

    return Container(
      width: cardWidth,
      height: cardHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cardColors[index % cardColors.length].withOpacity(0.9),
            cardColors[index % cardColors.length].withOpacity(0.6)
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withOpacity((0.3 - (index * 0.03)).clamp(0.0, 1.0)),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '"${card.text}"',
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Serif',
                      height: 1.6,
                      shadows: [
                        Shadow(
                          blurRadius: 2,
                          color: Colors.black.withOpacity(0.2),
                          offset: const Offset(1, 1),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 5,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  '- ${card.author}',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white.withOpacity(0.9),
                    fontStyle: FontStyle.italic,
                    shadows: [
                      Shadow(
                        blurRadius: 2,
                        color: Colors.black.withOpacity(0.2),
                        offset: const Offset(1, 1),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
          Positioned(
            top: 15,
            right: 15,
            child: IconButton(
              onPressed: () {
                // 点击收藏按钮
                if (index == currentIndex) {
                  final quoteId = card.id.toString();
                  _toggleFavorite(quoteId).then((success) {
                    if (success) {
                      setState(() {
                        card.isFavorite = !card.isFavorite;
                      });
                    }
                  });
                }
              },
              icon: Icon(
                Icons.favorite,
                color: card.isFavorite ? Colors.red : Colors.white,
                size: 28,
              ),
              splashRadius: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStackCard(
      int index, String text, double cardWidth, double cardHeight) {
    // 根据索引计算偏移和缩放
    double topOffset = index * 15.0;
    double scale = 1.0 - (index * 0.05);
    double opacity = 1.0 - (index * 0.2);

    // 获取完整的Quote对象
    final quote = cardList[index];

    return Positioned(
      top: 100 + topOffset,
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Container(
            width: cardWidth,
            height: cardHeight,
            padding: EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 20,
                  offset: Offset(0, 10),
                )
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '"${quote.text}"',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.black87),
                ),
                SizedBox(height: 20),
                Text(
                  '- ${quote.author}',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _build3DCard(int index, double cardWidth) {
    // 1. 彻底根治报错：防御性检查
    if (opacityAnimations.length <= index ||
        translateXAnimations.length <= index ||
        cardList.length <= index) {
      return const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _mainController,
        builder: (context, child) {
          // 2. 安全获取动画值
          double op = opacityAnimations[index].value.clamp(0.0, 1.0);
          bool isTopCard = (currentIndex == index);

          return Transform(
            transform: _getCardTransform(index)
              ..translate(0.0, isTopCard ? -30.0 : 0.0, isTopCard ? 50.0 : 0.0),
            alignment: Alignment.center,
            child: Opacity(
              opacity: op,
              child: GestureDetector(
                onTap: () {
                  // 点击展开单个卡牌
                  setState(() {
                    _selectedQuote = cardList[index];
                  });
                },
                child: Hero(
                  tag: 'quote_${cardList[index].id}',
                  child: _buildCardContent(cardList[index], index, cardWidth),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weatherProvider = Provider.of<WeatherProvider>(context);
    final weatherSceneProvider = Provider.of<WeatherSceneProvider>(context);
    final isRainy = weatherProvider.isRainy;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 1. 点击背景收起并带有模糊效果
          GestureDetector(
            onTap: _handleClose,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: Colors.black26,
              ),
            ),
          ),

          // 2. 顶部的标题和刷新按钮
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "偶遇佳句",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Serif',
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh, color: Colors.white70),
                  onPressed: _refreshSentences, // 刷新功能
                )
              ],
            ),
          ),

          // 3. 动态堆叠卡片
          Center(
            child: Container(
              height: 500,
              width: 350,
              child: Stack(
                children: cardList
                    .asMap()
                    .entries
                    .map((entry) {
                      int index = entry.key;
                      Quote quote = entry.value;
                      // 只让最上面那张（index为0）可以拖动
                      return _buildDraggableCard(index, quote);
                    })
                    .toList()
                    .reversed
                    .toList(), // 反转列表让第一张在最上面
              ),
            ),
          ),

          // 4. 收起按钮
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: StadiumBorder(),
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
                onPressed: _handleClose,
                icon: Icon(Icons.close),
                label: Text("收起"),
              ),
            ),
          ),

          // 5. FastAPI 连接状态指示器
          if (!_isFastAPIConnected && _fastAPIError.isNotEmpty)
            Positioned(
              top: 120,
              left: 0,
              right: 0,
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 20),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'FastAPI 连接失败: $_fastAPIError',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 处理关闭
  void _handleClose() async {
    await _mainController.reverse(); // 先播放退出动画
    if (Navigator.canPop(context)) {
      Navigator.pop(context); // 动画结束后正式收起页面
    } else {
      // 如果没有可以返回的页面，导航到首页
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (context) => HomeScreen()));
    }
  }

  // 刷新句子
  void _refreshSentences() {
    // 重置动画
    _mainController.reset();

    // 重新加载数据
    _loadDataFromHitokoto();

    // 播放动画
    _mainController.forward();
  }

  // 构建可拖拽卡片
  Widget _buildDraggableCard(int index, Quote quote) {
    // 只有最顶层的卡片可以拖拽
    if (index != 0) {
      return _buildStaticCard(index, quote);
    }

    return Draggable(
      feedback: _buildStaticCard(index, quote, isDragging: true),
      childWhenDragging: Container(), // 拖走时原位显示空
      onDragEnd: (details) {
        _handleDragEnd(details, index);
      },
      child: _buildStaticCard(index, quote),
    );
  }

  // 修改拖拽后的逻辑：不要只剩 2 张才刷新，要保持新鲜感
  void _handleDragEnd(DraggableDetails details, int index) {
    if (details.offset.dx.abs() > 120) {
      setState(() {
        cardList.removeAt(index);
        // 如果卡片快没了，直接触发静默刷新
        if (cardList.length <= 1) {
          _loadDataFromHitokoto();
        }
      });
    }
  }

  // 构建静态卡片
  Widget _buildStaticCard(int index, Quote quote, {bool isDragging = false}) {
    double scale = 1.0 - (index * 0.05);
    double topPadding = index * 15.0;

    return Transform.translate(
      offset: Offset(0, topPadding),
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 320,
          height: 450,
          padding: EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                  color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))
            ],
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.format_quote, color: Colors.blueAccent, size: 40),
                  SizedBox(height: 20),
                  Text(
                    '"${quote.text}"',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.6,
                      fontFamily: 'Serif',
                      color: Colors.black87,
                    ),
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 20),
                  Text(
                    '- ${quote.author}',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 10,
                right: 10,
                child: IconButton(
                  onPressed: () {
                    final quoteId = quote.id.toString();
                    _toggleFavorite(quoteId).then((success) {
                      if (success) {
                        setState(() {
                          quote.isFavorite = !quote.isFavorite;
                        });
                      }
                    });
                  },
                  icon: Icon(
                    Icons.favorite,
                    color: quote.isFavorite ? Colors.red : Colors.grey[300],
                    size: 24,
                  ),
                  splashRadius: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 从后端刷新数据
  void _fetchNewSentence() {
    // 从一言API获取新数据
    _loadDataFromHitokoto();
  }
}
