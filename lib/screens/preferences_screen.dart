import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user.dart';
import '../providers/user_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  UserPreferences? _preferences;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() {
      _isLoading = true;
    });

    final userProvider = context.read<UserProvider>();
    final preferences = await userProvider.getUserPreferences();

    setState(() {
      _preferences = preferences;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return Text(languageProvider.getText('preferences'));
          },
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildPreferencesForm(),
    );
  }

  Widget _buildPreferencesForm() {
    if (_preferences == null) {
      return const Center(child: Text('无法加载偏好设置'));
    }

    final user = context.watch<UserProvider>().currentUser;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户资料设置
          _buildSectionHeader('profile'),
          _buildProfileSection(user),
          const SizedBox(height: 24),

          // 外观设置
          _buildSectionHeader('theme'),
          _buildThemePreference(),
          const SizedBox(height: 24),

          // 语言设置
          _buildSectionHeader('language'),
          _buildLanguagePreference(),
          const SizedBox(height: 24),

          // 功能设置
          _buildSectionHeader('functions'),
          _buildFunctionPreferences(),
          const SizedBox(height: 24),

          // 阅读设置
          _buildSectionHeader('reading'),
          _buildReadingPreferences(),
          const SizedBox(height: 32),

          // 保存按钮
          _buildSaveButton(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String key) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(
            languageProvider.getText(key),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        );
      },
    );
  }

  Widget _buildThemePreference() {
    return Consumer2<LanguageProvider, ThemeProvider>(
      builder: (context, languageProvider, themeProvider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageProvider.getText('theme'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...['light', 'dark', 'system'].map((theme) {
                  return RadioListTile<String>(
                    title: Text(_getThemeDisplayName(theme)),
                    value: theme,
                    groupValue: _preferences!.theme,
                    onChanged: (value) {
                      setState(() {
                        _preferences = _preferences!.copyWith(theme: value);
                      });
                      // 更新主题提供者
                      switch (value) {
                        case 'light':
                          themeProvider.setLightMode();
                          break;
                        case 'dark':
                          themeProvider.setDarkMode();
                          break;
                        case 'system':
                          themeProvider.setSystemMode();
                          break;
                      }
                    },
                    contentPadding: EdgeInsets.zero,
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguagePreference() {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageProvider.getText('language'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...['zh-CN', 'en-US'].map((language) {
                  return RadioListTile<String>(
                    title: Text(_getLanguageDisplayName(language)),
                    value: language,
                    groupValue: _preferences!.language,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _preferences =
                              _preferences!.copyWith(language: value);
                        });
                        // 更新语言提供者
                        languageProvider.setLanguageFromString(value);
                      }
                    },
                    contentPadding: EdgeInsets.zero,
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFunctionPreferences() {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(languageProvider.getText('enable_notifications')),
                  subtitle: Text(languageProvider
                      .getText('enable_notifications_subtitle')),
                  value: _preferences!.enableNotifications,
                  onChanged: (value) {
                    setState(() {
                      _preferences =
                          _preferences!.copyWith(enableNotifications: value);
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(languageProvider.getText('enable_animations')),
                  subtitle: Text(
                      languageProvider.getText('enable_animations_subtitle')),
                  value: _preferences!.enableAnimations,
                  onChanged: (value) {
                    setState(() {
                      _preferences =
                          _preferences!.copyWith(enableAnimations: value);
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReadingPreferences() {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 默认分类
                ListTile(
                  title: Text(languageProvider.getText('default_category')),
                  subtitle: Text(
                      _getCategoryDisplayName(_preferences!.defaultCategory)),
                  trailing: const Icon(Icons.arrow_drop_down),
                  onTap: () => _showCategoryPicker(languageProvider),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),

                // 自动播放设置
                SwitchListTile(
                  title: Text(languageProvider.getText('auto_play')),
                  subtitle:
                      Text(languageProvider.getText('auto_play_subtitle')),
                  value: _preferences!.autoPlay,
                  onChanged: (value) {
                    setState(() {
                      _preferences = _preferences!.copyWith(autoPlay: value);
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                ),

                // 自动播放间隔
                if (_preferences!.autoPlay) ...[
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        languageProvider.getText('switch_interval'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: _preferences!.autoPlayInterval.toDouble(),
                        min: 10,
                        max: 120,
                        divisions: 11,
                        label:
                            '${_preferences!.autoPlayInterval}${languageProvider.isChinese ? '秒' : 's'}',
                        onChanged: (value) {
                          setState(() {
                            _preferences = _preferences!
                                .copyWith(autoPlayInterval: value.round());
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSaveButton() {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _savePreferences,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              elevation: 2,
            ),
            child: Text(
              languageProvider.getText('save_settings'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCategoryPicker(LanguageProvider languageProvider) async {
    final categories = ['全部', '人生感悟', '成功励志', '科技创新', '人生哲学', '文学经典'];

    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              languageProvider.getText('select_category'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...categories.map((category) => ListTile(
                  title: Text(_getCategoryDisplayName(category)),
                  trailing: category == _preferences!.defaultCategory
                      ? const Icon(Icons.check, color: Colors.blue)
                      : null,
                  onTap: () => Navigator.pop(context, category),
                )),
          ],
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _preferences = _preferences!.copyWith(defaultCategory: result);
      });
    }
  }

  Future<void> _savePreferences() async {
    setState(() {
      _isLoading = true;
    });

    final userProvider = context.read<UserProvider>();
    final success = await userProvider.updateUserPreferences(_preferences!);

    setState(() {
      _isLoading = false;
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(context.read<LanguageProvider>().getText('settings_saved')),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(userProvider.error ??
              context.read<LanguageProvider>().getText('settings_save_failed')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getThemeDisplayName(String theme) {
    final languageProvider = context.read<LanguageProvider>();
    switch (theme) {
      case 'light':
        return languageProvider.getText('theme_light');
      case 'dark':
        return languageProvider.getText('theme_dark');
      case 'system':
        return languageProvider.getText('theme_system');
      case 'mode':
        return languageProvider.getText('theme');
      default:
        return theme;
    }
  }

  String _getLanguageDisplayName(String language) {
    final languageProvider = context.read<LanguageProvider>();
    switch (language) {
      case 'zh-CN':
        return languageProvider.getText('language_zh');
      case 'en-US':
        return languageProvider.getText('language_en');
      default:
        return language;
    }
  }

  String _getCategoryDisplayName(String category) {
    final languageProvider = context.read<LanguageProvider>();
    switch (category) {
      case '全部':
        return languageProvider.getText('category_all');
      case '人生感悟':
        return languageProvider.getText('category_life');
      case '成功励志':
        return languageProvider.getText('category_success');
      case '科技创新':
        return languageProvider.getText('category_tech');
      case '人生哲学':
        return languageProvider.getText('category_philosophy');
      case '文学经典':
        return languageProvider.getText('category_literature');
      default:
        return category;
    }
  }

  Widget _buildProfileSection(User? user) {
    if (user == null) {
      return const SizedBox();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 用户头像
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: user.avatarColor.isNotEmpty
                        ? Color(
                            int.parse(user.avatarColor.replaceAll('#', '0xFF')))
                        : Colors.blue,
                    backgroundImage: user.avatar != null &&
                            user.avatar!.isNotEmpty
                        ? NetworkImage(
                            '${user.avatar!}?t=${DateTime.now().millisecondsSinceEpoch}')
                        : null,
                    child: user.avatar == null || user.avatar!.isEmpty
                        ? Text(
                            user.initials,
                            style: const TextStyle(
                                fontSize: 36, color: Colors.white),
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: IconButton(
                      icon: const Icon(Icons.edit, color: Colors.white),
                      onPressed: () => _showEditAvatarDialog(),
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        shape: const CircleBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 昵称编辑
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  user.displayName,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _showEditNicknameDialog(user),
                  child: Consumer<LanguageProvider>(
                    builder: (context, languageProvider, child) {
                      return Text(languageProvider.getText('edit_nickname'));
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditNicknameDialog(User user) async {
    final TextEditingController nicknameController =
        TextEditingController(text: user.nickname);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return Text(languageProvider.getText('edit_nickname'));
          },
        ),
        content: TextField(
          controller: nicknameController,
          decoration: InputDecoration(
            labelText: context.read<LanguageProvider>().getText('nickname'),
            hintText:
                context.read<LanguageProvider>().getText('enter_nickname'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Text(languageProvider.getText('cancel'));
              },
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, nicknameController.text.trim()),
            child: Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Text(languageProvider.getText('save'));
              },
            ),
          ),
        ],
      ),
    );

    if (result != null && result != user.nickname) {
      final userProvider = context.read<UserProvider>();
      final success = await userProvider.updateProfile(nickname: result);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                context.read<LanguageProvider>().getText('nickname_updated')),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(context.read<LanguageProvider>().getText('update_failed')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showEditAvatarDialog() async {
    final TextEditingController avatarController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return Text(languageProvider.getText('edit_avatar'));
          },
        ),
        content: TextField(
          controller: avatarController,
          decoration: InputDecoration(
            labelText: context.read<LanguageProvider>().getText('avatar_url'),
            hintText:
                context.read<LanguageProvider>().getText('enter_avatar_url'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Text(languageProvider.getText('cancel'));
              },
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, avatarController.text.trim()),
            child: Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Text(languageProvider.getText('save'));
              },
            ),
          ),
        ],
      ),
    );

    if (result != null) {
      final userProvider = context.read<UserProvider>();
      final success = await userProvider.updateProfile(avatar: result);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                context.read<LanguageProvider>().getText('avatar_updated')),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(context.read<LanguageProvider>().getText('update_failed')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
