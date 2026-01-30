import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/quote.dart';
import '../providers/user_provider.dart';
import 'package:provider/provider.dart';

class PublishSentenceScreen extends StatefulWidget {
  const PublishSentenceScreen({super.key});

  @override
  State<PublishSentenceScreen> createState() => _PublishSentenceScreenState();
}

class _PublishSentenceScreenState extends State<PublishSentenceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  final _authorController = TextEditingController();
  final _categoryController = TextEditingController();
  final _sourceController = TextEditingController();
  bool _isPublishing = false;

  Future<void> _publishSentence() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isPublishing = true;
    });

    try {
      final databaseService = DatabaseService();
      // 初始化数据库服务
      await databaseService.init();

      // 创建新的Quote对象
      final newQuote = Quote(
        id: 0, // 数据库会自动生成ID
        text: _textController.text.trim(),
        author: _authorController.text.trim(),
        source: _sourceController.text.trim(),
        category: _categoryController.text.trim().isEmpty
            ? '人生感悟'
            : _categoryController.text.trim(),
        tags: [], // 默认空标签
        priority: 1, // 默认优先级
      );

      // 插入到数据库
      await databaseService.insertQuote(newQuote);

      // 显示成功消息
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('句子发布成功！')),
      );

      // 清空表单
      _formKey.currentState!.reset();
      _textController.clear();
      _authorController.clear();
      _categoryController.clear();
      _sourceController.clear();

      // 返回上一页
      Navigator.pop(context);
    } catch (e) {
      print('发布句子失败: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('发布失败，请稍后重试')),
      );
    } finally {
      setState(() {
        _isPublishing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('发布新句子'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF333333),
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 句子内容
              TextFormField(
                controller: _textController,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: '句子内容',
                  hintText: '写下你的句子...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '请输入句子内容';
                  }
                  if (value.trim().length < 5) {
                    return '句子内容太短';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // 作者
              TextFormField(
                controller: _authorController,
                decoration: InputDecoration(
                  labelText: '作者',
                  hintText: '请输入作者（可选）',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value != null && value.trim().isEmpty) {
                    return null; // 作者可选
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // 分类
              TextFormField(
                controller: _categoryController,
                decoration: InputDecoration(
                  labelText: '分类',
                  hintText: '例如：人生感悟、励志、心态（可选）',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16.0),

              // 来源
              TextFormField(
                controller: _sourceController,
                decoration: InputDecoration(
                  labelText: '来源',
                  hintText: '例如：书籍、电影、网站（可选）',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 32.0),

              // 发布按钮
              ElevatedButton(
                onPressed: _isPublishing ? null : _publishSentence,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 18.0),
                ),
                child: _isPublishing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('发布句子'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
