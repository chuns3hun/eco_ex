import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/login/login_provider.dart';
import '../../features/login/login_service.dart';
import '../../models/login_texts.dart';
import '../../models/member_type.dart';
import '../main/main_tab_screen.dart';
import '../signup/signup_screen.dart';

/// 로그인 화면. 앱을 켜면 맨 처음 나온다. (로그인 PRD 4장)
/// Figma: docs/figma/login_personal.png, login_company.png
/// 버튼·입력 칸·알약 탭 모양은 app_theme.dart의 테마를 그대로 쓴다.
/// 상태와 이벤트는 LoginProvider가 갖고, 이 화면은 그리기와 화면 이동만 한다.
class LoginScreen extends StatelessWidget {
  const LoginScreen({
    super.key,
    this.loginService,
    this.initialMemberType = MemberType.individual,
    this.initialEmail = '',
  });

  /// 테스트에서 더미 지연 시간 등을 바꿀 때 넣는다. 앱에서는 비워 둔다.
  final LoginService? loginService;

  /// 회원가입을 마치고 오면 가입한 회원 종류 탭과 이메일을 미리 채운다 (회원가입 PRD 3-e)
  final MemberType initialMemberType;
  final String initialEmail;

  @override
  Widget build(BuildContext context) {
    // LoginProvider는 로그인 화면 안에서만 쓴다 (PRD 10-16)
    return ChangeNotifierProvider<LoginProvider>(
      create: (context) => LoginProvider(
        auth: context.read<AuthProvider>(),
        service: loginService,
        initialMemberType: initialMemberType,
      ),
      child: _LoginView(initialEmail: initialEmail),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView({required this.initialEmail});

  final String initialEmail;

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 24; // 화면 양옆 여백
  static const double _loginButtonWidthFactor = 0.6; // 로그인 버튼은 입력 칸보다 좁게
  static const double _tabWidth = 220; // 알약 탭 너비
  static const double _buttonGap = 48; // 로그인 버튼과 회원가입 버튼 사이
  static const double _loadingSize = 22; // 로그인 버튼 안 로딩 표시 크기

  /// 탭 순서: Figma대로 왼쪽 개인 회원, 오른쪽 기업 회원
  static const List<MemberType> _tabOrder = [
    MemberType.individual,
    MemberType.company,
  ];

  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    FocusScope.of(context).unfocus(); // 키보드 내리기
    final provider = context.read<LoginProvider>();
    if (provider.isLoading) return;

    final success = await provider.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;

    if (success) {
      // 로그인 화면을 홈으로 바꿔 치운다. 뒤로 가기로 돌아오지 않는다 (PRD 3-c)
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MainTabScreen()),
      );
    } else if (provider.errorMessage != LoginTexts.emptyFields) {
      // 실패하면 이메일은 남기고 비밀번호만 지운다 (PRD 10-7)
      _passwordController.clear();
    }
  }

  /// 회원가입: 지금은 "준비 중" 화면을 위로 연다 (PRD 3-e)
  /// 회원가입 화면을 위로 연다. 고른 탭을 그대로 넘긴다 (회원가입 PRD 10-3)
  void _onSignupPressed() {
    final memberType = context.read<LoginProvider>().memberType;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignupScreen(initialMemberType: memberType),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<LoginProvider>();
    final memberType = provider.memberType;
    final errorMessage = provider.errorMessage;
    // 로그인 Figma는 안내 글자가 굵은 검정이다 (테마 기본은 회색 보통 글자)
    final hintStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.bold,
      color: theme.colorScheme.onSurface,
    );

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
                  selected: {memberType},
                  // 로딩 중에는 탭을 바꿀 수 없다 (PRD 3-c)
                  onSelectionChanged: provider.isLoading
                      ? null
                      : (selected) => provider.selectMemberType(selected.first),
                ),
              ),
              const SizedBox(height: 56),
              TextField(
                key: const Key('login_email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.center,
                enabled: !provider.isLoading,
                decoration: InputDecoration(
                  hintText: LoginTexts.emailHint(memberType),
                  hintStyle: hintStyle,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('login_password'),
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                enabled: !provider.isLoading,
                decoration: InputDecoration(
                  hintText: LoginTexts.passwordHint(memberType),
                  hintStyle: hintStyle,
                ),
                onSubmitted: (_) => _onLoginPressed(),
              ),
              // 오류 안내 (Figma에는 없음, PRD 3-f)
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage,
                  key: const Key('login_error'),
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
                  // 로딩 중에도 초록을 유지하고, 다시 누르면 무시한다
                  onPressed: _onLoginPressed,
                  child: provider.isLoading
                      ? SizedBox.square(
                          dimension: _loadingSize,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : const Text(LoginTexts.loginButton),
                ),
              ),
              const SizedBox(height: _buttonGap),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: provider.isLoading ? null : _onSignupPressed,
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
