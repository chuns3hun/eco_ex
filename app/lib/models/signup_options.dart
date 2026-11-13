/// 회원가입 선택 목록. (회원가입 PRD 3-b, 3-c)
/// 화면에 보이는 값과 서버에 보내는 값이 같다.
class SignupOptions {
  SignupOptions._();

  /// 관심 지역: 시·도 17개 (individual_member.interest_region)
  static const List<String> regions = [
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

  /// 관심 품목: 판매 등록과 같은 자재 카테고리 5개
  /// (individual_member.interest_category, archive/v1 material.category와 같은 값)
  static const List<String> categories = ['목재', '금속', '가전', '가구', '물류'];

  /// 칩에 보이는 글자: "#목재" (서버에는 "목재"를 보낸다)
  static String categoryChipLabel(String category) => '#$category';

  /// 전시/인테리어 분야: 임시 목록 6개 (company_member.industry)
  /// Figma에 목록이 없어 임시로 정했다. (PRD 3-c)
  static const List<String> industries = [
    '공간 · 인테리어 전시',
    '산업 · 기계 전시',
    'IT · 전자 전시',
    '식품 · 생활 전시',
    '패션 · 뷰티 전시',
    '기타',
  ];
}
