import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/show_message.dart';
import '../../features/auth/auth_provider.dart';
import '../home/home_screen.dart';
import '../map/pickup_map_screen.dart';
import '../mypage/mypage_screen.dart';
import '../sell/sell_screen.dart';

/// 아래 탭 하나의 정보
class _Tab {
  const _Tab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// 아래 탭 4개: 홈 / 지도 / 등록 / 마이페이지. (PRD 3-b, 에코봇은 범위에서 뺌)
/// 탭 화면은 build에서 탭 순서대로 만든다.
class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  /// 홈 탭 위치
  static const int homeTabIndex = 0;

  /// 지도 탭 위치
  static const int mapTabIndex = 1;

  /// 등록 탭 위치
  static const int sellTabIndex = 2;

  /// 마이페이지 탭 위치
  static const int mypageTabIndex = 3;

  /// 기업 회원이 아닐 때 보여 줄 안내
  static const String companyOnlyMessage = '판매 등록은 기업 회원만 할 수 있어요';

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  static const List<_Tab> _tabs = [
    _Tab(label: '홈', icon: Icons.home_outlined, selectedIcon: Icons.home),
    _Tab(label: '지도', icon: Icons.map_outlined, selectedIcon: Icons.map),
    _Tab(
      label: '등록',
      icon: Icons.add_box_outlined,
      selectedIcon: Icons.add_box,
    ),
    _Tab(
      label: '마이페이지',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  /// 지금 고른 탭 (0 홈, 1 지도, 2 등록, 3 마이페이지)
  int _index = 0;

  // ── 버전 숫자: 화면을 "새로 불러오게" 하는 스위치 ──
  // 탭 화면들은 IndexedStack에 계속 살아 있어서 그냥 두면 처음 불러온 데이터가 남는다.
  // 숫자를 1 올리면 그 화면의 key가 바뀌고, Flutter가 화면을 새로 만들면서 서버에서 다시 불러온다.

  /// 판매 등록을 마칠 때마다 1씩 올린다. 키가 바뀌면 홈 화면을 새로 만들어
  /// 목록을 다시 불러온다. (앱 홈 PRD 3-f)
  int _homeVersion = 0;

  /// 마이페이지 탭을 누를 때마다 1씩 올린다. 키가 바뀌면 마이페이지를 새로 만들어
  /// 회원 정보와 주문을 다시 불러온다. (결제한 주문이 바로 보이게)
  int _mypageVersion = 0;

  /// 지도 탭을 누를 때마다 1씩 올린다. 키가 바뀌면 수거 지도를 새로 만들어
  /// 자재를 다시 불러온다. (새로 등록하거나 팔린 자재가 바로 반영되게)
  int _mapVersion = 0;

  void _onTabSelected(int index) {
    if (index == MainTabScreen.sellTabIndex) {
      _openSellScreen();
      return;
    }
    setState(() {
      _index = index;
      if (index == MainTabScreen.mapTabIndex) _mapVersion++;
      if (index == MainTabScreen.mypageTabIndex) _mypageVersion++;
    });
  }

  /// 등록 탭: 기업 회원이면 판매 등록 화면을 위로 열고, 아니면 안내만 한다.
  /// 등록을 마치고(완료 화면에서 홈으로) 돌아오면 홈 탭을 보여 준다. (판매 등록 PRD 3-i)
  Future<void> _openSellScreen() async {
    final isCompany = context.read<AuthProvider>().isCompany;
    if (!isCompany) {
      showMessage(context, MainTabScreen.companyOnlyMessage);
      return;
    }
    // 판매 등록 화면은 등록에 성공하면 true를 돌려준다 (완료 화면으로 바뀔 때)
    final registered = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const SellScreen()));
    if (registered == true && mounted) {
      setState(() {
        _index = MainTabScreen.homeTabIndex;
        _homeVersion++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            // 탭 순서와 같다. 키가 바뀌면 그 화면을 새로 만들어 다시 불러온다.
            HomeScreen(key: ValueKey(_homeVersion)), // 판매 등록 뒤
            PickupMapScreen(key: ValueKey(_mapVersion)), // 지도 탭을 누를 때
            // 등록: 위로 판매 등록 화면을 열므로(_openSellScreen) 이 자리는 비워 둔다.
            const SizedBox.shrink(),
            MypageScreen(key: ValueKey(_mypageVersion)), // 마이페이지 탭을 누를 때
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabSelected,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
