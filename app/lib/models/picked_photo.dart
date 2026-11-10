import 'dart:typed_data';

/// 카메라나 갤러리에서 고른 사진 1장.
/// 파일 경로 대신 내용(바이트)을 들고 있어서, 화면 미리보기와 서버 전송에 그대로 쓴다.
class PickedPhoto {
  const PickedPhoto({required this.fileName, required this.bytes});

  final String fileName; // 확장자 확인용 (서버는 jpg, jpeg, png, webp만 받음)
  final Uint8List bytes;

  static const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
  static const maxBytes = 10 * 1024 * 1024; // 서버 제한 10MB

  String get extension {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  }

  bool get hasAllowedExtension => allowedExtensions.contains(extension);
}
