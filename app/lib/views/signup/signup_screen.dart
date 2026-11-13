import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/member_type.dart';

/// 회원가입 화면. 로그인 화면의 회원가입 버튼을 누르면 열린다. (회원가입 PRD 4장)
/// Figma: docs/figma/signup_personal.png, signup_company.png
/// 2단계(레이아웃): 탭 전환과 입력 칸 모양까지. 가입 동작은 4단계에서 붙인다.
/// 화면 글자와 선택 목록은 3단계에서 signup_texts, signup_options로 옮긴다.
class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.initialMemberType = MemberType.individual,
  });

  /// 처음 골라진 탭: 로그인 화면에서 고른 탭 (PRD 10-3)
  final MemberType initialMemberType;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 20; // 화면 양옆 여백
  static const double _fieldGap = 16; // 칸과 칸 사이
  static const double _labelGap = 6; // 이름표와 칸 사이

  /// 탭 순서: 왼쪽 개인회원, 오른쪽 기업회원 (Figma)
  static const List<MemberType> _tabOrder = [
    MemberType.individual,
    MemberType.company,
  ];

  // 선택 목록 (3단계에서 signup_options로 옮긴다)
  static const List<String> _regions = [
    '서울특별시',
    '부산광역시',
    '대구광역시',
    '인천광역시',
    '광주광역시',
    '대전광역시',
    '울산광역시',
    '세종특별자치시',
    '경기도',
    '강원특별자치도',
    '충청북도',
    '충청남도',
    '전북특별자치도',
    '전라남도',
    '경상북도',
    '경상남도',
    '제주특별자치도',
  ];
  static const List<String> _categories = ['목재', '금속', '가전', '가구', '물류'];
  static const List<String> _industries = [
    '공간 · 인테리어 전시',
    '산업 · 기계 전시',
    'IT · 전자 전시',
    '식품 · 생활 전시',
    '패션 · 뷰티 전시',
    '기타',
  ];

  late MemberType _memberType = widget.initialMemberType;

  // 두 탭이 같이 쓰는 칸 (PRD 10-5)
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _passwordHidden = true;

  // 개인회원 칸
  final _nameController = TextEditingController();
  String? _region;
  String? _category;

  // 기업회원 칸
  final _businessNumberController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _managerNameController = TextEditingController();
  String? _industry;

  bool get _isCompany => _memberType == MemberType.company;

  @override
  void dispose() {
    for (final c in [
      _emailController,
      _passwordController,
      _nameController,
      _businessNumberController,
      _companyNameController,
      _managerNameController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSignupPressed() {
    // 4단계: SignupProvider로 칸 검사·가입
  }

  void _onVerifyPressed() {
    // 4단계: 사업자등록번호 형식 확인
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            _sidePadding,
            12,
            _sidePadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(theme: theme),
              const SizedBox(height: 16),
              SegmentedButton<MemberType>(
                showSelectedIcon: false,
                segments: [
                  for (final type in _tabOrder)
                    ButtonSegment(
                      value: type,
                      label: Text(type.label.replaceAll(' ', '')),
                    ),
                ],
                selected: {_memberType},
                onSelectionChanged: (selected) =>
                    setState(() => _memberType = selected.first),
              ),
              const SizedBox(height: 20),
              Text(
                _isCompany ? '전시의 끝을, 새로운 시작으로' : '다음 전시를 더 가볍게',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                _isCompany
                    ? '남은 소품과 자재를 판매하고 새로운 가치를 만드세요.'
                    : '가까운 전시장 소품과 자재를 합리적으로 만나보세요.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              ...(_isCompany
                  ? _companyFields(theme)
                  : _individualFields(theme)),
              ..._accountFields(),
              const SizedBox(height: _fieldGap),
              _InfoBox(
                theme: theme,
                text: _isCompany
                    ? '판매자에게 제공되는 EcoEx · Vision AI 등록 지원, D-Day 타임세일, 수거 일정 및 세금계산서 관리'
                    : '나에게 맞는 재사용 거래 - 관심 품목 추천, 지역별 탐색, 안전한 현장 수거',
              ),
            ],
          ),
        ),
      ),
      // 가입 버튼은 화면 맨 아래에 고정 (PRD 3-d)
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, 12),
          child: FilledButton(
            key: const Key('signup_submit'),
            onPressed: _onSignupPressed,
            child: Text(_isCompany ? '기업 회원가입' : '회원가입'),
          ),
        ),
      ),
    );
  }

  /// 개인회원: 이름, 관심 지역, 관심 품목
  List<Widget> _individualFields(ThemeData theme) => [
    _LabeledField(
      label: '이름',
      child: TextField(
        key: const Key('signup_name'),
        controller: _nameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: '이름을 입력해 주세요'),
      ),
    ),
    _LabeledField(
      label: '관심 지역',
      child: DropdownButtonFormField<String>(
        key: const Key('signup_region'),
        initialValue: _region,
        isExpanded: true,
        hint: const Text('시·도를 선택해 주세요'),
        items: [
          for (final region in _regions)
            DropdownMenuItem(value: region, child: Text(region)),
        ],
        onChanged: (value) => setState(() => _region = value),
      ),
    ),
    _LabeledField(
      label: '관심 품목',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final category in _categories)
            ChoiceChip(
              key: Key('signup_category_$category'),
              label: Text('#$category'),
              selected: _category == category,
              // 하나만 고른다 (PRD 10-1)
              onSelected: (_) => setState(() => _category = category),
            ),
        ],
      ),
    ),
  ];

  /// 기업회원: 사업자등록번호(+Verify), 상호명, 대표자, 분야
  List<Widget> _companyFields(ThemeData theme) => [
    _LabeledField(
      label: '사업자등록번호',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: const Key('signup_business_number'),
              controller: _businessNumberController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: '000-00-00000'),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('signup_verify'),
            onPressed: _onVerifyPressed,
            child: const Text('Verify'),
          ),
        ],
      ),
    ),
    _LabeledField(
      label: '상호명 / 법인명',
      child: TextField(
        key: const Key('signup_company_name'),
        controller: _companyNameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: '사업자등록증에 등록된 상호명'),
      ),
    ),
    _LabeledField(
      label: '대표자 / 담당자명',
      child: TextField(
        key: const Key('signup_manager_name'),
        controller: _managerNameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: '담당자 이름을 입력해 주세요'),
      ),
    ),
    _LabeledField(
      label: '전시/인테리어 분야',
      child: DropdownButtonFormField<String>(
        key: const Key('signup_industry'),
        initialValue: _industry,
        isExpanded: true,
        hint: const Text('분야를 선택해 주세요'),
        items: [
          for (final industry in _industries)
            DropdownMenuItem(value: industry, child: Text(industry)),
        ],
        onChanged: (value) => setState(() => _industry = value),
      ),
    ),
  ];

  /// 두 탭이 같이 쓰는 이메일·비밀번호
  List<Widget> _accountFields() => [
    _LabeledField(
      label: '이메일',
      child: TextField(
        key: const Key('signup_email'),
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          hintText: _isCompany ? 'business@company.com' : 'example@email.com',
        ),
      ),
    ),
    _LabeledField(
      label: '비밀번호',
      child: TextField(
        key: const Key('signup_password'),
        controller: _passwordController,
        obscureText: _passwordHidden,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: '영문, 숫자 포함 8자 이상',
          // 눈 아이콘: 비밀번호 보기/가리기 (Figma)
          suffixIcon: IconButton(
            key: const Key('signup_password_toggle'),
            icon: Icon(
              _passwordHidden ? Icons.visibility_off : Icons.visibility,
            ),
            onPressed: () => setState(() => _passwordHidden = !_passwordHidden),
          ),
        ),
      ),
    ),
  ];
}

/// 머리줄: 왼쪽 로고 "EcoEx"("Ex"만 초록), 오른쪽 작은 "회원가입"
class _Header extends StatelessWidget {
  const _Header({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    return Row(
      children: [
        Icon(Icons.recycling, color: primary),
        const SizedBox(width: 6),
        Text.rich(
          TextSpan(
            text: 'Eco',
            children: [
              TextSpan(
                text: 'Ex',
                style: TextStyle(color: primary),
              ),
            ],
          ),
          style: theme.textTheme.titleLarge,
        ),
        const Spacer(),
        Text(
          '회원가입',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 위에 굵은 이름표, 아래에 입력 칸
class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: _SignupScreenState._fieldGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: _SignupScreenState._labelGap),
          child,
        ],
      ),
    );
  }
}

/// 옅은 초록 테두리 안내 상자 (나뭇잎 아이콘 + 한 줄 설명)
class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.theme, required this.text});

  final ThemeData theme;
  final String text;

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.eco_outlined, color: primary, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}
