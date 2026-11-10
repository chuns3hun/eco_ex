import 'package:flutter/material.dart';

import 'signup_widgets.dart';

/// 개인 회원가입 입력 폼 (1단계: 레이아웃 + 더미 데이터)
/// API 필드: name, interest_region(선택), interest_category(선택), email, password
class IndividualSignupForm extends StatefulWidget {
  const IndividualSignupForm({super.key});

  @override
  State<IndividualSignupForm> createState() => _IndividualSignupFormState();
}

class _IndividualSignupFormState extends State<IndividualSignupForm> {
  // 더미 데이터: 2단계에서 models/로 옮긴다.
  static const _regions = [
    '서울특별시', '부산광역시', '대구광역시', '인천광역시', '광주광역시',
    '대전광역시', '울산광역시', '세종특별자치시', '경기도', '강원특별자치도',
    '충청북도', '충청남도', '전북특별자치도', '전라남도', '경상북도',
    '경상남도', '제주특별자치도',
  ];
  static const _categories = ['목재', '금속', '가전', '가구', '물류'];

  String? _region = '경기도';
  String? _category = '가구'; // 관심 품목은 하나만 (선택 안 하면 null)

  void _selectCategory(String category) {
    setState(() {
      // 이미 선택된 칩을 다시 누르면 해제, 다른 칩을 누르면 그 칩으로 바뀐다.
      _category = _category == category ? null : category;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SignupLabel('이름'),
        const SignupTextField(hint: '이름을 입력해 주세요'),
        const SizedBox(height: 16),
        const SignupLabel('관심 지역'),
        SignupDropdown(
          hint: '관심 지역을 선택해 주세요',
          items: _regions,
          value: _region,
          onChanged: (value) => setState(() => _region = value),
        ),
        const SizedBox(height: 16),
        const SignupLabel('관심 품목', trailing: '하나만 선택'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in _categories)
              CategoryChip(
                label: category,
                selected: _category == category,
                onTap: () => _selectCategory(category),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const SignupLabel('이메일'),
        const SignupTextField(
          hint: 'example@email.com',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        const SignupLabel('비밀번호'),
        const SignupTextField(hint: '영문, 숫자 포함 8자 이상', isPassword: true),
        const SizedBox(height: 20),
        const SignupInfoBox(
          text: '나에게 맞는 재사용 거래 - 관심 품목 추천, 지역별 알림, 안전한 현장 수거',
        ),
      ],
    );
  }
}
