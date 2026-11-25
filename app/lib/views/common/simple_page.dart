import 'package:flutter/material.dart';

/// 앱바와 가운데 내용 하나만 있는 화면.
/// 로딩·오류(다시 시도)·빈 화면처럼 본 화면을 그리기 전에 보여 준다.
class SimplePage extends StatelessWidget {
  const SimplePage({
    super.key,
    required this.title,
    required this.child,
    this.centerTitle,
  });

  final String title;
  final Widget child;

  /// 앱바 제목을 가운데에 둘지 (본 화면과 맞춘다. 없으면 기본값)
  final bool? centerTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: centerTitle),
      body: Center(child: child),
    );
  }
}
