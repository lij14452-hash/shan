import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/user_provider.dart';
import 'favorites_screen.dart';
import 'comments_screen.dart';
import 'replies_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditingNickname = false;
  String? _currentAvatarPath;
  late final TextEditingController _nicknameController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();

    // 初始化昵称控制器
    _nicknameController = TextEditingController();
    // 初始化滚动控制器
    _scrollController = ScrollController();
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.nickname != null) {
      _nicknameController.text = userProvider.currentUser!.nickname!;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // 滚动到顶部
  void _scrollToTop() {
    _scrollController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  // 切换编辑昵称状态
  void _toggleEditNickname() {
    setState(() {
      _isEditingNickname = !_isEditingNickname;
    });

    // 如果退出编辑模式，保存新昵称
    if (!_isEditingNickname) {
      _saveNewNickname();
    }
  }

  // 保存新昵称
  void _saveNewNickname() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final newNickname = _nicknameController.text.trim();

    if (newNickname.isNotEmpty &&
        newNickname != userProvider.currentUser?.nickname) {
      await userProvider.updateProfile(nickname: newNickname);
    }
  }

  // 处理头像点击
  void _handleAvatarTap() async {
    final picker = ImagePicker();

    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 500,
      maxHeight: 500,
    );

    if (pickedFile == null) return;

    // 立即更新本地状态，显示选择的图片
    setState(() {
      _currentAvatarPath = pickedFile.path;
    });

    // 显示加载指示器
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);

      // 上传头像
      await userProvider.updateProfile(
        avatar: pickedFile.path,
      );

      // 关闭加载指示器
      Navigator.of(context).pop();

      // 显示成功提示
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('头像更新成功')),
      );
    } catch (e) {
      // 关闭加载指示器
      Navigator.of(context).pop();

      // 恢复之前的头像状态
      setState(() {
        _currentAvatarPath = null;
      });

      // 显示错误提示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('头像更新失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // 浅灰色背景
      appBar: AppBar(
        title: const Text('个人中心'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5F5F5),
        elevation: 0,
      ),
      body: SafeArea(
        child: Consumer<UserProvider>(
          builder: (context, userProvider, child) {
            if (userProvider.isLoading) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            // 如果用户未登录，显示登录/注册界面
            if (!userProvider.isLoggedIn) {
              return Container(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.person,
                      size: 80.0,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 24.0),
                    const Text(
                      '您尚未登录',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 24.0, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16.0),
                    const Text(
                      '登录后可以保存收藏、发表评论和个性化设置',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16.0, color: Colors.grey),
                    ),
                    const SizedBox(height: 32.0),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/login');
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: const Text('登录'),
                    ),
                    const SizedBox(height: 16.0),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/register');
                      },
                      child: const Text('注册新账号'),
                    ),
                  ],
                ),
              );
            }

            // 用户已登录，显示个人信息和Tab内容
            final user = userProvider.currentUser!;

            return DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  // 个人信息头部（可滚动）
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: Column(
                        children: [
                          // 用户头像和信息
                          Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // 用户头像
                                GestureDetector(
                                  onTap: _handleAvatarTap,
                                  child: Container(
                                    width: 120.0,
                                    height: 120.0,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(int.parse(
                                          user.avatarColor
                                              .replaceAll('#', '')
                                              .padLeft(8, 'FF'),
                                          radix: 16)),
                                    ),
                                    child: _currentAvatarPath != null
                                        ? Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              image: DecorationImage(
                                                image: FileImage(
                                                    File(_currentAvatarPath!)),
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          )
                                        : user.avatar == null
                                            ? Center(
                                                child: Text(
                                                  user.nickname
                                                          ?.substring(0, 1) ??
                                                      user.username
                                                          .substring(0, 1),
                                                  style: const TextStyle(
                                                    fontSize: 48.0,
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              )
                                            : user.avatar!.startsWith('http')
                                                ? CachedNetworkImage(
                                                    imageUrl:
                                                        '${user.avatar}?t=${DateTime.now().millisecondsSinceEpoch}',
                                                    imageBuilder: (context,
                                                            imageProvider) =>
                                                        Container(
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        image: DecorationImage(
                                                          image: imageProvider,
                                                          fit: BoxFit.cover,
                                                        ),
                                                      ),
                                                    ),
                                                    placeholder:
                                                        (context, url) =>
                                                            const Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                                    Color>(
                                                                Colors.white),
                                                      ),
                                                    ),
                                                    errorWidget:
                                                        (context, url, error) =>
                                                            Center(
                                                      child: Text(
                                                        user.nickname
                                                                ?.substring(
                                                                    0, 1) ??
                                                            user.username
                                                                .substring(
                                                                    0, 1),
                                                        style: const TextStyle(
                                                          fontSize: 48.0,
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : Container(
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      image: DecorationImage(
                                                        image: FileImage(
                                                            File(user.avatar!)),
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                  ),
                                  ),
                                ),
                                const SizedBox(height: 16.0),

                                // 用户名
                                Text(
                                  user.username,
                                  style: const TextStyle(
                                      fontSize: 20.0,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8.0),

                                // 昵称（可编辑）
                                _isEditingNickname
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 150.0,
                                            child: TextField(
                                              controller: _nicknameController,
                                              decoration: const InputDecoration(
                                                border: OutlineInputBorder(),
                                                hintText: '输入昵称',
                                              ),
                                              textAlign: TextAlign.center,
                                              onSubmitted: (_) =>
                                                  _toggleEditNickname(),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: _toggleEditNickname,
                                            icon: const Icon(Icons.check),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            user.nickname ?? '未设置昵称',
                                            style: const TextStyle(
                                                fontSize: 18.0,
                                                color: Colors.grey),
                                          ),
                                          IconButton(
                                            onPressed: _toggleEditNickname,
                                            icon: const Icon(Icons.edit),
                                            iconSize: 18.0,
                                          ),
                                        ],
                                      ),
                                const SizedBox(height: 16.0),

                                // 邮箱
                                Text(
                                  user.email,
                                  style: const TextStyle(
                                      fontSize: 16.0, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),

                          // 普通TabBar（不吸顶）
                          Container(
                            color: const Color(0xFFF5F5F5),
                            child: const TabBar(
                              tabs: [
                                Tab(text: '收藏'),
                                Tab(text: '评论'),
                                Tab(text: '回复我的'),
                              ],
                              indicatorColor: Color(0xFF333333),
                              labelColor: Color(0xFF333333),
                              unselectedLabelColor: Colors.grey,
                            ),
                          ),

                          // TabBarView内容
                          Container(
                            height: 400, // 设置一个合适的高度
                            child: TabBarView(
                              children: [
                                // 我的收藏
                                const FavoritesScreen(),

                                // 我的评论
                                const CommentsScreen(),

                                // 回复我的
                                const RepliesScreen(),
                              ],
                            ),
                          ),

                          // 登出按钮
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: ElevatedButton(
                              onPressed: () {
                                userProvider.logout();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 32, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24.0),
                                ),
                              ),
                              child: const Text('登出',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ),

                          // 鼠标悬停检测区域（页面底部）
                          if (kIsWeb) // 只在Web平台显示
                            MouseRegion(
                              onHover: (_) => _scrollToTop(),
                              child: Container(
                                height: 50,
                                width: double.infinity,
                                color: Colors.transparent,
                                child: Center(
                                  child: Text(
                                    '鼠标移到此处自动回到顶部',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // 构建占位符卡片
  Widget _buildPlaceholderCard(
      {required IconData icon,
      required String title,
      required String description}) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
