import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/quote.dart';
import '../utils/image_saver.dart';
import '../widgets/quote_card.dart';
import '../widgets/raindrop_animation.dart';
import '../widgets/premium_rain_animation.dart';
import '../widgets/inspiration_raindrop.dart';
import '../providers/user_provider.dart';
import '../providers/language_provider.dart';
import '../providers/quote_provider.dart';
import '../providers/weather_provider.dart';
import '../providers/weather_scene_provider.dart';
import '../providers/ai_content_provider.dart';

import 'login_screen.dart';
import 'register_screen.dart';
import 'comment_page.dart';
import 'character_comment_page.dart';
import 'favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final GlobalKey _cardKey = GlobalKey();
  final String _uniqueKey = const Uuid().v4();

  bool _isCardMode = false;

  // 音频播放器
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingRainSound = false;

  // 搜索和分类相关
  late TextEditingController _searchController;
  bool _showSearchBar = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _searchController = TextEditingController();

    // 非阻塞初始化
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QuoteProvider>().init();
      // 生成雨天金句
      _generateRainySentence();
      // 检查初始天气状态
      _checkWeatherAndPlaySound();
    });
  }

  /// 生成雨天金句
  void _generateRainySentence() {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);
    final aiContentProvider =
        Provider.of<AIContentProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      aiContentProvider.generateRainySentence();
    }
  }

  /// 随机刷新名言
  void _randomQuote() {
    _fadeController.forward().then((_) {
      context.read<QuoteProvider>().randomQuote();
      _fadeController.reverse();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _searchController.dispose();
    _audioPlayer.dispose();

    super.dispose();
  }

  void _nextQuote() async {
    if (_fadeController.isAnimating) return;

    final provider = context.read<QuoteProvider>();
    final oldId = provider.currentQuote.id;

    await _fadeController.forward();
    if (!mounted) return; // 关键保护

    provider.nextQuote();

    if (mounted) {
      if (oldId == provider.currentQuote.id) {
        _showSnackBar("暂无更多新鲜句子");
      }
      _fadeController.reverse();
    }
  }

  void _previousQuote() async {
    if (_fadeController.isAnimating) return;

    await _fadeController.forward();
    if (!mounted) return; // 关键保护

    context.read<QuoteProvider>().previousQuote();

    if (mounted) {
      _fadeController.reverse();
    }
  }

  Future<void> _performSearch(String query) async {
    await context.read<QuoteProvider>().setSearchQuery(query);
  }

  Future<void> _selectCategory(String category) async {
    await context.read<QuoteProvider>().setSelectedCategory(category);
  }

  void _resetFilters() {
    context.read<QuoteProvider>().resetFilters();
    if (mounted) {
      setState(() {
        _searchController.clear();
        _showSearchBar = false;
      });
    }
  }

  /// 刷新名言数据
  void _refreshQuotes() async {
    await context.read<QuoteProvider>().refresh();
  }

  /// 从hitokoto API获取句子
  Future<void> _getHitokotoQuote() async {
    await context.read<QuoteProvider>().getHitokotoQuote();
  }

  /// 检查天气状态并控制音频播放
  void _checkWeatherAndPlaySound() {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);
    if (weatherProvider.isRainy) {
      _playRainSound();
    } else {
      _stopRainSound();
    }
  }

  /// 播放雨声
  Future<void> _playRainSound() async {
    if (!_isPlayingRainSound) {
      try {
        print('开始播放雨声...');
        // 使用音频文件路径
        await _audioPlayer.setSource(AssetSource('audio/rain.wav'));
        print('音频文件加载成功');
        await _audioPlayer.setVolume(0.5); // 设置音量为50%
        await _audioPlayer.setReleaseMode(ReleaseMode.loop); // 循环播放

        // 无论什么环境，都尝试播放
        await _audioPlayer.resume();
        _isPlayingRainSound = true;
        print('雨声播放开始');
        if (mounted) {
          _showSnackBar('雨声已开启');
        }
      } catch (e) {
        print('播放雨声失败: $e');
        if (mounted) {
          _showSnackBar('播放雨声失败: $e');
        }
      }
    }
  }

  /// 停止雨声
  Future<void> _stopRainSound() async {
    if (_isPlayingRainSound) {
      try {
        print('停止播放雨声...');
        await _audioPlayer.stop();
        _isPlayingRainSound = false;
        print('雨声播放停止');
        if (mounted) {
          _showSnackBar('雨声已关闭');
        }
      } catch (e) {
        print('停止雨声失败: $e');
        if (mounted) {
          _showSnackBar('停止雨声失败: $e');
        }
      }
    }
  }

  Future<void> _toggleSearchBar() async {
    setState(() {
      _showSearchBar = !_showSearchBar;
    });

    if (!_showSearchBar) {
      _searchController.clear();
      _resetFilters();
    }
  }

  void _showMenu() async {
    final RenderBox? renderBox =
        _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final Offset? offset = renderBox?.localToGlobal(Offset.zero);
    final quoteProvider = context.read<QuoteProvider>();

    await showMenu(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          offset ?? const Offset(100, 300),
          offset ?? const Offset(100, 300),
        ),
        Offset.zero & MediaQuery.of(context).size,
      ),
      items: [
        const PopupMenuItem(
          value: 'copy',
          child: Row(
            children: [
              Icon(Icons.copy, size: 20),
              SizedBox(width: 8),
              Text('复制文本'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'save',
          child: Row(
            children: [
              Icon(Icons.image, size: 20),
              SizedBox(width: 8),
              Text('保存为图片'),
            ],
          ),
        ),
      ],
    ).then((value) async {
      if (value == 'copy') {
        _copyToClipboard(quoteProvider.currentQuote);
      } else if (value == 'save') {
        _saveAsImage(quoteProvider.currentQuote);
      }
    });
  }

  void _copyToClipboard(Quote quote) {
    final text =
        '"${quote.text}"\n\n— ${quote.author}${quote.source.isNotEmpty ? '《${quote.source}》' : ''}';
    Clipboard.setData(ClipboardData(text: text));
    _showSnackBar('已复制到剪贴板');
  }

  void _saveAsImage(Quote quote) {
    ImageSaver.currentQuoteText = quote.text;
    ImageSaver.currentAuthor = quote.author;
    ImageSaver.currentSource = quote.source;

    _showSnackBar('图片保存成功');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showProfileDialog() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = userProvider.currentUser;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('个人资料'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('用户名: ${user?.username}'),
            const SizedBox(height: 8),
            Text('邮箱: ${user?.email}'),
            const SizedBox(height: 8),
            if (user?.nickname != null) Text('昵称: ${user?.nickname}'),
            const SizedBox(height: 8),
            Text('注册时间: ${user?.createdAt.toString().split(' ')[0]}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  void _showFavoritesScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FavoritesScreen(),
      ),
    );
  }

  void _showHistoryScreen() {
    // TODO: 实现历史页面
    _showSnackBar('阅读历史功能即将推出');
  }

  void _onFavorite() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final quoteProvider = Provider.of<QuoteProvider>(context, listen: false);

    if (!userProvider.isLoggedIn) {
      _showSnackBar('请先登录');
      return;
    }

    final quote = quoteProvider.currentQuote;
    final result = await userProvider.toggleFavorite(quote.id);
    _showSnackBar(result ? '已收藏' : '已取消收藏');
  }

  /// 切换手势识别开关

  void _openCommentSheet() {
    final quoteProvider = Provider.of<QuoteProvider>(context, listen: false);
    final quote = quoteProvider.currentQuote;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CommentPage(quote: quote),
    );
  }

  void _openCharacterView() {
    final quoteProvider = Provider.of<QuoteProvider>(context, listen: false);
    final quote = quoteProvider.currentQuote;

    // 打开角色解读页面
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CharacterCommentPage(quote: quote),
      ),
    );
  }

  void _logout() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    userProvider.logout();
    _showSnackBar('已成功退出登录');
  }

  @override
  Widget build(BuildContext context) {
    final weatherProvider = Provider.of<WeatherProvider>(context);
    final isRainy = weatherProvider.isRainy;

    // 动态定义配色
    final List<Color> bgColors = isRainy
        ? [const Color(0xFF141E30), const Color(0xFF243B55)] // 深邃雨夜
        : [const Color(0xFFFDFCF0), const Color(0xFFE6F3F7)]; // 清新雅晴

    final Color textColor =
        isRainy ? Colors.white.withOpacity(0.9) : const Color(0xFF4A4A4A);
    final Color cardColor =
        isRainy ? Colors.black.withOpacity(0.3) : Colors.white.withOpacity(0.7);

    return Scaffold(
      body: Stack(
        children: [
          // 1. 底层：渐变背景
          AnimatedContainer(
            duration: const Duration(seconds: 1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bgColors,
              ),
            ),
          ),

          // 2. 中层：环境光影 (晴天暖黄，雨天深暗)
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    isRainy
                        ? Colors.blue.withOpacity(0.05)
                        : const Color(0xFFFFE082).withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 3. 动态层：雨滴动画
          if (isRainy) PremiumRainWrapper(),
          if (!isRainy) RaindropAnimation(isActive: false),

          // 4. 内容层
          SafeArea(
            child: Column(
              children: [
                // 自定义 AppBar
                _buildCustomAppBar(textColor, isRainy),

                const SizedBox(height: 20),

                // 优化的问候语
                Text(
                  isRainy ? "窗外雨声潺潺，不如读句暖心的词。" : "愿你的心情如天气般明媚。",
                  style: TextStyle(
                      color: textColor.withOpacity(0.6),
                      fontStyle: FontStyle.italic),
                ),

                // 搜索栏
                if (_showSearchBar)
                  Consumer<LanguageProvider>(
                    builder: (context, languageProvider, child) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: languageProvider.getText('search_hint'),
                            prefixIcon: Icon(Icons.search, color: textColor),
                            border: OutlineInputBorder(
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(12)),
                              borderSide:
                                  BorderSide(color: textColor.withOpacity(0.3)),
                            ),
                          ),
                          style: TextStyle(color: textColor),
                          onSubmitted: _performSearch,
                        ),
                      );
                    },
                  ),

                // 雨天 AI 金句
                if (isRainy)
                  Consumer<AIContentProvider>(
                    builder: (context, aiContentProvider, child) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          height: 80, // 设置固定高度，防止吸顶白屏问题
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.1)),
                          ),
                          child: Center(
                            child: Text(
                              aiContentProvider.rainySentence.isNotEmpty
                                  ? aiContentProvider.rainySentence
                                  : '雨滴轻敲窗，诗意漫漫。',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontFamily: 'Serif',
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w500,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withOpacity(0.3),
                                    offset: Offset(1, 1),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // 名言卡片
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Consumer<QuoteProvider>(
                        builder: (context, quoteProvider, child) {
                          if (quoteProvider.isLoading) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (!quoteProvider.isReady) {
                            return const Center(
                              child: Text('正在初始化...'),
                            );
                          }

                          final quote = quoteProvider.currentQuote;
                          final userProvider =
                              Provider.of<UserProvider>(context, listen: true);
                          final isFavorite = userProvider.isFavorite(quote.id);

                          return GestureDetector(
                            onLongPress: _showMenu,
                            child: QuoteCard(
                              quote: quote,
                              onTap: _nextQuote,
                              onPrevious: _previousQuote,
                              onFavorite: _onFavorite,
                              onCharacterView: _openCharacterView,
                              isFavorite: isFavorite,
                              textColor: textColor,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // 底部 UUID 等信息调低透明度，不要抢戏
                _buildBottomInfo(textColor.withOpacity(0.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 自定义 AppBar
  Widget _buildCustomAppBar(Color textColor, bool isRainy) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Consumer<LanguageProvider>(
        builder: (context, languageProvider, child) {
          return Text(
            languageProvider.getText('app_title'),
            style: TextStyle(
              fontSize: 20,
              fontFamily: 'Serif',
              color: textColor,
              letterSpacing: 3,
            ),
          );
        },
      ),
      centerTitle: true,
      actions: [
        // 主题切换按钮
        IconButton(
          icon: Icon(
            isRainy ? Icons.water_drop : Icons.wb_cloudy,
            color: textColor,
          ),
          onPressed: () {
            if (isRainy) {
              // 雨天主题下：切换雨声的播放状态
              if (_isPlayingRainSound) {
                _stopRainSound();
              } else {
                _playRainSound();
              }
            } else {
              // 非雨天主题下：切换到雨天主题并播放雨声
              Provider.of<WeatherProvider>(context, listen: false)
                  .setRainyTheme();
              _checkWeatherAndPlaySound();
            }
          },
          tooltip:
              isRainy ? (_isPlayingRainSound ? '关闭雨声' : '播放雨声') : '切换到雨天主题',
        ),
        IconButton(
          icon: Icon(
            Icons.wb_sunny,
            color: textColor,
          ),
          onPressed: () {
            Provider.of<WeatherProvider>(context, listen: false)
                .setSunnyTheme();
            _checkWeatherAndPlaySound();
          },
          tooltip: '切换到晴天主题',
        ),
        IconButton(
          icon: Icon(
            _showSearchBar ? Icons.close : Icons.search,
            color: textColor,
          ),
          onPressed: _toggleSearchBar,
        ),
        // 添加刷新按钮
        IconButton(
          icon: Icon(
            Icons.refresh,
            color: textColor,
          ),
          onPressed: _refreshQuotes,
        ),
        // 添加hitokoto按钮
        IconButton(
          icon: Icon(
            Icons.auto_awesome,
            color: textColor,
          ),
          onPressed: _getHitokotoQuote,
          tooltip: '一言',
        ),
        Consumer<UserProvider>(
          builder: (context, userProvider, child) {
            if (userProvider.isLoggedIn) {
              // 已登录用户显示头像和菜单
              return PopupMenuButton<String>(
                icon: CircleAvatar(
                  radius: 16,
                  backgroundColor: userProvider.currentUser!.avatarColor != null
                      ? Color(int.parse(
                          userProvider.currentUser!.avatarColor!
                              .replaceAll('#', '')
                              .padLeft(8, 'FF'),
                          radix: 16))
                      : Color(int.parse(
                          userProvider
                              .getRandomAvatarColor()
                              .replaceAll('#', '')
                              .padLeft(8, 'FF'),
                          radix: 16)),
                  backgroundImage: userProvider.currentUser!.avatar != null &&
                          userProvider.currentUser!.avatar!.isNotEmpty
                      ? NetworkImage(
                          '${userProvider.currentUser!.avatar!}?t=${DateTime.now().millisecondsSinceEpoch}')
                      : null,
                  child: userProvider.currentUser!.avatar == null ||
                          userProvider.currentUser!.avatar!.isEmpty
                      ? Text(
                          userProvider.currentUser!.initials,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'profile':
                      _showProfileDialog();
                      break;
                    case 'favorites':
                      _showFavoritesScreen();
                      break;
                    case 'history':
                      _showHistoryScreen();
                      break;
                    case 'card-3d':
                      Navigator.of(context).pushNamed('/card-3d');
                      break;
                    case 'publish':
                      Navigator.of(context).pushNamed('/publish');
                      break;
                    case 'preferences':
                      Navigator.of(context).pushNamed('/preferences');
                      break;
                    case 'logout':
                      _logout();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    value: 'profile',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.person),
                            const SizedBox(width: 8),
                            Text(userProvider.currentUser!.displayName),
                          ],
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'favorites',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.favorite_border),
                            const SizedBox(width: 8),
                            Text(languageProvider.getText('favorites')),
                          ],
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'history',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.history),
                            const SizedBox(width: 8),
                            Text(languageProvider.getText('history')),
                          ],
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'card-3d',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.card_travel),
                            const SizedBox(width: 8),
                            Text('偶遇佳句'),
                          ],
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'publish',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.edit),
                            const SizedBox(width: 8),
                            Text('发布句子'),
                          ],
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'preferences',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.settings),
                            const SizedBox(width: 8),
                            Text(languageProvider.getText('preferences')),
                          ],
                        );
                      },
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: 'logout',
                    child: Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return Row(
                          children: [
                            const Icon(Icons.logout),
                            const SizedBox(width: 8),
                            Text(languageProvider.getText('logout')),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              );
            } else {
              // 未登录用户显示登录/注册按钮
              return Consumer<LanguageProvider>(
                builder: (context, languageProvider, child) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/login'),
                        child: Text(languageProvider.getText('login'),
                            style: TextStyle(color: textColor)),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/register'),
                        child: Text(languageProvider.getText('register'),
                            style: TextStyle(color: textColor)),
                      ),
                    ],
                  );
                },
              );
            }
          },
        ),
        Consumer<QuoteProvider>(
          builder: (context, quoteProvider, child) {
            return PopupMenuButton<String>(
              icon: Icon(
                Icons.filter_list,
                color: textColor,
              ),
              onSelected: _selectCategory,
              itemBuilder: (context) {
                return quoteProvider.categories.map((category) {
                  return PopupMenuItem<String>(
                    value: category,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(category),
                        if (category == quoteProvider.selectedCategory)
                          const Icon(Icons.check),
                      ],
                    ),
                  );
                }).toList();
              },
            );
          },
        ),
      ],
    );
  }

  // 底部信息
  Widget _buildBottomInfo(Color textColor) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 48),
          child: Text(
            '$_uniqueKey\n${languageProvider.getText('tap_to_switch')} · ${languageProvider.getText('long_press_menu')}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontFamily: 'Serif',
              color: textColor,
            ),
          ),
        );
      },
    );
  }
}
