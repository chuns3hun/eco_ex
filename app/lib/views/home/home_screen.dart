import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import 'home_widgets.dart';

/// 앱 홈 (자재 목록) 화면 (1단계: 레이아웃 + 더미 데이터)
/// - 위: 검색창 (검색 화면은 다음 작업이라 누르면 "준비 중" 안내)
/// - 전시 자재(정가)·전시장 소품(타임세일) 구역: 카드 2개 너비로 보이고 옆으로 밀어서 본다
/// - 아래: 자재 카테고리 아이콘 줄
/// Figma에 있지만 데이터가 없는 장소 선택·알림·전시 배너·검수 배너는 넣지 않았다.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // ── 더미 데이터 (2단계에서 서버 모델 MaterialItem으로 바꾼다) ──
  // 실제 DB처럼 등급은 null("등급 분석 전")인 것이 많고,
  // 타임세일은 남은 시간 24시간 미만("05:12:40", "00:45:12")과 24시간 이상("D-20")이 섞여 있다.
  static const _fixedItems = [
    HomeCardData(
      name: '알루미늄 트러스 300각',
      categoryLabel: '금속',
      spec: '12개 · 84.5kg · 등급 분석 전',
      price: '726,000원',
      strikePrice: '980,000원',
      isTimesale: false,
    ),
    HomeCardData(
      name: '원목 합판',
      categoryLabel: '목재',
      spec: '20개 · 150kg · B급',
      price: '120,000원',
      strikePrice: '300,000원',
      isTimesale: false,
    ),
    HomeCardData(
      name: '플라스틱 팔레트',
      categoryLabel: '물류',
      spec: '30개 · 300kg · 등급 분석 전',
      price: '45,000원', // 원가가 없으면 취소선 가격도 없다
      isTimesale: false,
    ),
  ];

  static const _timesaleItems = [
    HomeCardData(
      name: '화이트 라운지 체어 4개',
      categoryLabel: '가구',
      spec: '4개 · 12kg · 등급 분석 전',
      price: '120,000원',
      strikePrice: '160,000원', // 원가가 없으면 시작가를 취소선으로
      isTimesale: true,
      remainingText: '05:12:40', // 24시간 미만
    ),
    HomeCardData(
      name: '테스트 원목 의자',
      categoryLabel: '가구',
      spec: '1개 · 5kg · 등급 분석 전',
      price: '150,000원', // 아직 시작가 그대로라 취소선 없음
      isTimesale: true,
      remainingText: 'D-20', // 24시간 이상
    ),
    HomeCardData(
      name: 'LED 스포트라이트',
      categoryLabel: '가전',
      spec: '12개 · 6kg · A급',
      price: '85,000원',
      strikePrice: '180,000원',
      isTimesale: true,
      remainingText: '00:45:12', // 24시간 미만
    ),
  ];

  void _showPreparing(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryLight,
      body: SafeArea(
        bottom: false, // 아래는 탭 바가 있으므로 위쪽만 피한다
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: HomeSearchBox(
                onTap: () => _showPreparing(context, '검색 화면은 준비 중이에요.'),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HomeSectionHeader(title: '전시 자재', subtitle: '고정가 자재'),
                    const HomeCardRow(items: _fixedItems),
                    const HomeSectionHeader(
                      title: '전시장 소품',
                      subtitle: 'D-Day 타임세일',
                    ),
                    const HomeCardRow(items: _timesaleItems),
                    HomeSectionHeader(
                      title: '자재 카테고리',
                      subtitle: '전체보기',
                      onSubtitleTap: () =>
                          _showPreparing(context, '검색 화면은 준비 중이에요.'),
                    ),
                    HomeCategoryShortcuts(
                      onTap: (_) => _showPreparing(context, '검색 화면은 준비 중이에요.'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
