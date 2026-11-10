import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';

/// 회원가입 화면에서 같이 쓰는 작은 위젯들

/// 왼쪽 위 EcoEx 로고 (아이콘 + Eco 검정 + Ex 초록)
class EcoExLogo extends StatelessWidget {
  const EcoExLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.autorenew, color: AppColors.primary, size: 22),
        SizedBox(width: 4),
        Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            children: [
              TextSpan(
                text: 'Eco',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              TextSpan(
                text: 'Ex',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 입력칸 위의 작은 제목. 오른쪽에 보조 문구를 붙일 수 있다.
class SignupLabel extends StatelessWidget {
  const SignupLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          // 좁은 칸(예: 판매 등록의 "판매가 / 시작가")에서는 넘치지 않고 줄바꿈된다.
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

InputDecoration _decoration(
  String hint, {
  Widget? suffixIcon,
  String? suffixText,
  bool enabled = true,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.border),
  );
  final errorBorder = border.copyWith(
    borderSide: BorderSide(color: Colors.red.shade400),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
    filled: true,
    // 막힌 칸(예: 전시 자재의 타임세일 칸)은 연회색으로 보여 준다.
    fillColor: enabled ? Colors.white : AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: border,
    disabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: errorBorder,
    focusedErrorBorder: errorBorder,
    errorMaxLines: 2,
    suffixIcon: suffixIcon,
    suffixText: suffixText,
    suffixStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
  );
}

/// 둥근 흰색 입력칸. isPassword면 눈 아이콘으로 글자를 보이거나 가린다.
/// validator가 메시지를 돌려주면 칸 아래에 빨간 글씨로 보여 준다.
/// (판매 등록에서도 쓴다: 여러 줄 입력, 단위 표시, 누르면 날짜를 고르는 읽기 전용 칸)
class SignupTextField extends StatefulWidget {
  const SignupTextField({
    super.key,
    required this.hint,
    this.controller,
    this.validator,
    this.onChanged,
    this.keyboardType,
    this.isPassword = false,
    this.enabled = true,
    this.maxLines = 1,
    this.suffixText,
    this.suffixIcon,
    this.readOnly = false,
    this.onTap,
    this.inputFormatters,
  });

  final String hint;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final bool isPassword;
  final bool enabled;
  final int maxLines; // 2 이상이면 여러 줄 입력
  final String? suffixText; // 칸 오른쪽 단위 (예: 원, kg)
  final Widget? suffixIcon; // 칸 오른쪽 아이콘 (예: 달력)
  final bool readOnly; // 글자를 직접 못 치고 onTap으로만 값을 바꾸는 칸
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters; // 예) 숫자만 입력

  @override
  State<SignupTextField> createState() => _SignupTextFieldState();
}

class _SignupTextFieldState extends State<SignupTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      keyboardType: widget.keyboardType,
      obscureText: widget.isPassword && _obscure,
      autocorrect: !widget.isPassword,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      inputFormatters: widget.inputFormatters,
      textInputAction: widget.maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: _decoration(
        widget.hint,
        enabled: widget.enabled,
        suffixText: widget.suffixText,
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _obscure ? '비밀번호 보기' : '비밀번호 가리기',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : widget.suffixIcon,
      ),
    );
  }
}

/// 둥근 흰색 드롭다운 (관심 지역, 전시·인테리어 분야)
class SignupDropdown extends StatelessWidget {
  const SignupDropdown({
    super.key,
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(
        Icons.keyboard_arrow_down,
        color: AppColors.textSecondary,
      ),
      decoration: _decoration(hint),
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      borderRadius: BorderRadius.circular(12),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item, child: Text(item)),
      ],
      onChanged: onChanged,
    );
  }
}

/// 관심 품목 선택 칩. 선택되면 초록 배경 + 체크 표시
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(Icons.check, size: 14, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              '#$label',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 아이콘이 붙은 흰색 안내 상자 (폼 맨 아래)
class SignupInfoBox extends StatelessWidget {
  const SignupInfoBox({super.key, required this.text, this.highlight = false});

  final String text;
  final bool highlight; // true면 글자를 초록으로 (기업 회원 안내)

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.recycling, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: highlight ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
