import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// 사진을 가져올 곳 (PRD 10-20)
enum PhotoSource { camera, gallery }

/// 사진을 가져오지 못했을 때 (권한 거부, 카메라 없음 등)
class PhotoPickException implements Exception {
  const PhotoPickException();
}

/// 카메라·갤러리에서 사진 1장을 받는다. (판매 등록 PRD 3-b)
/// `image_picker`를 감싸 두어 테스트에서는 가짜로 바꿔 끼운다.
class PhotoPicker {
  const PhotoPicker();

  /// 긴 변 1920px, 품질 85%로 줄여 받는다 (v1 서버: 10MB 이하)
  static const double maxSide = 1920;
  static const int quality = 85;

  /// 고른 사진의 폰 안 경로. 취소하면 null, 실패하면 [PhotoPickException].
  Future<String?> pick(PhotoSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: quality,
      );
      return file?.path;
    } on PlatformException {
      throw const PhotoPickException();
    }
  }
}
