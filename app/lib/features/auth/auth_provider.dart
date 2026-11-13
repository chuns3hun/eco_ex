import 'package:flutter/foundation.dart';

import '../../core/token_storage.dart';
import '../../models/member_type.dart';

/// 로그인 상태를 앱 전체에 알려 주는 Provider. (PRD 3-d)
/// - 회원 종류(기업/개인), 회원 번호(member_id), 이름
/// - 로그인 정보가 없으면 모두 null (로그인 화면이 생기기 전 포함)
/// - 로그인: 토큰 저장 / 로그아웃: 토큰 삭제 (core/token_storage.dart)
class AuthProvider extends ChangeNotifier {
  AuthProvider({TokenStorage? tokenStorage})
    : _tokenStorage = tokenStorage ?? TokenStorage();

  final TokenStorage _tokenStorage;

  MemberType? _memberType;
  int? _memberId;
  String? _name;

  MemberType? get memberType => _memberType;

  /// 로그인 응답의 member_id. 기업 회원이면 company_id, 개인 회원이면 individual_id다.
  /// (예: 판매 등록 더미 응답의 판매자 번호)
  int? get memberId => _memberId;

  String? get name => _name;

  bool get isLoggedIn => _memberType != null;

  /// 판매 등록은 기업 회원만 할 수 있다. (PRD 3-b)
  bool get isCompany => _memberType == MemberType.company;

  /// 로그인 API가 성공하면 부른다. 토큰을 저장하고 회원 정보를 알린다.
  /// 로그인 화면과 API는 로그인 PRD에서 만든다.
  Future<void> login({
    required String accessToken,
    required String refreshToken,
    required MemberType memberType,
    required int memberId,
    required String name,
  }) async {
    await _tokenStorage.saveTokens(access: accessToken, refresh: refreshToken);
    setMember(memberType: memberType, memberId: memberId, name: name);
  }

  /// 로그아웃: 저장한 토큰을 지우고 회원 정보를 비운다.
  /// 버튼은 마이페이지 담당자가 붙인다. (PRD 9-11)
  Future<void> logout() async {
    await _tokenStorage.deleteTokens();
    _memberType = null;
    _memberId = null;
    _name = null;
    notifyListeners();
  }

  /// 회원 정보만 넣는다. 토큰 없이 화면을 확인할 때(테스트) 쓴다.
  void setMember({
    required MemberType memberType,
    int? memberId,
    required String name,
  }) {
    _memberType = memberType;
    _memberId = memberId;
    _name = name;
    notifyListeners();
  }
}
