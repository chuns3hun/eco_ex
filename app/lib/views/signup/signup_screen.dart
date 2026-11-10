import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/member_type.dart';
import 'company_signup_form.dart';
import 'individual_signup_form.dart';
import 'signup_complete_screen.dart';
import 'signup_widgets.dart';

/// 회원가입 화면 (1단계: 레이아웃 + 더미 데이터)
/// - 위쪽 탭으로 개인 회원 / 기업 회원 폼을 바꾼다.
/// - 맨 아래 가입 버튼은 화면에 고정되어 있고, 폼만 스크롤된다.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.initialType = MemberType.individual});

  /// 로그인 화면에서 고르고 있던 회원 종류로 시작한다.
  final MemberType initialType;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late MemberType _type = widget.initialType;

  bool get _isCompany => _type == MemberType.company;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        EcoExLogo(),
                        Spacer(),
                        Text(
                          '회원가입',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SignupTypeTabs(
                      selected: _type,
                      onChanged: (type) => setState(() => _type = type),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _isCompany ? '전시의 끝을, 새로운 시작으로' : '다음 전시를 더 가볍게',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isCompany
                          ? '남은 소품과 자재를 등록하고 새로운 가치를 만드세요.'
                          : '가까운 전시장의 소품과 자재를 합리적으로 만나보세요.',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    // 탭이 바뀌면 다른 폼을 보여 준다.
                    _isCompany ? const CompanySignupForm() : const IndividualSignupForm(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  // 1단계: API 없이 가입 완료 화면만 보여 준다. (3단계에서 서버 연결)
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => SignupCompleteScreen(memberType: _type),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_isCompany ? '기업 회원가입' : '회원가입'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 화면 너비를 꽉 채우는 개인 회원 / 기업 회원 탭 (Figma 회원가입 화면 모양)
class _SignupTypeTabs extends StatelessWidget {
  const _SignupTypeTabs({required this.selected, required this.onChanged});

  final MemberType selected;
  final ValueChanged<MemberType> onChanged;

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
        children: [
          for (final type in MemberType.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: type == selected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    type.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: type == selected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
