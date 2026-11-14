import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/signup/signup_provider.dart';
import '../../features/signup/signup_service.dart';
import '../../features/signup/signup_validator.dart';
import '../../models/material.dart';
import '../../models/member_type.dart';
import '../../models/signup_options.dart';
import '../../models/signup_texts.dart';
import 'signup_complete_screen.dart';

/// 회원가입 화면. 로그인 화면의 회원가입 버튼을 누르면 열린다. (회원가입 PRD 4장)
/// Figma: docs/figma/signup_personal.png, signup_company.png
/// 화면 글자는 SignupTexts, 선택 목록은 SignupOptions에서 꺼내 쓴다.
/// 상태와 이벤트는 SignupProvider가 갖고, 이 화면은 그리기·입력값 보관·화면 이동만 한다.
class SignupScreen extends StatelessWidget {
  const SignupScreen({
    super.key,
    this.initialMemberType = MemberType.individual,
    this.signupService,
  });

  /// 처음 골라진 탭: 로그인 화면에서 고른 탭 (PRD 10-3)
  final MemberType initialMemberType;

  /// 테스트에서 더미 지연 시간 등을 바꿀 때 넣는다. 앱에서는 비워 둔다.
  final SignupService? signupService;

  @override
  Widget build(BuildContext context) {
    // SignupProvider는 회원가입 화면 안에서만 쓴다
    return ChangeNotifierProvider<SignupProvider>(
      create: (_) => SignupProvider(
        service: signupService,
        initialMemberType: initialMemberType,
      ),
      child: const _SignupView(),
    );
  }
}

class _SignupView extends StatefulWidget {
  const _SignupView();

  @override
  State<_SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<_SignupView> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 20; // 화면 양옆 여백
  static const double _fieldGap = 16; // 칸과 칸 사이
  static const double _labelGap = 6; // 이름표와 칸 사이
  static const double _loadingSize = 22; // 가입 버튼 안 로딩 표시 크기

  /// 탭 순서: 왼쪽 개인회원, 오른쪽 기업회원 (Figma)
  static const List<MemberType> _tabOrder = [
    MemberType.individual,
    MemberType.company,
  ];

  // 입력값은 화면이 보관한다. 이메일·비밀번호는 두 탭이 같이 쓴다 (PRD 10-5, 10-20)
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

  SignupProvider get _provider => context.read<SignupProvider>();

  Future<void> _onSignupPressed() async {
    FocusScope.of(context).unfocus(); // 키보드 내리기
    final request = await _provider.submit(
      SignupForm(
        name: _nameController.text,
        region: _region,
        category: _category,
        businessNumber: _businessNumberController.text,
        companyName: _companyNameController.text,
        managerName: _managerNameController.text,
        industry: _industry,
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
    if (request == null || !mounted) return;

    // 가입 화면을 완료 화면으로 바꿔 치운다 (PRD 3-d)
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SignupCompleteScreen(
          memberType: request.memberType,
          email: request.email,
        ),
      ),
    );
  }

  void _onVerifyPressed() {
    FocusScope.of(context).unfocus();
    _provider.verifyBusinessNumber(_businessNumberController.text);
  }

