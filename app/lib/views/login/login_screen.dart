import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../features/auth/auth_provider.dart';
import '../../models/member_type.dart';
import '../signup/signup_screen.dart';
import '../main/main_tab_screen.dart';

/// 로그인 화면
/// - 개인 회원 / 기업 회원 토글로 로그인할 회원 종류를 고른다.
/// - 로그인 버튼 → AuthProvider.login → 성공하면 임시 홈, 실패하면 SnackBar
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.initialMemberType = MemberType.individual,
    this.initialEmail,
  });

  /// 회원가입 직후에는 가입한 회원 종류 탭과 이메일을 미리 채워 둔다.
  final MemberType initialMemberType;
  final String? initialEmail;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late MemberType _memberType = widget.initialMemberType;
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

  void _changeMemberType(MemberType type) {
    // 회원 종류를 바꾸면 입력한 내용을 비운다. (다른 계정 정보가 섞이지 않게)
    setState(() {
      _memberType = type;
      _emailController.clear();
      _passwordController.clear();
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('이메일과 비밀번호를 입력해 주세요.');
      return;
    }

    FocusScope.of(context).unfocus(); // 키보드 내리기

    final auth = context.read<AuthProvider>();
    final success = await auth.login(
      memberType: _memberType,
      email: email,
      password: password,
    );
    if (!mounted) return;

    if (success) {
      // pushReplacement: 뒤로 가기를 눌러도 로그인 화면으로 돌아오지 않는다.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainTabScreen()),
      );
    } else {
      _showMessage(auth.errorMessage ?? '로그인에 실패했습니다.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = _memberType.label;
    // isLoading이 바뀌면 이 화면이 다시 그려진다.
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      // SafeArea: 상태바·하단 내비게이션 바(시스템 영역)를 피한다.
      // minimum: 시스템 영역이 0으로 잡히는 기기에서도 아래에 최소 16 여백을 둔다.
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        // 키보드가 올라와도 화면이 넘치지 않게 스크롤을 넣고,
        // 내용이 짧을 때는 회원가입 버튼이 맨 아래에 붙게 한다.
        //
        // 구조: 스크롤 > 최소 높이 = 화면 높이 > Column(위쪽 묶음 ↕ 아래쪽 묶음)
        // - spaceBetween: 남는 공간을 두 묶음 사이에 넣어 회원가입 버튼을 아래로 민다.
        // - 화면보다 내용이 길면(키보드가 올라오면) Column이 그만큼 길어지고 스크롤된다.
        // (IntrinsicHeight는 입력칸 높이를 미리 "추정"하다 실제 높이와 1px 어긋나
        //  넘침 오류가 났기 때문에 쓰지 않는다.)
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── 위쪽 묶음: 제목, 토글, 입력칸, 로그인 버튼
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 56),
                        const Text(
                          'Login',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 64),
                        Center(
                          child: _MemberTypeToggle(
                            selected: _memberType,
                            onChanged: isLoading ? null : _changeMemberType,
                          ),
                        ),
                        const SizedBox(height: 64),
                        _LoginInput(
                          controller: _emailController,
                          hint: '$label 이메일',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 12),
                        _LoginInput(
                          controller: _passwordController,
                          hint: '$label 비밀번호',
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _login(), // 키보드의 완료 버튼
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 28),
                        Center(
                          child: SizedBox(
                            width: 150,
                            height: 48,
                            child: FilledButton(
                              // 로딩 중에는 버튼을 막아 두 번 눌리지 않게 한다.
                              onPressed: isLoading ? null : _login,
                              style: _buttonStyle,
                              child: isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('로그인'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // ── 아래쪽 묶음: 회원가입 버튼
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 40),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            // 지금 고른 회원 종류 탭으로 회원가입 화면을 연다.
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    SignupScreen(initialType: _memberType),
                              ),
                            ),
                            style: _buttonStyle,
                            child: const Text('회원가입'),
                          ),
                        ),
                        const SizedBox(height: 40), // Figma처럼 버튼 아래 여백
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _buttonStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
  // 로딩 중(버튼이 막혀 있을 때)에도 초록색을 유지한다.
  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
  disabledForegroundColor: Colors.white,
  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

/// 개인 회원 / 기업 회원 선택 토글 (Figma의 알약 모양 버튼)
class _MemberTypeToggle extends StatelessWidget {
  const _MemberTypeToggle({required this.selected, required this.onChanged});

  final MemberType selected;
  final ValueChanged<MemberType>? onChanged; // null이면 누를 수 없음

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final type in MemberType.values)
            GestureDetector(
              onTap: onChanged == null ? null : () => onChanged!(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: type == selected
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  type.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: type == selected
                        ? Colors.white
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 가운데 정렬된 안내 문구가 있는 둥근 입력칸
class _LoginInput extends StatelessWidget {
  const _LoginInput({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      enabled: enabled,
      autocorrect: false,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
