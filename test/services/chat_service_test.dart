import 'dart:convert';

import 'package:betrains/models/chat_message.dart';
import 'package:betrains/services/chat_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('ChatMessage parses fields, room type and gif url', () {
    final msg = ChatMessage.fromJson('k1', {
      'user_name': 'Chris',
      'user_message': 'Retard! https://example.com/train.gif',
      'entry_date': '2026-12-12 13:05:10',
      'train_id': 'BE.NMBS.IC3834',
      'donator': true,
    });

    expect(msg.userName, 'Chris');
    expect(msg.cleanRoomId, 'IC3834');
    expect(msg.isStationRoom, isFalse);
    expect(msg.gifUrl, 'https://example.com/train.gif');
    expect(msg.textWithoutGif, 'Retard!');
    expect(msg.shortTime, '13:05');
    expect(msg.donator, isTrue);

    final stationMsg = ChatMessage.fromJson('k2', {
      'user_name': 'Alex',
      'user_message': 'Quai 3',
      'entry_date': '2026-12-12 13:06:00',
      'train_id': 'station:008813003',
    });
    expect(stationMsg.isStationRoom, isTrue);
  });

  test('ChatService fetches and posts messages via Firebase REST', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    late Uri lastUri;
    late String lastMethod;

    final client = MockClient((req) async {
      lastUri = req.url;
      lastMethod = req.method;
      if (req.method == 'GET') {
        return http.Response(
          jsonEncode({
            '-A1': {
              'user_name': 'Bob',
              'user_message': 'Salut',
              'entry_date': '2026-12-12 13:00:00',
              'train_id': 'IC3834',
            },
          }),
          200,
        );
      }
      return http.Response('{"name":"-A2"}', 200);
    });

    final service = ChatService(client: client);
    final list = await service.fetchMessages(roomId: 'IC3834');
    expect(lastMethod, 'GET');
    expect(lastUri.path, '/chat.json');
    expect(lastUri.queryParameters['equalTo'], '"IC3834"');
    expect(list, hasLength(1));
    expect(list.first.userMessage, 'Salut');

    await service.sendMessage(
      userName: 'Chris',
      message: 'En route',
      roomId: 'IC3834',
    );
    expect(lastMethod, 'POST');
    expect(lastUri.path, '/chat.json');
  });
}
