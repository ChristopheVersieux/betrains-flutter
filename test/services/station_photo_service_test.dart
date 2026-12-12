import 'dart:convert';
import 'dart:typed_data';

import 'package:betrains/services/station_photo_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('StationPhotoService resolves trusted root asset on 200', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    final client = MockClient((req) async {
      if (req.method == 'HEAD') {
        return http.Response('', 200);
      }
      return http.Response('null', 200);
    });

    final service = StationPhotoService(client: client);
    final state = await service.resolve('BE.NMBS.008813003');
    expect(state.status, StationPhotoStatus.trusted);
    expect(
      state.displayUrl,
      'https://res.cloudinary.com/dywgd02hq/image/upload/008813003.jpg',
    );
  });

  test('StationPhotoService blurs pending photo until 3 votes', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    var votes = 2;

    final client = MockClient((req) async {
      if (req.method == 'HEAD') return http.Response('', 404);
      if (req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'url':
                'https://res.cloudinary.com/dywgd02hq/image/upload/v1/pending/008813003_abc.jpg',
            'votes': votes,
            'reports': 0,
          }),
          200,
        );
      }
      if (req.method == 'PATCH') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        votes = body['votes'] as int;
        return http.Response(req.body, 200);
      }
      return http.Response('{}', 200);
    });

    final service = StationPhotoService(client: client);
    final pending = await service.resolve('008813003');
    expect(pending.status, StationPhotoStatus.pending);
    expect(pending.displayUrl, contains('/e_blur:1200/'));
    expect(pending.votes, 2);

    final approved = await service.vote(
      stationId: '008813003',
      current: pending,
      approve: true,
    );
    expect(approved.status, StationPhotoStatus.trusted);
    expect(approved.votes, 3);
    expect(approved.displayUrl, isNot(contains('e_blur')));
  });

  test('StationPhotoService uploads to Cloudinary and saves pending in RTDB', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    late String savedBody;

    final client = MockClient((req) async {
      if (req.url.host == 'api.cloudinary.com') {
        return http.Response(
          jsonEncode({
            'secure_url':
                'https://res.cloudinary.com/dywgd02hq/image/upload/v1/pending/008813003_xyz.jpg',
          }),
          200,
        );
      }
      if (req.method == 'PUT') {
        savedBody = req.body;
        return http.Response(req.body, 200);
      }
      return http.Response('{}', 200);
    });

    final service = StationPhotoService(client: client);
    final uploaded = await service.uploadPending(
      stationId: 'BE.NMBS.008813003',
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'test.jpg',
    );
    expect(uploaded.status, StationPhotoStatus.pending);
    expect(uploaded.displayUrl, contains('/e_blur:1200/'));
    expect(uploaded.hasVoted, isTrue);
    expect(jsonDecode(savedBody)['votes'], 0);
  });
}
