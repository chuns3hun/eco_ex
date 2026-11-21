import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_provider.dart';
import '../common/coming_soon_view.dart';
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
    required this.screen,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
}

/// 아래 탭 5개: 홈 / 지도 / 등록 / 에코봇 / 마이페이지. (PRD 3-b)
/// 팀원이 화면을 만들면 [_tabs]에서 해당 탭의 screen만 바꿔 끼운다.
class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  /// 홈 탭 위치
  static const int homeTabIndex = 0;

  /// 지도 탭 위치
  static const int mapTabIndex = 1;

  /// 등록 탭 위치
  static const int sellTabIndex = 2;

  /// 마이페이지 탭 위치
  static const int mypageTabIndex = 4;

  /// 기업 회원이 아닐 때 보여 줄 안내
  static const String companyOnlyMessage = '판매 등록은 기업 회원만 할 수 있어요';

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  static const List<_Tab> _tabs = [
    // 홈: 판매 등록 뒤 새로 불러오도록 build에서 키를 붙여 만든다. (_homeVersion)
    _Tab(
      label: '홈',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      screen: SizedBox.shrink(),
    ),
    // 지도: 탭을 누를 때마다 새로 불러오도록 build에서 키를 붙여 만든다. (_mapVersion)
    _Tab(
      label: '지도',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
      screen: SizedBox.shrink(),
    ),
    // 등록: 탭 화면을 바꾸지 않고 위로 판매 등록 화면을 연다. (_openSellScreen)
    // 이 탭은 아래 화면 자리를 쓰지 않으므로 빈 위젯을 둔다.
    _Tab(
      label: '등록',
      icon: Icons.add_box_outlined,
      selectedIcon: Icons.add_box,
      screen: SizedBox.shrink(),
    ),
    _Tab(
      label: '에코봇',
      icon: Icons.smart_toy_outlined,
      selectedIcon: Icons.smart_toy,
      screen: ComingSoonView(title: '에코봇'),
    ),
    // 마이페이지: 탭을 누를 때마다 새로 불러오도록 build에서 키를 붙여 만든다. (_mypageVersion)
    _Tab(
      label: '마이페이지',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      screen: SizedBox.shrink(),
    ),
  ];

  int _index = 0;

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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(MainTabScreen.companyOnlyMessage),
            behavior: SnackBarBehavior.floating,
          ),
        );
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
            HomeScreen(key: ValueKey(_homeVersion)),
            PickupMapScreen(key: ValueKey(_mapVersion)),
            // 등록, 에코봇
            for (final tab in _tabs.sublist(
              MainTabScreen.sellTabIndex,
              MainTabScreen.mypageTabIndex,
            ))
              tab.screen,
            MypageScreen(key: ValueKey(_mypageVersion)),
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
