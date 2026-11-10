import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../features/auth/auth_provider.dart';
import '../../models/member_type.dart';
import '../../models/signup_request.dart';
import 'company_signup_form.dart';
import 'individual_signup_form.dart';
import 'signup_complete_screen.dart';
import 'signup_widgets.dart';

/// 회원가입 화면
/// - 위쪽 탭으로 개인 회원 / 기업 회원 폼을 바꾼다.
/// - 맨 아래 가입 버튼은 화면에 고정되어 있고, 폼만 스크롤된다.
/// - 가입 버튼 → 폼 검사 → AuthProvider.signup → 성공하면 가입 완료 화면, 실패하면 SnackBar
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.initialType = MemberType.individual});

  /// 로그인 화면에서 고르고 있던 회원 종류로 시작한다.
  final MemberType initialType;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late MemberType _type = widget.initialType;

  // 폼 안의 buildRequest()를 부르기 위한 열쇠
  final _individualFormKey = GlobalKey<IndividualSignupFormState>();
  final _companyFormKey = GlobalKey<CompanySignupFormState>();

  bool get _isCompany => _type == MemberType.company;

  /// 아래 고정 "회원가입" 버튼을 가리지 않게, 버튼 위에 떠 있는(floating) 안내를 보여 준다.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        ),
      );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus(); // 키보드 내리기

    // 1) 입력값 검사. 문제가 있으면 칸 아래에 빨간 글씨가 나오고 null이 돌아온다.
    final SignupRequest? request = _isCompany
        ? _companyFormKey.currentState?.buildRequest()
        : _individualFormKey.currentState?.buildRequest();
    if (request == null) {
      _showMessage('입력한 내용을 확인해 주세요.');
      return;
    }

    // 2) 서버에 가입 요청
    final auth = context.read<AuthProvider>();
    final success = await auth.signup(request);
    if (!mounted) return;

    // 3) 결과에 따라 이동 또는 메시지
    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SignupCompleteScreen(
            memberType: request.memberType,
            email: request.email,
          ),
        ),
      );
    } else {
      _showMessage(auth.errorMessage ?? '회원가입에 실패했습니다.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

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
                      onChanged: isLoading
                          ? null
                          : (type) => setState(() => _type = type),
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
                    _isCompany
                        ? CompanySignupForm(key: _companyFormKey, enabled: !isLoading)
                        : IndividualSignupForm(
                            key: _individualFormKey,
                            enabled: !isLoading,
                          ),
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
                  // 요청 중에는 버튼을 막아 두 번 가입되지 않게 한다.
                  onPressed: isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
                    disabledForegroundColor: Colors.white,
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isCompany ? '기업 회원가입' : '회원가입'),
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
        children: [
          for (final type in MemberType.values)
            Expanded(
              child: GestureDetector(
                onTap: onChanged == null ? null : () => onChanged!(type),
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
