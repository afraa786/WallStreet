import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Optional WallStreet server. Empty means the app runs everything on the phone.
/// Pass --dart-define=API_URL=https://... when building to point it at a server by default.
const kDefaultApiUrl = String.fromEnvironment('API_URL');

/// Saved under a new key, so the old "localhost" default from earlier versions is not picked up.
const _prefKey = 'serverUrl';

final apiBaseUrlProvider = StateNotifierProvider<ApiBaseUrlNotifier, String>(
  (ref) => ApiBaseUrlNotifier(),
);

class ApiBaseUrlNotifier extends StateNotifier<String> {
  ApiBaseUrlNotifier() : super(kDefaultApiUrl) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString(_prefKey) ?? kDefaultApiUrl;
  }

  Future<void> updateBaseUrl(String value) async {
    final normalized = value.trim();
    state = normalized.isEmpty ? kDefaultApiUrl : normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, state);
  }
}

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(apiBaseUrlProvider)),
);

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiClient {
  final Dio _dio;

  ApiClient(String host)
      : _dio = Dio(
          BaseOptions(
            baseUrl: '${host.trim().replaceAll(RegExp(r'/+$'), '')}/api/v1',
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 20),
            responseType: ResponseType.json,
          ),
        ) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers['Accept'] = 'application/json';
        return handler.next(options);
      },
      onError: (e, handler) {
        handler.reject(DioException(
          requestOptions: e.requestOptions,
          response: e.response,
          error: _messageFor(e),
        ));
      },
    ));
  }

  /// Turns a failed request into one sentence for the user, preferring the server's own message.
  static String _messageFor(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) return '${errors.values.first}';
      final detail = body['detail'];
      if (detail is String && detail.isNotEmpty && status != null && status < 500) return detail;
    }
    if (status == null) return 'Cannot reach the WallStreet server. Check the server address in Settings, or clear it to run on this phone.';
    if (status == 404) return 'Not found. Check the stock symbol.';
    if (status == 429) return 'Market data limit reached. Try again in a minute.';
    if (status == 502) return 'Market data is unavailable right now. Try again shortly.';
    if (status >= 500) return 'Server error. Please try again later.';
    return 'Request failed ($status).';
  }

  Future<T> get<T>(String path,
      {Map<String, dynamic>? queryParameters,
      Map<String, dynamic>? headers}) async {
    try {
      final response = await _dio.get<T>(path,
          queryParameters: queryParameters,
          options: headers != null ? Options(headers: headers) : null);
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException(error.error?.toString() ?? 'Unknown network error');
    } catch (error) {
      throw ApiException(error.toString());
    }
  }

  Future<T> post<T>(String path,
      {Map<String, dynamic>? data,
      Map<String, dynamic>? queryParameters,
      Map<String, dynamic>? headers}) async {
    try {
      final response = await _dio.post<T>(path,
          data: data,
          queryParameters: queryParameters,
          options: headers != null ? Options(headers: headers) : null);
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException(error.error?.toString() ?? 'Unknown network error');
    } catch (error) {
      throw ApiException(error.toString());
    }
  }

  Future<T> delete<T>(String path, {Map<String, dynamic>? headers}) async {
    try {
      final response = await _dio.delete<T>(path,
          options: headers != null ? Options(headers: headers) : null);
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException(error.error?.toString() ?? 'Unknown network error');
    } catch (error) {
      throw ApiException(error.toString());
    }
  }
}
