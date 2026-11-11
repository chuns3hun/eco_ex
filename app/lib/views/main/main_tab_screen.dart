import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_provider.dart';
import '../common/coming_soon_view.dart';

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

  /// 등록 탭 위치
  static const int sellTabIndex = 2;

  /// 기업 회원이 아닐 때 보여 줄 안내
  static const String companyOnlyMessage = '판매 등록은 기업 회원만 할 수 있어요';

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  static const List<_Tab> _tabs = [
    _Tab(
      label: '홈',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      screen: ComingSoonView(title: '홈'),
    ),
    _Tab(
      label: '지도',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
      screen: ComingSoonView(title: '지도'),
    ),
    // 등록: 탭 화면을 바꾸지 않고 위로 새 화면을 연다. (_openSellScreen)
    _Tab(
      label: '등록',
      icon: Icons.add_box_outlined,
      selectedIcon: Icons.add_box,
      screen: ComingSoonView(title: '판매 등록'),
    ),
    _Tab(
      label: '에코봇',
      icon: Icons.smart_toy_outlined,
      selectedIcon: Icons.smart_toy,
      screen: ComingSoonView(title: '에코봇'),
    ),
    _Tab(
      label: '마이페이지',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      screen: ComingSoonView(title: '마이페이지'),
    ),
  ];

  int _index = 0;

  void _onTabSelected(int index) {
    if (index == MainTabScreen.sellTabIndex) {
      _openSellScreen();
      return;
    }
    setState(() => _index = index);
  }

  /// 등록 탭: 기업 회원이면 판매 등록 화면을 위로 열고, 아니면 안내만 한다.
  void _openSellScreen() {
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
    final sellTab = _tabs[MainTabScreen.sellTabIndex];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('판매 등록')),
          body: sellTab.screen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [for (final tab in _tabs) tab.screen],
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
