import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

/// 로그인 화면 (1단계: 레이아웃 + 더미 데이터)
/// - 개인 회원 / 기업 회원 토글로 입력칸 안내 문구가 바뀐다.
/// - 버튼 동작과 서버 연결은 3단계에서 붙인다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 더미 데이터: 2단계에서 models/member_type.dart로 옮긴다.
  static const _tabLabels = ['개인 회원', '기업 회원'];
  int _selectedTab = 0; // 0: 개인 회원, 1: 기업 회원

  @override
  Widget build(BuildContext context) {
    final label = _tabLabels[_selectedTab];

    return Scaffold(
      // SafeArea: 상태바·하단 내비게이션 바(시스템 영역)를 피한다.
      // minimum: 시스템 영역이 0으로 잡히는 기기에서도 아래에 최소 16 여백을 둔다.
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        // 키보드가 올라와도 화면이 넘치지 않게 스크롤을 넣고,
        // 내용이 짧을 때는 회원가입 버튼이 맨 아래에 붙게 한다.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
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
                          labels: _tabLabels,
                          selectedIndex: _selectedTab,
                          onChanged: (index) =>
                              setState(() => _selectedTab = index),
                        ),
                      ),
                      const SizedBox(height: 64),
                      _LoginInput(
                        key: ValueKey('email_$_selectedTab'),
                        hint: '$label 이메일',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      _LoginInput(
                        key: ValueKey('password_$_selectedTab'),
                        hint: '$label 비밀번호',
                        obscureText: true,
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: SizedBox(
                          width: 150,
                          height: 48,
                          child: FilledButton(
                            onPressed: () {}, // 3단계에서 로그인 연결
                            style: _buttonStyle,
                            child: const Text('로그인'),
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 40),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: () {}, // 회원가입 화면은 다음 작업
                          style: _buttonStyle,
                          child: const Text('회원가입'),
                        ),
                      ),
                      const SizedBox(height: 40), // Figma처럼 버튼 아래 여백
                    ],
                  ),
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
  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

/// 개인 회원 / 기업 회원 선택 토글 (Figma의 알약 모양 버튼)
class _MemberTypeToggle extends StatelessWidget {
  const _MemberTypeToggle({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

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
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: i == selectedIndex
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: i == selectedIndex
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
    super.key,
    required this.hint,
    this.keyboardType,
    this.obscureText = false,
  });

  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return TextField(
      keyboardType: keyboardType,
      obscureText: obscureText,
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
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
