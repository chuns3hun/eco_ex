import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import 'signup_widgets.dart';

/// 기업 회원가입 입력 폼 (1단계: 레이아웃 + 더미 데이터)
/// API 필드: business_number, company_name, manager_name, industry(선택), email, password
class CompanySignupForm extends StatefulWidget {
  const CompanySignupForm({super.key});

  @override
  State<CompanySignupForm> createState() => _CompanySignupFormState();
}

class _CompanySignupFormState extends State<CompanySignupForm> {
  // 더미 데이터: 2단계에서 models/로 옮긴다.
  static const _industries = [
    '공간·인테리어 전시', '산업·기계 전시', 'IT·전자 전시',
    '패션·뷰티 전시', '식품·생활 전시', '문화·예술 전시', '기타',
  ];

  String? _industry = '공간·인테리어 전시';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SignupLabel('사업자등록번호'),
        Row(
          children: [
            const Expanded(
              child: SignupTextField(
                hint: '000-00-00000',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () {}, // 3단계: 형식 확인 (국세청 진위 확인은 아직 없음)
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('확인'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SignupLabel('상호명 / 법인명'),
        const SignupTextField(hint: '사업자등록증에 등록된 상호명'),
        const SizedBox(height: 16),
        const SignupLabel('대표자 / 담당자명'),
        const SignupTextField(hint: '담당자 이름을 입력해 주세요'),
        const SizedBox(height: 16),
        const SignupLabel('전시·인테리어 분야', trailing: '선택'),
        SignupDropdown(
          hint: '분야를 선택해 주세요',
          items: _industries,
          value: _industry,
          onChanged: (value) => setState(() => _industry = value),
        ),
        const SizedBox(height: 16),
        const SignupLabel('이메일'),
        const SignupTextField(
          hint: 'business@company.com',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        const SignupLabel('비밀번호'),
        const SignupTextField(hint: '영문, 숫자 포함 8자 이상', isPassword: true),
        const SizedBox(height: 20),
        const SignupInfoBox(
          highlight: true,
          text: '판매자에게 제공되는 EcoEx · Vision AI 등록 지원, D-Day 타임세일, '
              '수거 일정 및 세금계산서 관리',
        ),
      ],
    );
  }
}
