import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/home/home_provider.dart';
import '../../features/sell/sell_provider.dart';
import '../../models/member_type.dart';
import '../home/home_screen.dart';
import '../sell/sell_screen.dart';
import '../temp_home_screen.dart';

/// 로그인 후 첫 화면: 아래 탭 5개 (홈·지도·등록·에코봇·마이페이지)
/// - 홈, 마이페이지: 탭을 누르면 화면이 바뀐다
/// - 등록: 기업 회원이면 판매 등록 화면을 연다 (개인 회원은 안내만)
/// - 지도, 에코봇: 아직 화면이 없어 "준비 중" 안내
class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  static const _home = 0;
  static const _map = 1;
  static const _sell = 2;
  static const _ecobot = 3;
  static const _myPage = 4;

  int _selected = _home; // 지금 보이는 탭 (홈 또는 마이페이지)

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _onTap(int index) {
    switch (index) {
      case _home:
      case _myPage:
        setState(() => _selected = index);
      case _map:
        _showMessage('지도는 준비 중이에요.');
      case _ecobot:
        _showMessage('에코봇은 준비 중이에요.');
      case _sell:
        _openSell();
    }
  }

  /// 판매는 기업 회원만 할 수 있다. (임시 홈에 있던 "판매 등록" 버튼을 옮겨 왔다)
  void _openSell() {
    final member = context.read<AuthProvider>().currentMember;
    if (member?.memberType != MemberType.company) {
      _showMessage('판매 등록은 기업 회원만 할 수 있어요.');
      return;
    }
    // 판매 등록 화면마다 새 SellProvider를 붙인다. (화면을 나가면 상태도 사라짐)
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => SellProvider(),
          child: const SellScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack: 탭을 바꿔도 각 화면의 상태(스크롤 위치 등)를 그대로 둔다.
      body: IndexedStack(
        index: _selected == _myPage ? 1 : 0,
        children: [
          // 홈은 처음 만들어질 때 자재 목록을 한 번 불러온다.
          ChangeNotifierProvider(
            create: (_) => HomeProvider()..load(),
            child: const HomeScreen(),
          ),
          const TempHomeScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selected,
        onTap: _onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: '홈'),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: '지도'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: '등록',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy_outlined),
            label: '에코봇',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: '마이페이지',
          ),
        ],
      ),
    );
  }
}
