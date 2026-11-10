import 'package:flutter/material.dart';

import '../../core/signup_options.dart';
import '../../core/validators.dart';
import '../../models/material_category.dart';
import '../../models/signup_request.dart';
import 'signup_widgets.dart';

/// 개인 회원가입 입력 폼
/// API 필드: name, interest_region(선택), interest_category(선택), email, password
class IndividualSignupForm extends StatefulWidget {
  const IndividualSignupForm({super.key, this.enabled = true});

  final bool enabled; // 가입 요청 중에는 입력을 막는다.

  @override
  State<IndividualSignupForm> createState() => IndividualSignupFormState();
}

/// SignupScreen이 GlobalKey로 buildRequest()를 부를 수 있게 public으로 둔다.
class IndividualSignupFormState extends State<IndividualSignupForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _region; // 선택 안 하면 null
  MaterialCategory? _category; // 하나만, 선택 안 하면 null

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectCategory(MaterialCategory category) {
    setState(() {
      // 이미 선택된 칩을 다시 누르면 해제, 다른 칩을 누르면 그 칩으로 바뀐다.
      _category = _category == category ? null : category;
    });
  }

  /// 입력값을 검사하고, 통과하면 서버로 보낼 요청을 만든다. 실패하면 null.
  IndividualSignupRequest? buildRequest() {
    if (!_formKey.currentState!.validate()) return null;
    return IndividualSignupRequest(
      name: _nameController.text.trim(),
      interestRegion: _region,
      interestCategory: _category,
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SignupLabel('이름'),
          SignupTextField(
            hint: '이름을 입력해 주세요',
            controller: _nameController,
            enabled: widget.enabled,
            validator: (v) => Validators.required(v, '이름을 입력해 주세요.'),
          ),
          const SizedBox(height: 16),
          const SignupLabel('관심 지역', trailing: '선택'),
          SignupDropdown(
            hint: '관심 지역을 선택해 주세요',
            items: SignupOptions.regions,
            value: _region,
            onChanged: (value) => setState(() => _region = value),
          ),
          const SizedBox(height: 16),
          const SignupLabel('관심 품목', trailing: '하나만 선택'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in MaterialCategory.values)
                CategoryChip(
                  label: category.label,
                  selected: _category == category,
                  onTap: () => _selectCategory(category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const SignupLabel('이메일'),
          SignupTextField(
            hint: 'example@email.com',
            controller: _emailController,
            enabled: widget.enabled,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
          ),
          const SizedBox(height: 16),
          const SignupLabel('비밀번호'),
          SignupTextField(
            hint: '영문, 숫자 포함 8자 이상',
            controller: _passwordController,
            enabled: widget.enabled,
            isPassword: true,
            validator: Validators.password,
          ),
          const SizedBox(height: 20),
          const SignupInfoBox(
            text: '나에게 맞는 재사용 거래 - 관심 품목 추천, 지역별 알림, 안전한 현장 수거',
          ),
        ],
      ),
    );
  }
}
