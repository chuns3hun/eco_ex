import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/member_type.dart';
import '../../models/signup_texts.dart';

/// 회원가입 완료 화면. (회원가입 PRD 3-e, 4장)
/// Figma: docs/figma/signup_complete_personal.png, signup_complete_company.png
/// 2단계(레이아웃): 화면 모양까지. 로그인하기 동작은 4단계에서 붙인다.
class SignupCompleteScreen extends StatelessWidget {
  const SignupCompleteScreen({
    super.key,
    required this.memberType,
    required this.email,
  });

  /// 가입한 회원 종류
  final MemberType memberType;

  /// 가입한 이메일 (로그인 화면에 미리 채운다, 4단계)
  final String email;

  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 20;
  static const double _checkOuter = 88; // 옅은 초록 원
  static const double _checkInner = 56; // 초록 원
  static const double _logoBox = 28; // 머리줄 초록 사각형

  void _onLoginPressed() {
    // 4단계: 로그인 화면으로 (탭·이메일 채움)
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final typeLabel = SignupTexts.typeLabel(memberType); // 개인회원 / 기업회원

    return Scaffold(
      // 완료 화면 바탕은 옅은 회색, 카드는 흰색 (PRD 10-7)
      backgroundColor: colors.surfaceContainerLow,
      appBar: AppBar(
        automaticallyImplyLeading: false, // 뒤로 가기 화살표 없음 (Figma)
        backgroundColor: colors.surfaceContainerLowest,
        titleSpacing: _sidePadding,
        title: Row(
          children: [
            Container(
              width: _logoBox,
              height: _logoBox,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(AppTheme.radius / 2),
              ),
              child: Icon(Icons.eco, color: colors.onPrimary, size: 18),
            ),
            const SizedBox(width: 8),
            Text(SignupTexts.completeTitle, style: theme.textTheme.titleMedium),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(_sidePadding, 32, _sidePadding, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: _checkOuter,
                height: _checkOuter,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: _checkInner,
                  height: _checkInner,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, color: colors.onPrimary, size: 32),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              SignupTexts.welcome,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            // Figma 개인 완료 화면의 "기업회원"은 오타로 보고 가입한 종류를 넣는다
            Text(
              SignupTexts.completeDescription(memberType),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SignupTexts.infoCardTitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radius / 2,
                          ),
                        ),
                        child: Icon(
                          memberType == MemberType.company
                              ? Icons.apartment
                              : Icons.person_outline,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(typeLabel, style: theme.textTheme.titleMedium),
                          Text(
                            SignupTexts.infoCardStatus,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.login, color: colors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SignupTexts.nextStepTitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          SignupTexts.nextStepDescription,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, 12),
          child: FilledButton.icon(
            key: const Key('signup_complete_login'),
            onPressed: _onLoginPressed,
            icon: const Icon(Icons.arrow_forward),
            iconAlignment: IconAlignment.end,
            label: const Text(SignupTexts.loginButton),
          ),
        ),
      ),
    );
  }
}

/// 흰 카드 (옅은 테두리, 둥근 모서리)
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}
