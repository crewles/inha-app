import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/app_logger.dart';
import 'package:inhahub/services/eclass_service.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

EclassService _buildAuthedService(
  Future<ResponseBody> Function(RequestOptions options) handler,
) {
  final dio = Dio(BaseOptions(validateStatus: (s) => s != null && s < 500))
    ..httpClientAdapter = _FakeHttpAdapter(handler);
  return EclassService(dio: dio)
    ..restoreCredentials(const UserCredentials(
      studentId: '12230001',
      eclassPassword: 'pw',
      eclassToken: 'tok123',
    ));
}

ResponseBody _jsonResponse(Object payload) => ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody _htmlResponse(String html) => ResponseBody.fromString(
      html,
      200,
      headers: {
        Headers.contentTypeHeader: ['text/html; charset=utf-8'],
      },
    );

void main() {
  setUp(() async {
    AppLogger.instance.persistToDisk = false;
    await AppLogger.instance.clear();
  });

  test('EclassService.isTransientSocketAbort matches only HttpException aborts',
      () {
    final req = RequestOptions(path: '/webservice/rest/server.php');
    expect(
      EclassService.isTransientSocketAbort(
        const HttpException('Software caused connection abort'),
      ),
      isTrue,
    );
    expect(
      EclassService.isTransientSocketAbort(
        DioException(
          requestOptions: req,
          error: const HttpException('Software caused connection abort'),
        ),
      ),
      isTrue,
    );
    expect(
      EclassService.isTransientSocketAbort(const SocketException('host lookup')),
      isFalse,
    );
    expect(
      EclassService.isTransientSocketAbort(
        DioException(
          requestOptions: req,
          type: DioExceptionType.connectionError,
        ),
      ),
      isFalse,
    );
    expect(
      EclassService.isTransientSocketAbort(
        DioException(
          requestOptions: req,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: req, statusCode: 500),
        ),
      ),
      isFalse,
    );
  });

  test(
      'getPrivateFiles rethrows SocketException connection error without WS fallback or double login',
      () async {
    var loginGetCount = 0;
    var wsCallCount = 0;

    final service = _buildAuthedService((options) async {
      final uri = options.uri.toString();
      if (uri.contains('/login/index.php')) {
        loginGetCount++;
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException("Failed host lookup: 'eclass.inha.ac.kr'"),
        );
      }
      if (uri.contains('webservice/rest/server.php')) {
        wsCallCount++;
        return _jsonResponse({'files': []});
      }
      return _htmlResponse('<html></html>');
    });

    await expectLater(
      service.getPrivateFiles(),
      throwsA(isA<DioException>()),
    );
    expect(loginGetCount, 1);
    expect(wsCallCount, 0);
  });

  test(
      'getPrivateFiles includes diagnostic web and ws details in EclassException',
      () async {
    final service = _buildAuthedService((options) async {
      final uri = options.uri.toString();
      if (uri.contains('/login/index.php') || uri.contains('/user/files.php')) {
        return _htmlResponse(
          '<html><body><form class="form-login">'
          '<input name="username"><input type="password" name="password">'
          '</form></body></html>',
        );
      }
      if (uri.contains('webservice/rest/server.php')) {
        final data = options.data as Map;
        if (data['wsfunction'] == 'core_webservice_get_site_info') {
          return _jsonResponse({'userid': 77});
        }
        if (data['wsfunction'] == 'core_files_get_files') {
          return _jsonResponse({
            'exception': 'moodle_exception',
            'errorcode': 'nopermission',
            'message': 'Access control exception',
          });
        }
      }
      return _htmlResponse('<html></html>');
    });

    await expectLater(
      service.getPrivateFiles(),
      throwsA(
        isA<EclassException>().having(
          (e) => e.message,
          'message',
          allOf(
            contains('Could not reach eClass Private Files'),
            contains('web: login page'),
            contains('ws: Access control exception'),
          ),
        ),
      ),
    );
  });

  test(
      'callWebService retries once on transient HttpException without refreshing token, and fails fast on SocketException',
      () async {
    var wsCalls = 0;
    var tokenCalls = 0;

    final retryService = _buildAuthedService((options) async {
      final uri = options.uri.toString();
      if (uri.contains('/login/token.php')) {
        tokenCalls++;
        return _jsonResponse({'token': 'refreshed'});
      }
      if (uri.contains('webservice/rest/server.php')) {
        wsCalls++;
        if (wsCalls == 1) {
          throw DioException(
            requestOptions: options,
            error: const HttpException('Software caused connection abort'),
          );
        }
        return _jsonResponse({'ok': true});
      }
      return _htmlResponse('ok');
    });

    final res = await retryService.callWebService('core_enrol_get_users_courses', {});
    expect(res, {'ok': true});
    expect(wsCalls, 2);
    expect(tokenCalls, 0);

    var dnsCalls = 0;
    final dnsService = _buildAuthedService((options) async {
      dnsCalls++;
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: const SocketException("Failed host lookup: 'eclass.inha.ac.kr'"),
      );
    });

    await expectLater(
      dnsService.callWebService('core_enrol_get_users_courses', {}),
      throwsA(isA<DioException>()),
    );
    expect(dnsCalls, 1);
  });

  test(
      'getAssignmentsViaApi aborts worker pool & skips HTML fallback on mid-batch SocketException, preserving cache',
      () async {
    var statusCalls = 0;
    var htmlFallbackCalls = 0;

    final rawAssignments = [
      for (int i = 1; i <= 8; i++)
        {
          'id': 100 + i,
          'cmid': 200 + i,
          'name': 'Lab $i',
          'duedate': 1794800000 + i * 60,
          'grade': 10,
        },
    ];

    final service = _buildAuthedService((options) async {
      final uri = options.uri.toString();
      if (uri.contains('/mod/assign/index.php')) {
        htmlFallbackCalls++;
        return _htmlResponse('<html></html>');
      }
      if (uri.contains('webservice/rest/server.php')) {
        final data = options.data as Map;
        final fn = data['wsfunction']?.toString();
        if (fn == 'mod_assign_get_assignments') {
          return _jsonResponse({
            'courses': [
              {
                'id': 42,
                'fullname': 'Operating Systems',
                'assignments': rawAssignments,
              },
            ],
          });
        }
        if (fn == 'mod_assign_get_submission_status') {
          statusCalls++;
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            error: const SocketException("Failed host lookup: 'eclass.inha.ac.kr'"),
          );
        }
      }
      return _htmlResponse('ok');
    });

    final cachedById = {
      for (int i = 1; i <= 8; i++)
        '42::${100 + i}': Assignment(
          id: '42::${100 + i}',
          assignId: 100 + i,
          courseId: '42',
          courseName: 'Operating Systems',
          name: 'Lab $i',
          due: '16.11.2026 15:00',
          status: 'Submitted for grading',
          grade: '9',
          gradeMax: '10',
        ),
    };

    final assigns = await service.getAssignmentsViaApi(
      courseIds: ['42'],
      cachedById: cachedById,
    );

    expect(assigns.length, 8);
    expect(statusCalls, lessThanOrEqualTo(4));
    expect(htmlFallbackCalls, 0);
    expect(service.lastAssignmentsStatusFailures, 8);
    expect(assigns.every((a) => a.status == 'Submitted for grading'), isTrue);
    expect(assigns.every((a) => a.grade == '9'), isTrue);
  });
}
