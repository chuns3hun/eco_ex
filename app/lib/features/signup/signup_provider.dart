import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/member_type.dart';
import '../../models/signup_request.dart';
import '../../models/signup_texts.dart';
import 'signup_service.dart';
import 'signup_validator.dart';

/// 회원가입 화면에서 입력한 값 (화면이 컨트롤러에서 모아 넘긴다)
class SignupForm {
  const SignupForm({
    this.name = '',
    this.region,
    this.category,
    this.businessNumber = '',
    this.companyName = '',
    this.managerName = '',
    this.industry,
    this.email = '',
    this.password = '',
  });

  // 개인
  final String name;
  final String? region;
  final String? category;

  // 기업
  final String businessNumber;
  final String companyName;
  final String managerName;
  final String? industry;

  // 공통
  final String email;
  final String password;
}

/// 회원가입 화면의 상태와 이벤트. (회원가입 PRD 3장, 10-20)
/// - 상태: 고른 탭, 로딩 중, 칸별 오류, 가입 버튼 위 오류, Verify 결과
/// - 이벤트: 탭 바꾸기, 칸 고침, Verify, 가입
/// 화면 이동은 하지 않고 결과만 돌려준다. 이동은 SignupScreen이 한다.
class SignupProvider extends ChangeNotifier {
  SignupProvider({
    SignupService? service,
    MemberType initialMemberType = MemberType.individual,
  }) : _service = service ?? SignupService(),
       _memberType = initialMemberType;

  final SignupService _service;

  MemberType _memberType;
  MemberType get memberType => _memberType;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// 칸 아래에 보여 줄 오류 안내
  final Map<SignupField, String> _errors = {};
  String? errorOf(SignupField field) => _errors[field];
  bool get hasErrors => _errors.isNotEmpty;

  /// 가입 버튼 위에 보여 줄 오류 (서버 연결 실패 등)
  String? _formError;
  String? get formError => _formError;

  /// Verify를 눌러 형식이 맞았는지 (맞으면 칸 아래 초록 "올바른 형식입니다")
  bool _businessNumberVerified = false;
  bool get businessNumberVerified => _businessNumberVerified;

  /// 탭 바꾸기: 보이던 안내를 모두 지운다. 로딩 중에는 바꾸지 않는다. (PRD 3-a)
  void selectMemberType(MemberType type) {
    if (_isLoading || type == _memberType) return;
    _memberType = type;
    _clearAll();
    notifyListeners();
  }

  /// 칸을 고치면 그 칸의 안내만 지운다. (PRD 10-10)
  void clearError(SignupField field) {
    final hadVerify =
        field == SignupField.businessNumber && _businessNumberVerified;
    if (_errors.remove(field) == null && !hadVerify) return;
    if (field == SignupField.businessNumber) _businessNumberVerified = false;
    notifyListeners();
  }

  /// Verify: 사업자등록번호 형식(숫자 10자리)만 확인한다. (PRD 3-c)
  void verifyBusinessNumber(String value) {
    final error = SignupValidator.businessNumber(value);
    if (error == null) {
      _errors.remove(SignupField.businessNumber);
      _businessNumberVerified = true;
    } else {
      _errors[SignupField.businessNumber] = error;
      _businessNumberVerified = false;
    }
    notifyListeners();
  }

  /// 가입. 성공하면 보낸 요청을 돌려주고(완료 화면에 회원 종류·이메일을 넘김), 실패하면 null.
  /// 로딩 중에 다시 부르면 무시하고 null. (두 번 요청 방지)
  Future<SignupRequest?> submit(SignupForm form) async {
    if (_isLoading) return null;

    _clearAll();
    _errors.addAll(_validate(form));
    if (_errors.isNotEmpty) {
      notifyListeners();
      return null; // 틀린 칸이 있으면 서버에 요청하지 않는다
    }

    final request = _buildRequest(form);
    _isLoading = true;
    notifyListeners();
    try {
      await _service.signup(request);
      return request;
    } on ApiException catch (e) {
      _showServerError(e);
      return null;
    } catch (_) {
      _formError = SignupTexts.unknownError;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _clearAll() {
    _errors.clear();
    _formError = null;
    _businessNumberVerified = false;
  }

  /// 모든 칸을 한꺼번에 검사한다. (PRD 3-f, 10-10)
  Map<SignupField, String> _validate(SignupForm form) {
    final checks = <SignupField, String?>{
      if (_memberType == MemberType.individual) ...{
        SignupField.name: SignupValidator.requiredText(
          form.name,
          SignupTexts.nameRequired,
        ),
        SignupField.region: SignupValidator.requiredChoice(
          form.region,
          SignupTexts.regionRequired,
        ),
        SignupField.category: SignupValidator.requiredChoice(
          form.category,
          SignupTexts.categoryRequired,
        ),
      } else ...{
        SignupField.businessNumber: SignupValidator.businessNumber(
          form.businessNumber,
        ),
        SignupField.companyName: SignupValidator.requiredText(
          form.companyName,
          SignupTexts.companyNameRequired,
        ),
        SignupField.managerName: SignupValidator.requiredText(
          form.managerName,
          SignupTexts.managerNameRequired,
        ),
        SignupField.industry: SignupValidator.requiredChoice(
          form.industry,
          SignupTexts.industryRequired,
        ),
      },
      SignupField.email: SignupValidator.email(form.email),
      SignupField.password: SignupValidator.password(form.password),
    };
    return {
      for (final entry in checks.entries)
        if (entry.value != null) entry.key: entry.value!,
    };
  }

  /// 검사를 통과한 값으로 요청을 만든다. 글자 칸은 앞뒤 공백을 지운다(비밀번호 제외).
  SignupRequest _buildRequest(SignupForm form) => switch (_memberType) {
    MemberType.individual => IndividualSignupRequest(
      name: form.name.trim(),
      interestRegion: form.region!,
      interestCategory: form.category!,
      email: form.email.trim(),
      password: form.password,
    ),
    MemberType.company => CompanySignupRequest(
      companyName: form.companyName.trim(),
      businessNumber: SignupValidator.normalizeBusinessNumber(
        form.businessNumber,
      ),
      managerName: form.managerName.trim(),
      industry: form.industry!,
      email: form.email.trim(),
      password: form.password,
    ),
  };

  /// 서버 오류를 보여 준다. (PRD 5장, 10-16)
  /// - 400 칸별 오류: 그 칸 아래. "이미 존재"면 "이미 가입된 …"으로 바꾼다.
  /// - 그 밖: 가입 버튼 위
  void _showServerError(ApiException e) {
    var shown = false;
    for (final entry in e.fieldErrors.entries) {
      final field = SignupField.fromServer(entry.key);
      if (field == null || entry.value.isEmpty) continue;
      final message = entry.value.first;
      final duplicated = message.contains('이미 존재');
      _errors[field] = switch (field) {
        SignupField.email when duplicated => SignupTexts.emailDuplicated,
        SignupField.businessNumber when duplicated =>
          SignupTexts.businessNumberDuplicated,
        _ => message,
      };
      shown = true;
    }
    if (!shown) _formError = e.message;
  }
}
