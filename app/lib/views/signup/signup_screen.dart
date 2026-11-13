import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/member_type.dart';
import '../../models/signup_options.dart';
import '../../models/signup_texts.dart';

/// 회원가입 화면. 로그인 화면의 회원가입 버튼을 누르면 열린다. (회원가입 PRD 4장)
/// Figma: docs/figma/signup_personal.png, signup_company.png
/// 2단계(레이아웃): 탭 전환과 입력 칸 모양까지. 가입 동작은 4단계에서 붙인다.
/// 화면 글자는 SignupTexts, 선택 목록은 SignupOptions에서 꺼내 쓴다.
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
                      label: Text(SignupTexts.typeLabel(type)),
                    ),
                ],
                selected: {_memberType},
                onSelectionChanged: (selected) =>
                    setState(() => _memberType = selected.first),
              ),
              const SizedBox(height: 20),
              Text(
                SignupTexts.headline(_memberType),
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                SignupTexts.description(_memberType),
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
              _InfoBox(theme: theme, text: SignupTexts.infoBox(_memberType)),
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
            child: Text(SignupTexts.submitButton(_memberType)),
          ),
        ),
      ),
    );
  }

  /// 개인회원: 이름, 관심 지역, 관심 품목
  List<Widget> _individualFields(ThemeData theme) => [
    _LabeledField(
      label: SignupTexts.nameLabel,
      child: TextField(
        key: const Key('signup_name'),
        controller: _nameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: SignupTexts.nameHint),
      ),
    ),
    _LabeledField(
      label: SignupTexts.regionLabel,
      child: DropdownButtonFormField<String>(
        key: const Key('signup_region'),
        initialValue: _region,
        isExpanded: true,
        hint: const Text(SignupTexts.regionHint),
        items: [
          for (final region in SignupOptions.regions)
            DropdownMenuItem(value: region, child: Text(region)),
        ],
        onChanged: (value) => setState(() => _region = value),
      ),
    ),
    _LabeledField(
      label: SignupTexts.categoryLabel,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final category in SignupOptions.categories)
            ChoiceChip(
              key: Key('signup_category_$category'),
              label: Text(SignupOptions.categoryChipLabel(category)),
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
      label: SignupTexts.businessNumberLabel,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: const Key('signup_business_number'),
              controller: _businessNumberController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: SignupTexts.businessNumberHint,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('signup_verify'),
            onPressed: _onVerifyPressed,
            child: const Text(SignupTexts.verifyButton),
          ),
        ],
      ),
    ),
    _LabeledField(
      label: SignupTexts.companyNameLabel,
      child: TextField(
        key: const Key('signup_company_name'),
        controller: _companyNameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          hintText: SignupTexts.companyNameHint,
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.managerNameLabel,
      child: TextField(
        key: const Key('signup_manager_name'),
        controller: _managerNameController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          hintText: SignupTexts.managerNameHint,
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.industryLabel,
      child: DropdownButtonFormField<String>(
        key: const Key('signup_industry'),
        initialValue: _industry,
        isExpanded: true,
        hint: const Text(SignupTexts.industryHint),
        items: [
          for (final industry in SignupOptions.industries)
            DropdownMenuItem(value: industry, child: Text(industry)),
        ],
        onChanged: (value) => setState(() => _industry = value),
      ),
    ),
  ];

  /// 두 탭이 같이 쓰는 이메일·비밀번호
  List<Widget> _accountFields() => [
    _LabeledField(
      label: SignupTexts.emailLabel,
      child: TextField(
        key: const Key('signup_email'),
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          hintText: SignupTexts.emailHint(_memberType),
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.passwordLabel,
      child: TextField(
        key: const Key('signup_password'),
        controller: _passwordController,
        obscureText: _passwordHidden,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: SignupTexts.passwordHint,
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
            text: SignupTexts.logoFront,
            children: [
              TextSpan(
                text: SignupTexts.logoBack,
                style: TextStyle(color: primary),
              ),
            ],
          ),
          style: theme.textTheme.titleLarge,
        ),
        const Spacer(),
        Text(
          SignupTexts.headerTitle,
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
