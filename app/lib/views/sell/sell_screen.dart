import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/material_category.dart';
import '../signup/signup_widgets.dart';
import 'sell_sections.dart';

/// 판매 상품 등록 화면 (1단계: 레이아웃 + 더미 데이터)
/// - 위쪽 탭: 전시 소품(타임세일, TIMESALE) / 전시 자재(정가, FIXED)
/// - 폼만 스크롤되고, 맨 아래 "상품 등록하기" 버튼은 고정
/// - 버튼 동작·사진 고르기·날짜 고르기는 3단계에서 연결한다.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  // 더미 데이터: 2단계에서 models/로 옮긴다. (Figma 예시 값)
  static const _tabLabels = ['전시 소품', '전시 자재'];
  static const _dummy = [
    {
      'name': '화이트 라운지 체어 · 4개 세트',
      'quantity': '4',
      'weight': '12',
      'originPrice': '160000',
      'price': '',
      'deadline': '2026.11.12 (목) 18:00',
      'startPrice': '160000',
      'minPrice': '88000',
      'dropPerHour': '10000',
    },
    {
      'name': '알루미늄 트러스 300각 · 3m',
      'quantity': '12',
      'weight': '84',
      'originPrice': '726000',
      'price': '726000',
      'deadline': '',
      'startPrice': '',
      'minPrice': '',
      'dropPerHour': '',
    },
  ];
  static const _slotHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

  int _tab = 0; // 0: 전시 소품(타임세일), 1: 전시 자재(정가)
  MaterialCategory? _category = MaterialCategory.furniture;
  final Set<int> _selectedHours = {14, 15};

  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _weight = TextEditingController();
  final _price = TextEditingController();
  final _originPrice = TextEditingController();
  final _deadline = TextEditingController();
  final _startPrice = TextEditingController();
  final _minPrice = TextEditingController();
  final _dropPerHour = TextEditingController();
  final _location = TextEditingController(text: 'KINTEX 제2전시장 4홀 하역장');
  final _pickupDate = TextEditingController(text: '2026.11.13 (금)');

  bool get _isProp => _tab == 0;

  @override
  void initState() {
    super.initState();
    _fillDummy();
  }

  /// 탭에 맞는 더미 값을 칸에 채운다. (1단계 전용)
  void _fillDummy() {
    final d = _dummy[_tab];
    _name.text = d['name']!;
    _quantity.text = d['quantity']!;
    _weight.text = d['weight']!;
    _originPrice.text = d['originPrice']!;
    _price.text = d['price']!;
    _deadline.text = d['deadline']!;
    _startPrice.text = d['startPrice']!;
    _minPrice.text = d['minPrice']!;
    _dropPerHour.text = d['dropPerHour']!;
    _category = _isProp ? MaterialCategory.furniture : MaterialCategory.metal;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _quantity,
      _weight,
      _price,
      _originPrice,
      _deadline,
      _startPrice,
      _minPrice,
      _dropPerHour,
      _location,
      _pickupDate,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleHour(int hour) {
    setState(() {
      if (!_selectedHours.remove(hour)) _selectedHours.add(hour);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            const _SellHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SellTypeTabs(
                      labels: _tabLabels,
                      selectedIndex: _tab,
                      onChanged: (index) => setState(() {
                        _tab = index;
                        _fillDummy();
                      }),
                    ),
                    const SizedBox(height: 16),
                    PhotoUploadCard(
                      hasPhoto: true,
                      onPick: () {},
                    ), // 3단계: 카메라/갤러리
                    const SizedBox(height: 16),
                    // 상품명 | 수량 | 중량(kg)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: _field('상품명', _name, hint: '상품 이름'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _field(
                            '수량',
                            _quantity,
                            hint: '0',
                            suffix: '개',
                            number: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _field(
                            '중량(kg)',
                            _weight,
                            hint: '0',
                            number: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Figma처럼 수량·중량 아래에 판매가 | 원가 (상품명 아래는 비움)
                    // - 전시 소품: "판매가 / 시작가" = 타임세일 시작 가격(start_price)
                    // - 전시 자재: "판매가 (고정가)" = 정가(price)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Spacer(flex: 2),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _field(
                            _isProp ? '판매가 / 시작가' : '판매가 (고정가)',
                            _isProp ? _startPrice : _price,
                            hint: '0',
                            suffix: '원',
                            number: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _field(
                            '원가',
                            _originPrice,
                            hint: '선택',
                            suffix: '원',
                            number: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const SignupLabel('카테고리'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in MaterialCategory.values)
                          CategoryChip(
                            label: category.label,
                            selected: _category == category,
                            onTap: () => setState(() => _category = category),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TimeSaleCard(
                      enabled: _isProp,
                      deadlineController: _deadline,
                      startPriceController: _startPrice,
                      minPriceController: _minPrice,
                      dropPerHourController: _dropPerHour,
                      onPickDeadline: () {}, // 3단계: 날짜·시간 고르기
                    ),
                    const SizedBox(height: 16),
                    PickupSection(
                      locationController: _location,
                      dateController: _pickupDate,
                      onPickDate: () {}, // 3단계: 날짜 고르기
                      slotHours: _slotHours,
                      selectedHours: _selectedHours,
                      onToggleHour: _toggleHour,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () {}, // 3단계: 서버에 등록
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('상품 등록하기'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required String hint,
    String? suffix,
    bool number = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignupLabel(label),
        SignupTextField(
          hint: hint,
          controller: controller,
          suffixText: suffix,
          keyboardType: number ? TextInputType.number : null,
          maxLines: maxLines,
        ),
      ],
    );
  }
}

/// 위쪽 제목 줄: 뒤로 가기, 제목·부제, EcoEx
class _SellHeader extends StatelessWidget {
  const _SellHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
      child: Row(
        children: [
          IconButton(
            tooltip: '뒤로 가기',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(backgroundColor: AppColors.surface),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '판매 상품 등록',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  '사진부터 수거 일정까지 한 번에',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'EcoEx',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
