import 'package:flutter/material.dart';

class LanguageProvider with ChangeNotifier {
  Locale _locale = const Locale('zh', 'CN');

  Locale get locale => _locale;

  // 获取支持的语言列表
  List<Locale> get supportedLocales => [
        const Locale('zh', 'CN'), // 简体中文
        const Locale('en', 'US'), // 英语
      ];

  // 设置语言
  void setLocale(Locale locale) {
    if (supportedLocales.contains(locale)) {
      _locale = locale;
      notifyListeners();
    }
  }

  // 从字符串设置语言
  void setLanguageFromString(String languageCode) {
    switch (languageCode) {
      case 'zh-CN':
        _locale = const Locale('zh', 'CN');
        break;
      case 'en-US':
        _locale = const Locale('en', 'US');
        break;
      default:
        _locale = const Locale('zh', 'CN');
        break;
    }
    notifyListeners();
  }

  // 获取当前语言的字符串表示
  String get currentLanguageCode {
    if (_locale.languageCode == 'zh' && _locale.countryCode == 'CN') {
      return 'zh-CN';
    } else if (_locale.languageCode == 'en' && _locale.countryCode == 'US') {
      return 'en-US';
    }
    return 'zh-CN';
  }

  // 获取语言显示名称
  String get displayName {
    switch (currentLanguageCode) {
      case 'zh-CN':
        return '简体中文';
      case 'en-US':
        return 'English';
      default:
        return '简体中文';
    }
  }

  // 检查是否为中文
  bool get isChinese => _locale.languageCode == 'zh';

  // 检查是否为英文
  bool get isEnglish => _locale.languageCode == 'en';

  // 获取本地化的文本
  String getText(String key) {
    if (isChinese) {
      return _getChineseText(key);
    } else {
      return _getEnglishText(key);
    }
  }

  // 中文文本映射
  String _getChineseText(String key) {
    const Map<String, String> chineseTexts = {
      // 应用标题
      'app_title': 'SentenSense',

      // 导航和界面
      'home': '首页',
      'login': '登录',
      'register': '注册',
      'logout': '退出登录',
      'profile': '个人资料',
      'preferences': '偏好设置',
      'favorites': '我的收藏',
      'history': '阅读历史',

      // 主题设置
      'theme': '外观',
      'theme_light': '浅色模式',
      'theme_dark': '深色模式',
      'theme_system': '跟随系统',

      // 语言设置
      'language': '语言',
      'language_zh': '简体中文',
      'language_en': 'English',

      // 功能设置
      'functions': '功能',
      'enable_notifications': '启用通知',
      'enable_notifications_subtitle': '接收每日推荐通知',
      'enable_animations': '启用动画',
      'enable_animations_subtitle': '显示动画效果',

      // 阅读设置
      'reading': '阅读',
      'default_category': '默认分类',
      'auto_play': '自动播放',
      'auto_play_subtitle': '自动切换下一条内容',
      'switch_interval': '切换间隔',

      // 分类
      'category_all': '全部',
      'category_life': '人生感悟',
      'category_success': '成功励志',
      'category_tech': '科技创新',
      'category_philosophy': '人生哲学',
      'category_literature': '文学经典',

      // 消息
      'save_settings': '保存设置',
      'settings_saved': '设置已保存',
      'settings_save_failed': '保存失败',
      'select_category': '选择默认分类',

      // 用户信息
      'welcome': '欢迎',
      'username': '用户名',
      'email': '邮箱',
      'nickname': '昵称',
      'edit_nickname': '编辑昵称',
      'enter_nickname': '输入昵称',
      'avatar_url': '头像URL',
      'edit_avatar': '编辑头像',
      'enter_avatar_url': '输入头像URL',
      'nickname_updated': '昵称已更新',
      'avatar_updated': '头像已更新',
      'update_failed': '更新失败',
      'cancel': '取消',
      'save': '保存',
      'password': '密码',
      'confirm_password': '确认密码',

      // 其他
      'search_hint': '搜索名言...',
      'tap_to_switch': '点击卡片切换',
      'long_press_menu': '长按菜单',
    };

    return chineseTexts[key] ?? key;
  }

  // 英文文本映射
  String _getEnglishText(String key) {
    const Map<String, String> englishTexts = {
      // 应用标题
      'app_title': 'SentenSense',

      // 导航和界面
      'home': 'Home',
      'login': 'Login',
      'register': 'Register',
      'logout': 'Logout',
      'profile': 'Profile',
      'preferences': 'Preferences',
      'favorites': 'Favorites',
      'history': 'History',

      // 主题设置
      'theme': 'Theme',
      'theme_light': 'Light Mode',
      'theme_dark': 'Dark Mode',
      'theme_system': 'System Default',

      // 语言设置
      'language': 'Language',
      'language_zh': '简体中文',
      'language_en': 'English',

      // 功能设置
      'functions': 'Functions',
      'enable_notifications': 'Enable Notifications',
      'enable_notifications_subtitle':
          'Receive daily recommendation notifications',
      'enable_animations': 'Enable Animations',
      'enable_animations_subtitle': 'Show animation effects',

      // 阅读设置
      'reading': 'Reading',
      'default_category': 'Default Category',
      'auto_play': 'Auto Play',
      'auto_play_subtitle': 'Automatically switch to next content',
      'switch_interval': 'Switch Interval',

      // 分类
      'category_all': 'All',
      'category_life': 'Life Insights',
      'category_success': 'Success & Motivation',
      'category_tech': 'Technology & Innovation',
      'category_philosophy': 'Life Philosophy',
      'category_literature': 'Literary Classics',

      // 消息
      'save_settings': 'Save Settings',
      'settings_saved': 'Settings saved',
      'settings_save_failed': 'Save failed',
      'select_category': 'Select Default Category',

      // 用户信息
      'welcome': 'Welcome',
      'username': 'Username',
      'email': 'Email',
      'nickname': 'Nickname',
      'edit_nickname': 'Edit Nickname',
      'enter_nickname': 'Enter nickname',
      'avatar_url': 'Avatar URL',
      'edit_avatar': 'Edit Avatar',
      'enter_avatar_url': 'Enter avatar URL',
      'nickname_updated': 'Nickname updated',
      'avatar_updated': 'Avatar updated',
      'update_failed': 'Update failed',
      'cancel': 'Cancel',
      'save': 'Save',
      'password': 'Password',
      'confirm_password': 'Confirm Password',

      // 其他
      'search_hint': 'Search quotes...',
      'tap_to_switch': 'Tap to switch',
      'long_press_menu': 'Long press for menu',
    };

    return englishTexts[key] ?? key;
  }
}
