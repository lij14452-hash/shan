import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

class WeatherProvider extends ChangeNotifier {
  String _weatherType = 'clear'; // 默认天气类型
  String _cityName = '未知城市';
  double _temperature = 25.0;
  bool _isLoading = false;
  String _errorMessage = '';

  // 获取天气类型
  String get weatherType => _weatherType;

  // 获取城市名称
  String get cityName => _cityName;

  // 获取温度
  double get temperature => _temperature;

  // 获取加载状态
  bool get isLoading => _isLoading;

  // 获取错误信息
  String get errorMessage => _errorMessage;

  // 检查是否是雨天
  bool get isRainy =>
      _weatherType.toLowerCase().contains('雨') ||
      _weatherType.toLowerCase().contains('drizzle') ||
      _weatherType.toLowerCase().contains('thunderstorm');

  // 获取言溯风开场白
  String get yansuOpeningLine {
    switch (_weatherType) {
      case '晴':
        return '光线波长正合适，适合出门产生一些无用的多巴胺。';
      case '阴':
        return '云层厚度 80%，漫反射光线最适合阅读。';
      case '小雨':
      case '中雨':
      case '大雨':
      case '暴雨':
        return '窗外雨声属于白噪音，能掩盖你那些浮躁的杂念。';
      case '雪':
      case '小雪':
      case '中雪':
      case '大雪':
      case '暴雪':
        return '水分子的六角对称结晶，是自然界少有的严谨。';
      default:
        return '天气数据加载中...';
    }
  }

  // 获取背景滤镜建议
  Color get backgroundFilterColor {
    switch (_weatherType) {
      case '晴':
        return Colors.yellow.withOpacity(0.1);
      case '阴':
        return Colors.blueGrey.withOpacity(0.1);
      case '小雨':
      case '中雨':
      case '大雨':
      case '暴雨':
        return Colors.blue.withOpacity(0.2);
      case '雪':
      case '小雪':
      case '中雪':
      case '大雪':
      case '暴雪':
        return Colors.white.withOpacity(0.2);
      default:
        return Colors.transparent;
    }
  }

  // 初始化天气数据
  Future<void> initialize() async {
    try {
      await _getCurrentLocation();
    } catch (e) {
      // 如果获取位置失败，使用固定的雨天主题，确保各平台一致
      setState(() {
        _weatherType = 'Rain';
        _cityName = '北京';
        _temperature = 20.0;
        _isLoading = false;
      });
    }
  }

  // 获取当前位置
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // 请求位置权限
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = '位置服务未启用';
          _isLoading = false;
        });
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          setState(() {
            _errorMessage = '位置权限被拒绝';
            _isLoading = false;
          });
          return;
        }
      }

      // 获取位置
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low);
      await _getWeatherByLocation(position.latitude, position.longitude);
    } catch (e) {
      setState(() {
        _errorMessage = '获取位置失败: $e';
        _isLoading = false;
      });
      // 模拟天气数据
      _mockWeatherData();
    }
  }

  // 根据位置获取天气
  Future<void> _getWeatherByLocation(double latitude, double longitude) async {
    try {
      // 使用和风天气 API
      final apiKey = '7dc3d170f1cf48e5988fcc2ecc0ec9ae'; // 用户提供的 API Key
      final url =
          'https://devapi.qweather.com/v7/weather/now?location=$longitude,$latitude&key=$apiKey';

      print('请求天气 API: $url');
      final response = await http.get(Uri.parse(url));
      print('天气 API 响应: ${response.statusCode} ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '200') {
          setState(() {
            _weatherType = data['now']['text'] ?? '晴';
            _cityName = data['now']['obsTime'] ?? '未知城市';
            _temperature = double.tryParse(data['now']['temp'] ?? '25') ?? 25.0;
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = '获取天气数据失败: ${data['code']} ${data['msg']}';
            _isLoading = false;
          });
          // 模拟天气数据
          _mockWeatherData();
        }
      } else {
        setState(() {
          _errorMessage = '获取天气数据失败: ${response.statusCode}';
          _isLoading = false;
        });
        // 模拟天气数据
        _mockWeatherData();
      }
    } catch (e) {
      setState(() {
        _errorMessage = '获取天气数据失败: $e';
        _isLoading = false;
      });
      // 模拟天气数据
      _mockWeatherData();
    }
  }

  // 模拟天气数据（用于测试）
  void _mockWeatherData() {
    // 随机模拟天气类型
    final weatherTypes = [
      'Clear',
      'Clouds',
      'Rain',
      'Drizzle',
      'Thunderstorm',
      'Snow'
    ];
    final random = Random();

    // 80%的概率模拟雨天，用于测试
    final isRainy = random.nextDouble() < 0.8;

    setState(() {
      _weatherType =
          isRainy ? 'Rain' : weatherTypes[random.nextInt(weatherTypes.length)];
      _cityName = '北京';
      _temperature = 20.0 + random.nextDouble() * 10.0;
      _isLoading = false;
    });
  }

  // 刷新天气数据
  Future<void> refreshWeather() async {
    await _getCurrentLocation();
  }

  // 手动切换到雨天主题
  void setRainyTheme() {
    setState(() {
      _weatherType = '小雨';
      _cityName = '北京';
      _temperature = 18.0;
    });
  }

  // 手动切换到晴天主题
  void setSunnyTheme() {
    setState(() {
      _weatherType = '晴';
      _cityName = '北京';
      _temperature = 25.0;
    });
  }

  // 设置状态并通知监听器
  void setState(VoidCallback callback) {
    callback();
    notifyListeners();
  }
}
