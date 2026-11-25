import 'package:flutter/material.dart';

/// 화면 아래에 안내 문구를 잠깐 띄운다. 떠 있던 안내는 먼저 지운다.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}
