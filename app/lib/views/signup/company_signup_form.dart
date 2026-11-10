import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/signup_options.dart';
import '../../core/validators.dart';
import '../../models/signup_request.dart';
import 'signup_widgets.dart';

/// 기업 회원가입 입력 폼
/// API 필드: business_number, company_name, manager_name, industry(선택), email, password
class CompanySignupForm extends StatefulWidget {
  const CompanySignupForm({super.key, this.enabled = true});

  final bool enabled; // 가입 요청 중에는 입력을 막는다.

  @override
  State<CompanySignupForm> createState() => CompanySignupFormState();
}

/// SignupScreen이 GlobalKey로 buildRequest()를 부를 수 있게 public으로 둔다.
class CompanySignupFormState extends State<CompanySignupForm> {
  final _formKey = GlobalKey<FormState>();
  final _businessNumberController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _managerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _industry; // 선택 안 하면 null

  // "확인" 버튼 결과 (null이면 아직 누르지 않음)
  String? _checkMessage;
  bool _checkOk = false;

  @override
  void dispose() {
    _businessNumberController.dispose();
    _companyNameController.dispose();
    _managerNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// 사업자번호 "확인" 버튼: 형식만 검사한다. (국세청 진위 확인은 아직 없음)
  void _checkBusinessNumber() {
    final digits = Validators.digitsOnly(_businessNumberController.text);
    setState(() {
      if (digits.length == 10) {
        // 하이픈 자동 정리: 1234567890 → 123-45-67890
        _businessNumberController.text = Validators.formatBusinessNumber(digits);
        _checkOk = true;
        _checkMessage = '형식이 올바릅니다. (국세청 진위 확인은 준비 중)';
      } else {
        _checkOk = false;
        _checkMessage = '숫자 10자리로 입력해 주세요.';
      }
    });
  }

  /// 입력값을 검사하고, 통과하면 서버로 보낼 요청을 만든다. 실패하면 null.
  CompanySignupRequest? buildRequest() {
    if (!_formKey.currentState!.validate()) return null;
    return CompanySignupRequest(
      // 서버에는 하이픈 없이 숫자 10자리만 보낸다.
      businessNumber: Validators.digitsOnly(_businessNumberController.text),
      companyName: _companyNameController.text.trim(),
      managerName: _managerNameController.text.trim(),
      industry: _industry,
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
          const SignupLabel('사업자등록번호'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SignupTextField(
                  hint: '000-00-00000',
                  controller: _businessNumberController,
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  validator: Validators.businessNumber,
                  // 번호를 고치면 이전 확인 결과를 지운다.
                  onChanged: (_) {
                    if (_checkMessage != null) setState(() => _checkMessage = null);
                  },
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: widget.enabled ? _checkBusinessNumber : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('확인'),
                ),
              ),
            ],
          ),
          if (_checkMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                _checkMessage!,
                style: TextStyle(
                  fontSize: 12,
                  color: _checkOk ? AppColors.primary : Colors.red.shade400,
                ),
              ),
            ),
          const SizedBox(height: 16),
          const SignupLabel('상호명 / 법인명'),
          SignupTextField(
            hint: '사업자등록증에 등록된 상호명',
            controller: _companyNameController,
            enabled: widget.enabled,
            validator: (v) => Validators.required(v, '상호명을 입력해 주세요.'),
          ),
          const SizedBox(height: 16),
          const SignupLabel('대표자 / 담당자명'),
          SignupTextField(
            hint: '담당자 이름을 입력해 주세요',
            controller: _managerNameController,
            enabled: widget.enabled,
            validator: (v) => Validators.required(v, '담당자 이름을 입력해 주세요.'),
          ),
          const SizedBox(height: 16),
          const SignupLabel('전시·인테리어 분야', trailing: '선택'),
          SignupDropdown(
            hint: '분야를 선택해 주세요',
            items: SignupOptions.industries,
            value: _industry,
            onChanged: (value) => setState(() => _industry = value),
          ),
          const SizedBox(height: 16),
          const SignupLabel('이메일'),
          SignupTextField(
            hint: 'business@company.com',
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
            highlight: true,
            text: '판매자에게 제공되는 EcoEx · Vision AI 등록 지원, D-Day 타임세일, '
                '수거 일정 및 세금계산서 관리',
          ),
        ],
      ),
    );
  }
}
