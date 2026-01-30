import 'package:flutter/material.dart';
import '../services/user_service.dart';

class SuShiChatScreen extends StatefulWidget {
  const SuShiChatScreen({super.key});

  @override
  State<SuShiChatScreen> createState() => _SuShiChatScreenState();
}

class _SuShiChatScreenState extends State<SuShiChatScreen> {
  final UserService _userService = UserService();
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  double _optimismValue = 50.0; // 初始乐观值 50%

  @override
  void initState() {
    super.initState();
    _messages.add({
      'text': '老夫苏轼，字子瞻，号东坡居士。今日与君有缘，不妨畅所欲言，共话人生。',
      'isUser': false,
      'timestamp': DateTime.now(),
      'optimismIncrease': null, // 初始消息没有乐观值增加
    });
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text.trim();
    _messageController.clear();

    setState(() {
      _messages.add({
        'text': message,
        'isUser': true,
        'timestamp': DateTime.now(),
      });
      _isLoading = true;
    });

    try {
      final response = await _userService.generateSuShiAnswer(message);

      // 计算乐观值增加（基于回答长度和内容）
      double optimismIncrease = _calculateOptimismIncrease(response);

      setState(() {
        _optimismValue = (_optimismValue + optimismIncrease).clamp(0.0, 100.0);
        _messages.add({
          'text': response,
          'isUser': false,
          'timestamp': DateTime.now(),
          'optimismIncrease': optimismIncrease,
        });
      });
    } catch (e) {
      setState(() {
        _messages.add({
          'text': '今日风大，老夫有些倦了，改日再与君细谈。',
          'isUser': false,
          'timestamp': DateTime.now(),
        });
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  double _calculateOptimismIncrease(String response) {
    // 基于回答长度和关键词计算乐观值增加
    double baseIncrease = 10.0;

    // 如果回答较长，增加更多乐观值
    if (response.length > 50) {
      baseIncrease += 5.0;
    }
    if (response.length > 100) {
      baseIncrease += 5.0;
    }

    // 检查乐观关键词
    final optimisticKeywords = [
      '豁达',
      '乐观',
      '笑',
      '快乐',
      '希望',
      '人生',
      '自然',
      '明月',
      '清风',
      '自由'
    ];
    int keywordCount = optimisticKeywords
        .where((keyword) => response.contains(keyword))
        .length;
    baseIncrease += keywordCount * 2.0;

    return baseIncrease.clamp(5.0, 20.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true, // 确保键盘弹出时调整布局
      appBar: AppBar(
        title: const Text('苏轼'),
        backgroundColor: Colors.brown[50],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        reverse: true,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.brown[50]!,
                Colors.orange[50]!,
              ],
            ),
          ),
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height -
                AppBar().preferredSize.height,
          ),
          child: Column(
            children: [
              // 乐观值进度条
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '苏轼的豁达度',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                          ),
                        ),
                        Text(
                          '${_optimismValue.toInt()}%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _optimismValue / 100,
                        backgroundColor: Colors.brown[100],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _optimismValue >= 80
                              ? Colors.green
                              : _optimismValue >= 50
                                  ? Colors.orange
                                  : Colors.red,
                        ),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                height: MediaQuery.of(context).size.height -
                    AppBar().preferredSize.height -
                    200,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final isUser = message['isUser'] as bool;
                    final optimismIncrease =
                        message['optimismIncrease'] as double?;

                    return Container(
                      margin: EdgeInsets.only(
                        bottom: 12.0,
                        left: isUser ? 40.0 : 0.0,
                        right: isUser ? 0.0 : 40.0,
                      ),
                      child: Column(
                        crossAxisAlignment: isUser
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          if (!isUser && optimismIncrease != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green[100],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '豁达度: +${optimismIncrease.toInt()}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.green[800],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 12.0,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isUser ? Colors.brown[600] : Colors.white,
                                borderRadius: BorderRadius.circular(16.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                message['text'] as String,
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.black87,
                                  fontSize: 16.0,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.brown),
                  ),
                ),

              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: '与苏轼畅谈...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.brown[50],
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 12.0,
                          ),
                        ),
                        maxLines: null,
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    CircleAvatar(
                      radius: 24.0,
                      backgroundColor: Colors.brown[600],
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
