import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/quote.dart';
import '../utils/image_saver.dart';
import '../widgets/quote_card.dart';
import '../providers/user_provider.dart';
import '../providers/language_provider.dart';
import '../providers/quote_provider.dart';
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
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _nextQuote() {
    _fadeController.forward().then((_) {
      context.read<QuoteProvider>().nextQuote();
      _fadeController.reverse();
    });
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return Text(
              languageProvider.getText('app_title'),
              style: const TextStyle(
                fontSize: 20,
                fontFamily: 'Serif',
                color: Color(0xFF333333),
                letterSpacing: 3,
              ),
            );
          },
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _showSearchBar ? Icons.close : Icons.search,
              color: const Color(0xFF333333),
            ),
            onPressed: _toggleSearchBar,
          ),
          Consumer<UserProvider>(
            builder: (context, userProvider, child) {
              if (userProvider.isLoggedIn) {
                // 已登录用户显示头像和菜单
                return PopupMenuButton<String>(
                  icon: CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(int.parse(
                        '0xFF${userProvider.getRandomAvatarColor()}')),
                    child: Text(
                      userProvider.currentUser!.initials,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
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
                          child: Text(languageProvider.getText('login')),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.of(context).pushNamed('/register'),
                          child: Text(languageProvider.getText('register')),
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
                icon: const Icon(
                  Icons.filter_list,
                  color: Color(0xFF333333),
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
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            if (_showSearchBar)
              Consumer<LanguageProvider>(
                builder: (context, languageProvider, child) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: languageProvider.getText('search_hint'),
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      onSubmitted: _performSearch,
                    ),
                  );
                },
              ),
            Expanded(
              child: Center(
                child: Consumer<QuoteProvider>(
                  builder: (context, quoteProvider, _) {
                    if (quoteProvider.isLoading || !quoteProvider.isReady) {
                      return const CircularProgressIndicator(
                        color: Color(0xFF333333),
                      );
                    }

                    final quote = quoteProvider.currentQuote;

                    final userProvider =
                        Provider.of<UserProvider>(context, listen: false);
                    final isFavorite = userProvider.isFavorite(quote.id);

                    return GestureDetector(
                      onLongPress: _showMenu,
                      child: QuoteCard(
                        quote: quote,
                        onTap: _nextQuote,
                        onFavorite: _onFavorite,
                        onComment: _openCommentSheet,
                        onCharacterView: _openCharacterView,
                        isFavorite: isFavorite,
                      ),
                    );
                  },
                ),
              ),
            ),
            Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 48),
                  child: Text(
                    '$_uniqueKey\n${languageProvider.getText('tap_to_switch')} · ${languageProvider.getText('long_press_menu')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'Serif',
                      color: Color(0xFF999999),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