  /// 칸을 고치면 그 칸의 안내만 지운다 (PRD 10-10)
  void _edited(SignupField field) => _provider.clearError(field);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<SignupProvider>();
    final memberType = provider.memberType;
    final isCompany = memberType == MemberType.company;
    final formError = provider.formError;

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
                selected: {memberType},
                // 로딩 중에는 탭을 바꿀 수 없다
                onSelectionChanged: provider.isLoading
                    ? null
                    : (selected) => provider.selectMemberType(selected.first),
              ),
              const SizedBox(height: 20),
              Text(
                SignupTexts.headline(memberType),
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                SignupTexts.description(memberType),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              ...(isCompany
                  ? _companyFields(theme, provider)
                  : _individualFields(provider)),
              ..._accountFields(provider),
              const SizedBox(height: _fieldGap),
              _InfoBox(theme: theme, text: SignupTexts.infoBox(memberType)),
            ],
          ),
        ),
      ),
      // 가입 버튼은 화면 맨 아래에 고정 (PRD 3-d)
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 서버 연결 실패 등은 가입 버튼 위에 (PRD 3-f)
              if (formError != null) ...[
                Text(
                  formError,
                  key: const Key('signup_form_error'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                key: const Key('signup_submit'),
                // 로딩 중에도 초록을 유지하고, 다시 누르면 무시한다
                onPressed: _onSignupPressed,
                child: provider.isLoading
                    ? SizedBox.square(
                        dimension: _loadingSize,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : Text(SignupTexts.submitButton(memberType)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 개인회원: 이름, 관심 지역, 관심 품목
  List<Widget> _individualFields(SignupProvider provider) => [
    _LabeledField(
      label: SignupTexts.nameLabel,
      child: TextField(
        key: const Key('signup_name'),
        controller: _nameController,
        enabled: !provider.isLoading,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _edited(SignupField.name),
        decoration: InputDecoration(
          hintText: SignupTexts.nameHint,
          errorText: provider.errorOf(SignupField.name),
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.regionLabel,
      child: DropdownButtonFormField<String>(
        key: const Key('signup_region'),
        initialValue: _region,
        isExpanded: true,
        hint: const Text(SignupTexts.regionHint),
        decoration: InputDecoration(
          errorText: provider.errorOf(SignupField.region),
        ),
        items: [
          for (final region in SignupOptions.regions)
            DropdownMenuItem(value: region, child: Text(region)),
        ],
        onChanged: provider.isLoading
            ? null
            : (value) {
                setState(() => _region = value);
                _edited(SignupField.region);
              },
      ),
    ),
    _LabeledField(
      label: SignupTexts.categoryLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in MaterialCategory.all)
                ChoiceChip(
                  key: Key('signup_category_$category'),
                  label: Text(MaterialCategory.chipLabel(category)),
                  selected: _category == category,
                  // 하나만 고른다 (PRD 10-1)
                  onSelected: provider.isLoading
                      ? null
                      : (_) {
                          setState(() => _category = category);
                          _edited(SignupField.category);
                        },
                ),
            ],
          ),
          _FieldMessage(error: provider.errorOf(SignupField.category)),
        ],
      ),
    ),
  ];

  /// 기업회원: 사업자등록번호(+Verify), 상호명, 대표자, 분야
  List<Widget> _companyFields(ThemeData theme, SignupProvider provider) => [
    _LabeledField(
      label: SignupTexts.businessNumberLabel,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: const Key('signup_business_number'),
              controller: _businessNumberController,
              enabled: !provider.isLoading,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _edited(SignupField.businessNumber),
              decoration: InputDecoration(
                hintText: SignupTexts.businessNumberHint,
                errorText: provider.errorOf(SignupField.businessNumber),
                // Verify로 형식이 맞으면 초록 글씨 (PRD 3-c)
                helperText: provider.businessNumberVerified
                    ? SignupTexts.businessNumberValid
                    : null,
                helperStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('signup_verify'),
            onPressed: provider.isLoading ? null : _onVerifyPressed,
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
        enabled: !provider.isLoading,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _edited(SignupField.companyName),
        decoration: InputDecoration(
          hintText: SignupTexts.companyNameHint,
          errorText: provider.errorOf(SignupField.companyName),
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.managerNameLabel,
      child: TextField(
        key: const Key('signup_manager_name'),
        controller: _managerNameController,
        enabled: !provider.isLoading,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _edited(SignupField.managerName),
        decoration: InputDecoration(
          hintText: SignupTexts.managerNameHint,
          errorText: provider.errorOf(SignupField.managerName),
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
        decoration: InputDecoration(
          errorText: provider.errorOf(SignupField.industry),
        ),
        items: [
          for (final industry in SignupOptions.industries)
            DropdownMenuItem(value: industry, child: Text(industry)),
        ],
        onChanged: provider.isLoading
            ? null
            : (value) {
                setState(() => _industry = value);
                _edited(SignupField.industry);
              },
      ),
    ),
  ];

  /// 두 탭이 같이 쓰는 이메일·비밀번호
  List<Widget> _accountFields(SignupProvider provider) => [
    _LabeledField(
      label: SignupTexts.emailLabel,
      child: TextField(
        key: const Key('signup_email'),
        controller: _emailController,
        enabled: !provider.isLoading,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _edited(SignupField.email),
        decoration: InputDecoration(
          hintText: SignupTexts.emailHint(provider.memberType),
          errorText: provider.errorOf(SignupField.email),
        ),
      ),
    ),
    _LabeledField(
      label: SignupTexts.passwordLabel,
      child: TextField(
        key: const Key('signup_password'),
        controller: _passwordController,
        enabled: !provider.isLoading,
        obscureText: _passwordHidden,
        textInputAction: TextInputAction.done,
        onChanged: (_) => _edited(SignupField.password),
        onSubmitted: (_) => _onSignupPressed(),
        decoration: InputDecoration(
          hintText: SignupTexts.passwordHint,
          errorText: provider.errorOf(SignupField.password),
          errorMaxLines: 2,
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
      padding: const EdgeInsets.only(bottom: _SignupViewState._fieldGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: _SignupViewState._labelGap),
          child,
        ],
      ),
    );
  }
}

/// 칩처럼 입력 칸이 아닌 곳 아래에 빨간 안내를 보여 준다
class _FieldMessage extends StatelessWidget {
  const _FieldMessage({required this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    final message = error;
    if (message == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 12),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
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
