import 'package:flutter/foundation.dart';

import '../../models/member_type.dart';

/// 로그인 상태를 앱 전체에 알려 주는 Provider. (PRD 3-d)
/// - 회원 종류(기업/개인), 이름
/// - 로그인 정보가 없으면 둘 다 null (로그인 화면이 생기기 전 포함)
/// 토큰 저장·삭제(로그인/로그아웃)는 5단계에서 core/token_storage.dart로 붙인다.
class AuthProvider extends ChangeNotifier {
  MemberType? _memberType;
  String? _name;

  MemberType? get memberType => _memberType;
  String? get name => _name;

  bool get isLoggedIn => _memberType != null;

  /// 판매 등록은 기업 회원만 할 수 있다. (PRD 3-b)
  bool get isCompany => _memberType == MemberType.company;

  /// 로그인한 회원 정보를 넣는다. 로그인 기능이 생기기 전에는 테스트에서 쓴다.
  void setMember({required MemberType memberType, required String name}) {
    _memberType = memberType;
    _name = name;
    notifyListeners();
  }
}
