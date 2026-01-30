import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'sentences_list_screen.dart';
import 'profile_screen.dart';
import 'card_3d_screen.dart';
import 'yan_su_chat_screen.dart';
import 'su_shi_chat_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // 当前选中的底部导航项索引
  int _currentIndex = 0;

  // 页面列表
  final List<Widget> _pages = [
    const HomeScreen(),
    const SentencesListScreen(),
    const Card3DScreen(),
    const YanSuChatScreen(),
    const SuShiChatScreen(),
    const ProfileScreen(),
  ];

  // 底部导航项标签
  final List<String> _bottomNavLabels = [
    '首页',
    '句子',
    '偶遇佳句',
    '言溯',
    '苏轼',
    '我的',
  ];

  // 底部导航项图标
  final List<IconData> _bottomNavIcons = [
    Icons.home,
    Icons.book,
    Icons.card_travel,
    Icons.chat_bubble_outline,
    Icons.auto_stories,
    Icons.person,
  ];

  // 处理底部导航项点击
  void _onBottomNavItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 使用IndexedStack来管理不同的页面
      // 这样可以保持页面的状态
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      // 底部导航栏
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onBottomNavItemTapped,
        items: List.generate(
          _bottomNavLabels.length,
          (index) => BottomNavigationBarItem(
            icon: Icon(_bottomNavIcons[index]),
            label: _bottomNavLabels[index],
          ),
        ),

        // 底部导航栏样式
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        iconSize: 24.0,
        elevation: 8.0,
      ),
    );
  }
}
