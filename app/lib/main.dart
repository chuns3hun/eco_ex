import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'core/api_config.dart';

void main() {
  runApp(const EcoExApp());
}

class EcoExApp extends StatelessWidget {
  const EcoExApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '에코엑스',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const ServerCheckPage(),
    );
  }
}

class ServerCheckPage extends StatefulWidget {
  const ServerCheckPage({super.key});

  @override
  State<ServerCheckPage> createState() => _ServerCheckPageState();
}

class _ServerCheckPageState extends State<ServerCheckPage> {
  String _result = '버튼을 눌러 서버 연결을 확인하세요.';
  bool _loading = false;

  Future<void> _checkServer() async {
    setState(() => _loading = true);
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/health/db/'))
          .timeout(const Duration(seconds: 5));
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      setState(() {
        _result = '응답 코드: ${response.statusCode}\n\n'
            '테이블:\n${(body['tables'] as List).join('\n')}';
      });
    } catch (e) {
      setState(() => _result = '연결 실패\n$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('서버 연결 확인')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: _loading ? null : _checkServer,
              child: Text(_loading ? '확인 중...' : '서버 연결 확인'),
            ),
            const SizedBox(height: 16),
            Expanded(child: SingleChildScrollView(child: Text(_result))),
          ],
        ),
      ),
    );
  }
}