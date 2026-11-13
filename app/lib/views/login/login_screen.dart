import 'package:flutter/material.dart';

import '../../models/login_texts.dart';
import '../../models/member_type.dart';

/// 로그인 화면. 앱을 켜면 맨 처음 나온다. (로그인 PRD 4장)
/// Figma: docs/figma/login_personal.png, login_company.png
/// 버튼·입력 칸·알약 탭 모양은 app_theme.dart의 테마를 그대로 쓴다.
/// 로그인·회원가입 동작은 4단계(로직 연결)에서 붙인다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 24; // 화면 양옆 여백
  static const double _loginButtonWidthFactor = 0.6; // 로그인 버튼은 입력 칸보다 좁게
  static const double _tabWidth = 220; // 알약 탭 너비
  static const double _buttonGap = 48; // 로그인 버튼과 회원가입 버튼 사이

  /// 탭 순서: Figma대로 왼쪽 개인 회원, 오른쪽 기업 회원
  static const List<MemberType> _tabOrder = [
    MemberType.individual,
    MemberType.company,
  ];

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// 고른 탭. 처음에는 개인 회원 (PRD 10-5)
  MemberType _memberType = MemberType.individual;

  /// 오류 안내 문구. 4단계에서 LoginProvider가 채운다.
  final String? _errorMessage = null;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLoginPressed() {
    // 4단계: LoginProvider로 로그인
  }

  void _onSignupPressed() {
    // 4단계: 회원가입("준비 중") 화면 열기
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
          child: Column(
            children: [
              const SizedBox(height: 48),
              Text(LoginTexts.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 56),
              SizedBox(
                width: _tabWidth,
                child: SegmentedButton<MemberType>(
                  showSelectedIcon: false,
                  segments: [
                    for (final type in _tabOrder)
                      ButtonSegment(value: type, label: Text(type.label)),
                  ],
                  selected: {_memberType},
                  onSelectionChanged: (selected) =>
                      setState(() => _memberType = selected.first),
                ),
              ),
              const SizedBox(height: 56),
              TextField(
                key: const Key('login_email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: LoginTexts.emailHint(_memberType),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('login_password'),
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: LoginTexts.passwordHint(_memberType),
                ),
                onSubmitted: (_) => _onLoginPressed(),
              ),
              // 오류 안내 (Figma에는 없음, PRD 3-f)
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FractionallySizedBox(
                widthFactor: _loginButtonWidthFactor,
                child: FilledButton(
                  onPressed: _onLoginPressed,
                  child: const Text(LoginTexts.loginButton),
                ),
              ),
              // 회원가입 버튼은 로그인 버튼 바로 아래에 붙인다
              const SizedBox(height: _buttonGap),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _onSignupPressed,
                  child: const Text(LoginTexts.signupButton),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
