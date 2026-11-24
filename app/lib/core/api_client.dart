import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_storage.dart';

/// 요청이 실패했을 때 던지는 오류. [message]는 화면에 그대로 보여 줄 한국어 문장이다.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;

  /// 서버가 돌려준 상태 코드 (연결 실패·시간 초과면 null)
  final int? statusCode;

  /// 칸별 오류 (Django REST framework 400 응답).
  /// 예: `{"email": ["...이미 존재합니다."]}` → `{'email': ['...이미 존재합니다.']}`
  /// 어느 칸이 문제인지 화면에서 알아야 할 때 쓴다. 없으면 빈 Map.
  final Map<String, List<String>> fieldErrors;

  @override
  String toString() => message;
}

/// 모든 서버 요청이 거치는 공통 함수. (PRD 3-c)
/// - JSON으로 보내고 받으며, 한글이 깨지지 않게 UTF-8로 읽는다.
/// - 15초가 지나면 실패로 본다.
/// - 실패하면 한국어 메시지를 담은 [ApiException]을 던진다.
/// - 로그인 토큰이 있으면 `Authorization: Bearer <토큰>`을 붙인다.
/// 더미 데이터는 여기서 다루지 않는다. 더미 모드 처리는 각 서비스가 한다.
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    Duration? timeout,
    Future<String?> Function()? readToken,
  }) : readToken = readToken ?? TokenStorage().readAccessToken,
       _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;

  /// 저장된 access 토큰을 읽는 함수. 기본은 token_storage에서 읽는다.
  final Future<String?> Function() readToken;

  /// 로그인한 뒤 401(토큰 만료·잘못된 토큰)이 오면 부른다.
  /// 앱 시작(main.dart)에서 "토큰 지우고 로그인 화면으로"를 넣는다. 화면마다 처리하지 않는다.
  static void Function()? onSessionExpired;

  static const String connectionError = '서버에 연결할 수 없습니다.';
  static const String timeoutError = '서버 응답이 늦어요. 잠시 후 다시 시도해 주세요.';
  static const String unauthorizedError = '로그인이 필요합니다.';
  static const String forbiddenError = '권한이 없습니다.';
  static const String notFoundError = '요청한 정보를 찾을 수 없습니다.';
  static const String serverError = '서버에 문제가 생겼습니다. 잠시 후 다시 시도해 주세요.';
  static const String badRequestError = '요청을 처리하지 못했습니다.';
  static const String formatError = '서버 응답을 읽을 수 없습니다.';
  static const String fileError = '보낼 파일을 읽을 수 없습니다.';

  /// GET 요청. [path]는 `/health/`처럼 `/api/v1` 뒤의 주소다.
  Future<dynamic> get(String path) => _send('GET', path);

  /// POST 요청. [body]는 JSON으로 바꿔 보낸다.
  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  /// 파일을 같이 보내는 POST 요청 (multipart/form-data). (판매 등록 PRD 10-2)
  /// [fields]는 글자 칸, [files]는 칸 이름 → 폰 안의 파일 경로다.
  /// 토큰·시간 제한·오류 처리는 [post]와 같다.
  Future<dynamic> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    Map<String, String> files = const {},
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..fields.addAll(fields);
    try {
      for (final entry in files.entries) {
        request.files.add(
          await http.MultipartFile.fromPath(entry.key, entry.value),
        );
      }
    } on FileSystemException {
      throw const ApiException(fileError);
    }
    return _sendRequest(request);
  }

  Future<dynamic> _send(String method, String path, {Object? body}) {
    final request = http.Request(method, Uri.parse('$_baseUrl$path'));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return _sendRequest(request);
  }

  /// 요청을 보내고 응답을 JSON으로 읽는다. 실패하면 [ApiException].
  Future<dynamic> _sendRequest(http.BaseRequest request) async {
    request.headers['Accept'] = 'application/json';
    final token = await readToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(timeoutError);
    } on SocketException {
      throw const ApiException(connectionError);
    } on http.ClientException {
      throw const ApiException(connectionError);
    }

    final dynamic json = _decode(response);
    final code = response.statusCode;
    if (code >= 200 && code < 300) return json;
    // 토큰을 붙인 요청이 401이면 로그인이 만료된 것. 로그인 요청 자체의 401(비밀번호 틀림)은 빼고.
    final isLogin = request.url.path.endsWith('/auth/login/');
    if (code == 401 && token != null && token.isNotEmpty && !isLogin) {
      onSessionExpired?.call();
    }
    throw ApiException(
      _errorMessage(code, json),
      statusCode: code,
      fieldErrors: code == 400 ? _fieldErrors(json) : const {},
    );
  }

  /// 400 응답의 칸별 오류: 값이 글자 목록인 칸만 모은다. (detail 등은 제외)
  Map<String, List<String>> _fieldErrors(dynamic json) {
    if (json is! Map) return const {};
    return {
      for (final entry in json.entries)
        if (entry.value is List && (entry.value as List).isNotEmpty)
          entry.key.toString(): [
            for (final message in entry.value as List) message.toString(),
          ],
    };
  }

  /// 응답 본문을 UTF-8로 읽어 JSON으로 바꾼다. 본문이 없으면 null.
  dynamic _decode(http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      // 성공 응답인데 JSON이 아니면 읽을 수 없다고 알린다.
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ApiException(formatError, statusCode: response.statusCode);
      }
      return null; // 실패 응답이면 아래에서 상태 코드로 메시지를 정한다.
    }
  }

  String _errorMessage(int code, dynamic json) {
    if (code == 401) return unauthorizedError;
    if (code == 404) return notFoundError;
    if (code >= 500) return serverError;
    // 400·403: 서버가 보낸 안내(detail 또는 message)가 있으면 그대로 쓴다.
    // 예: 403 "내 주문만 완료할 수 있습니다."
    if (json is Map) {
      for (final key in ['detail', 'message']) {
        final value = json[key];
        if (value is String && value.isNotEmpty) return value;
      }
    }
    return code == 403 ? forbiddenError : badRequestError;
  }
}
