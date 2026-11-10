import '../core/formatters.dart';
import 'material_category.dart';
import 'picked_photo.dart';
import 'sale_type.dart';

/// 자재 등록 요청 (POST /materials/, multipart/form-data)
/// 사진(photo)은 파일로, 나머지는 글자 필드(toFields)로 보낸다.
class MaterialCreateRequest {
  const MaterialCreateRequest({
    required this.saleType,
    required this.name,
    required this.category,
    required this.quantity,
    required this.weightKg,
    required this.pickupLocation,
    required this.photo,
    this.originPrice,
    this.price,
    this.startPrice,
    this.minPrice,
    this.dropPerHour,
    this.startAt,
    this.deadline,
  });

  final SaleType saleType;
  final String name;
  final MaterialCategory category;
  final int quantity;
  final String weightKg; // "12.5" (소수점 2자리까지)
  final String pickupLocation;
  final PickedPhoto photo;
  final int? originPrice; // 선택

  // 정가(FIXED)일 때
  final int? price;

  // 타임세일(TIMESALE)일 때 (시각은 한국 시각 벽시계 값)
  final int? startPrice;
  final int? minPrice;
  final int? dropPerHour;
  final DateTime? startAt; // 등록하는 순간
  final DateTime? deadline;

  /// multipart의 글자 필드. 값이 없는 선택 항목은 보내지 않는다.
  Map<String, String> toFields() => {
    'name': name,
    'category': category.label,
    'sale_type': saleType.apiValue,
    'quantity': '$quantity',
    'weight_kg': weightKg,
    'pickup_location': pickupLocation,
    if (originPrice != null) 'origin_price': '$originPrice',
    if (saleType == SaleType.fixed) 'price': '$price',
    if (saleType == SaleType.timesale) ...{
      'start_price': '$startPrice',
      'min_price': '$minPrice',
      'drop_per_hour': '$dropPerHour',
      'start_at': Formatters.toServer(startAt!),
      'deadline': Formatters.toServer(deadline!),
    },
  };
}
