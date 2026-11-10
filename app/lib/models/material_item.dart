import '../core/formatters.dart';
import 'material_category.dart';
import 'pickup_slot.dart';
import 'sale_type.dart';

/// 서버가 돌려주는 자재 한 개 (목록·상세·등록 응답이 모두 이 모양)
/// Flutter의 Material 위젯과 이름이 겹치지 않게 MaterialItem으로 부른다.
class MaterialItem {
  const MaterialItem({
    required this.materialId,
    required this.name,
    required this.category,
    required this.conditionGrade,
    required this.saleType,
    required this.quantity,
    required this.weightKg,
    required this.originPrice,
    required this.price,
    required this.currentPrice,
    required this.photoUrl,
    required this.pickupLocation,
    required this.sellerName,
    required this.timesale,
    required this.pickupSlots,
  });

  final int materialId;
  final String name;
  final MaterialCategory? category;
  final String? conditionGrade; // A·B·C, Vision AI 연결 전에는 null
  final SaleType saleType;
  final int quantity;
  final String weightKg; // 서버가 "12.50"처럼 글자로 준다
  final int? originPrice;
  final int? price; // 정가 (타임세일이면 null)
  final int? currentPrice; // 정가면 price, 타임세일이면 지금 가격
  final String? photoUrl;
  final String pickupLocation;
  final String sellerName;
  final TimeSaleInfo? timesale;
  final List<PickupSlot> pickupSlots; // 상세 응답에만 있다. 없으면 빈 목록

  factory MaterialItem.fromJson(Map<String, dynamic> json) {
    final timesale = json['timesale'];
    final slots = json['pickup_slots'] as List?;
    return MaterialItem(
      materialId: json['material_id'] as int,
      name: json['name'] as String,
      category: MaterialCategory.fromLabel(json['category'] as String?),
      conditionGrade: json['condition_grade'] as String?,
      saleType: SaleType.fromApi(json['sale_type'] as String),
      quantity: json['quantity'] as int,
      weightKg: json['weight_kg'].toString(),
      originPrice: json['origin_price'] as int?,
      price: json['price'] as int?,
      currentPrice: json['current_price'] as int?,
      photoUrl: json['photo_url'] as String?,
      pickupLocation: json['pickup_location'] as String,
      sellerName:
          (json['seller'] as Map<String, dynamic>)['company_name'] as String,
      timesale: timesale == null
          ? null
          : TimeSaleInfo.fromJson(timesale as Map<String, dynamic>),
      pickupSlots: [
        for (final slot in slots ?? const [])
          PickupSlot.fromJson(slot as Map<String, dynamic>),
      ],
    );
  }
}

/// 타임세일 정보 (material.timesale)
class TimeSaleInfo {
  const TimeSaleInfo({
    required this.startPrice,
    required this.minPrice,
    required this.dropPerHour,
    required this.startAt,
    required this.deadline,
    required this.isEnded,
  });

  final int startPrice;
  final int minPrice;
  final int dropPerHour;
  final DateTime startAt; // 한국 시각
  final DateTime deadline; // 한국 시각
  final bool isEnded;

  factory TimeSaleInfo.fromJson(Map<String, dynamic> json) => TimeSaleInfo(
    startPrice: json['start_price'] as int,
    minPrice: json['min_price'] as int,
    dropPerHour: json['drop_per_hour'] as int,
    startAt: Formatters.fromServer(json['start_at'] as String),
    deadline: Formatters.fromServer(json['deadline'] as String),
    isEnded: json['is_ended'] as bool,
  );
}
