/// 자재 카테고리. 서버(material.category)에는 한글 이름 그대로 저장된다.
/// 회원가입의 관심 품목과 자재 등록·조회에서 같이 쓴다.
enum MaterialCategory {
  wood('목재'),
  metal('금속'),
  appliance('가전'),
  furniture('가구'),
  logistics('물류');

  const MaterialCategory(this.label);

  /// 화면에 보이는 이름이자 서버로 보내는 값
  final String label;

  static MaterialCategory? fromLabel(String? value) {
    for (final category in values) {
      if (category.label == value) return category;
    }
    return null;
  }
}
