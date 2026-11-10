import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

/// 서버 요청이 실패했을 때 화면에 보여 줄 한국어 메시지를 담는다.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode; // 서버에 연결하지 못했으면 null

  /// 필드별 서버 오류. 예) {"email": ["... 이미 존재합니다."]}
  /// 화면에서 어떤 칸이 문제인지 알고 싶을 때 쓴다.
  final Map<String, List<String>> fieldErrors;

  @override
  String toString() => message;
}

/// 모든 API 요청이 거치는 공통 함수.
/// - 주소는 ApiConfig.baseUrl만 쓴다.
/// - 응답을 UTF-8로 읽어 한글이 깨지지 않게 한다.
/// - 실패하면 ApiException(한국어 메시지)을 던진다.
class ApiClient {
  /// 테스트에서 가짜 응답을 돌려주는 client로 바꿀 수 있다.
  static http.Client client = http.Client();

  // 로그인은 서버가 비밀번호를 해시로 확인하느라 1~2초 걸리고,
  // 에뮬레이터를 같이 켠 PC에서는 6초 넘게 걸리기도 해서 넉넉히 둔다.
  static const _timeout = Duration(seconds: 15);

  // 사진 업로드는 파일 크기만큼 더 걸리므로 넉넉히 둔다.
  static const _uploadTimeout = Duration(seconds: 30);

  static Future<Map<String, dynamic>> get(String path, {String? token}) async {
    return await _send(() => client.get(_uri(path), headers: _headers(token)))
        as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return await _send(
      () => client.post(
        _uri(path),
        headers: _headers(token),
        body: jsonEncode(body),
      ),
    ) as Map<String, dynamic>;
  }

  /// 응답이 JSON 목록([...])인 GET. 예) 자재 목록
  static Future<List<dynamic>> getForList(String path, {String? token}) async {
    final body = await _send(
      () => client.get(_uri(path), headers: _headers(token)),
    );
    if (body is! List) {
      throw const ApiException('서버 응답 형식이 올바르지 않습니다.');
    }
    return body;
  }

  /// 응답이 JSON 목록([...])인 POST. 예) 수거 슬롯 등록
  static Future<List<dynamic>> postForList(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return await _send(
      () => client.post(
        _uri(path),
        headers: _headers(token),
        body: jsonEncode(body),
      ),
    ) as List<dynamic>;
  }

  /// 파일을 함께 보내는 POST (multipart/form-data). 예) 자재 등록 + 사진
  /// - fields: 글자 필드
  /// - fileField, fileName, fileBytes: 파일 하나
  static Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required String fileName,
    required List<int> fileBytes,
    String? token,
  }) async {
    return await _send(() async {
      final request = http.MultipartRequest('POST', _uri(path))
        ..fields.addAll(fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes,
            filename: fileName,
          ),
        );
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      // send()는 응답을 조금씩 받는 StreamedResponse를 주므로, 한 번에 모아 Response로 바꾼다.
      return http.Response.fromStream(await client.send(request));
    }, timeout: _uploadTimeout) as Map<String, dynamic>;
  }

  static Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  static Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  /// 요청을 보내고, 성공하면 JSON(Map 또는 List)을 돌려준다.
  static Future<dynamic> _send(
    Future<http.Response> Function() request, {
    Duration timeout = _timeout,
  }) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      debugPrint('ApiClient: 시간 초과');
      throw const ApiException('서버 응답이 없습니다. 잠시 후 다시 시도해 주세요.');
    } catch (e) {
      // 화면에는 쉬운 메시지를 보여 주고, 실제 오류는 개발용 로그에 남긴다.
      debugPrint('ApiClient: 연결 오류 $e');
      throw const ApiException('서버에 연결할 수 없습니다. 서버가 켜져 있는지 확인해 주세요.');
    }

    final dynamic body = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    throw ApiException(
      _errorMessage(body) ?? '요청에 실패했습니다. (오류 코드 ${response.statusCode})',
      statusCode: response.statusCode,
      fieldErrors: _fieldErrors(body),
    );
  }

  /// {"email": ["..."], "business_number": ["..."]} → 필드별 메시지 목록
  static Map<String, List<String>> _fieldErrors(dynamic body) {
    if (body is! Map) return const {};
    return {
      for (final entry in body.entries)
        if (entry.value is List)
          entry.key.toString(): [
            for (final message in entry.value as List) message.toString(),
          ],
    };
  }

  static dynamic _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  /// 서버 오류 응답에서 메시지 하나를 꺼낸다.
  /// {"detail": "..."} 또는 {"email": ["..."]} 두 모양을 모두 처리한다.
  static String? _errorMessage(dynamic body) {
    if (body is! Map || body.isEmpty) return null;
    if (body['detail'] is String) return body['detail'] as String;

    final first = body.values.first;
    if (first is List && first.isNotEmpty) return first.first.toString();
    if (first is String) return first;
    return null;
  }
}
