import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../features/auth/auth_provider.dart';
import '../features/sell/sell_provider.dart';
import '../models/member_info.dart';
import '../models/member_type.dart';
import 'login/login_screen.dart';
import 'sell/sell_screen.dart';

/// 로그인 성공 후 보여 주는 임시 화면. 홈 화면을 만들면 바꾼다.
/// - 내 정보 확인: 저장된 토큰으로 GET /auth/me/ 를 불러 토큰이 제대로 쓰이는지 확인
/// - 로그아웃: 저장된 토큰을 지우고 로그인 화면으로
class TempHomeScreen extends StatefulWidget {
  const TempHomeScreen({super.key});

  @override
  State<TempHomeScreen> createState() => _TempHomeScreenState();
}

class _TempHomeScreenState extends State<TempHomeScreen> {
  bool _loadingMe = false;
  MemberInfo? _me;

  Future<void> _checkMe() async {
    setState(() => _loadingMe = true);
    try {
      final me = await context.read<AuthProvider>().fetchMe();
      if (mounted) setState(() => _me = me);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loadingMe = false);
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    // 이전 화면을 모두 지우고 로그인 화면으로
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = context.watch<AuthProvider>().currentMember;

    return Scaffold(
      appBar: AppBar(title: const Text('임시 홈')),
      body: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${member?.name ?? ''}님, 로그인되었습니다',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              '회원 종류: ${member?.memberType.label ?? '-'}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            // 판매는 기업 회원만 할 수 있으므로 기업 회원에게만 보여 준다.
            if (member?.memberType == MemberType.company) ...[
              FilledButton.icon(
                // 판매 등록 화면마다 새 SellProvider를 붙인다. (화면을 나가면 상태도 사라짐)
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider(
                      create: (_) => SellProvider(),
                      child: const SellScreen(),
                    ),
                  ),
                ),
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('판매 등록'),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton(
              onPressed: _loadingMe ? null : _checkMe,
              child: Text(_loadingMe ? '확인 중...' : '내 정보 확인'),
            ),
            if (_me != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '서버에서 받은 내 정보\n'
                  '번호: ${_me!.id}\n'
                  '이름: ${_me!.name}\n'
                  '이메일: ${_me!.email}\n'
                  '회원 종류: ${_me!.memberType.label}',
                  style: const TextStyle(height: 1.6),
                ),
              ),
            ],
            const Spacer(),
            FilledButton(onPressed: _logout, child: const Text('로그아웃')),
          ],
        ),
      ),
    );
  }
}
