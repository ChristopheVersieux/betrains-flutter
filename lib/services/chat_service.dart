import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_message.dart';
import 'irail_exception.dart';

class ChatProfile {
  const ChatProfile({
    required this.nickname,
    this.email = '',
    this.photoUrl = '',
  });

  final String nickname;
  final String email;
  final String photoUrl;

  bool get isGoogleSignedIn => email.isNotEmpty;
}

/// Client for the BeTrains Firebase Realtime Database `chat` node.
class ChatService {
  ChatService({
    http.Client? client,
    String baseUrl = defaultBaseUrl,
    SharedPreferencesAsync? prefs,
  }) : _client = client ?? http.Client(),
       _baseUri = Uri.parse(baseUrl),
       _prefs = prefs ?? SharedPreferencesAsync();

  static const defaultBaseUrl = 'https://api-project-88757012213.firebaseio.com';
  static const _serverClientId =
      '88757012213-7j5l77kng4rei7dv06qhvio3h4l3teg8.apps.googleusercontent.com';

  static const _kNickname = 'prefname';
  static const _kEmail = 'prefmail';
  static const _kPhoto = 'profilepic';

  static bool _googleInitialized = false;

  final http.Client _client;
  final Uri _baseUri;
  final SharedPreferencesAsync _prefs;
  bool _useClientRoomFilter = false;

  Future<ChatProfile> readProfile() async {
    final name = await _prefs.getString(_kNickname);
    final email = await _prefs.getString(_kEmail);
    final photo = await _prefs.getString(_kPhoto);
    return ChatProfile(
      nickname: (name == null || name.trim().isEmpty)
          ? 'Anonymous'
          : name.trim(),
      email: email?.trim() ?? '',
      photoUrl: photo?.trim() ?? '',
    );
  }

  Future<String> readNickname() async => (await readProfile()).nickname;

  Future<void> writeNickname(String nickname) async {
    final clean = nickname.trim();
    if (clean.isEmpty) {
      await _prefs.remove(_kNickname);
    } else {
      await _prefs.setString(_kNickname, clean);
    }
  }

  Future<ChatProfile?> signInWithGoogleAndroid() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(serverClientId: _serverClientId);
      _googleInitialized = true;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final name = (account.displayName ?? '').trim();
    final email = account.email.trim();
    final photo = (account.photoUrl ?? '').trim();

    if (name.isNotEmpty) {
      await _prefs.setString(_kNickname, name);
    }
    if (email.isNotEmpty) {
      await _prefs.setString(_kEmail, email);
    }
    if (photo.isNotEmpty) {
      await _prefs.setString(_kPhoto, photo);
    }
    return readProfile();
  }

  Future<ChatProfile> signOutGoogleAndroid() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _prefs.remove(_kEmail);
    await _prefs.remove(_kPhoto);
    return readProfile();
  }

  Future<List<ChatMessage>> fetchMessages({
    String? roomId,
    int limit = 80,
  }) async {
    final hasRoom = roomId != null && roomId.isNotEmpty;
    if (hasRoom && !_useClientRoomFilter) {
      try {
        return await _getMessages({
          'orderBy': '"train_id"',
          'equalTo': '"$roomId"',
          'limitToLast': '$limit',
        });
      } on IrailHttpException catch (e) {
        if (e.statusCode != 400) rethrow;
        // Firebase RTDB returns 400 when `.indexOn: "train_id"` is missing.
        _useClientRoomFilter = true;
      }
    }

    final fetchLimit = hasRoom ? (limit < 300 ? 300 : limit) : limit;
    final items = await _getMessages({
      'orderBy': r'"$key"',
      'limitToLast': '$fetchLimit',
    });
    if (!hasRoom) return items;

    final cleanRoom = roomId.replaceFirst('BE.NMBS.', '');
    final filtered = items
        .where((m) => _matchesRoom(m, cleanRoom))
        .toList();
    if (filtered.length > limit) {
      return filtered.sublist(filtered.length - limit);
    }
    return filtered;
  }

  /// Matches [m] against [targetRoom], also matching legacy messages that stored
  /// only the train digits (e.g. `2916` for `IC2916`) or included spaces (`IC 2916`).
  static bool _matchesRoom(ChatMessage m, String targetRoom) {
    final msgRoom = m.cleanRoomId.trim();
    if (msgRoom == targetRoom) return true;
    if (targetRoom.startsWith(ChatMessage.stationPrefix) ||
        msgRoom.startsWith(ChatMessage.stationPrefix)) {
      return false;
    }
    final normMsg = msgRoom.replaceAll(' ', '').toUpperCase();
    final normTarget = targetRoom.replaceAll(' ', '').toUpperCase();
    if (normMsg == normTarget) return true;

    final targetDigits = RegExp(r'(\d+)$').firstMatch(normTarget)?.group(1);
    final msgDigits = RegExp(r'^(\d+)$').firstMatch(normMsg)?.group(1);
    if (targetDigits != null && msgDigits == targetDigits) return true;

    final targetIsDigits = RegExp(r'^\d+$').hasMatch(normTarget);
    final msgTrailingDigits = RegExp(r'(\d+)$').firstMatch(normMsg)?.group(1);
    if (targetIsDigits && msgTrailingDigits == normTarget) return true;

    return false;
  }

  Future<List<ChatMessage>> _getMessages(Map<String, String> query) async {
    final uri = _baseUri.replace(path: '/chat.json', queryParameters: query);
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw IrailHttpException(
          response.statusCode,
          'Chat error (${response.statusCode})',
        );
      }
      final body = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(body);
      if (decoded == null) return const [];
      if (decoded is! Map) return const [];

      final items = <ChatMessage>[];
      decoded.forEach((key, value) {
        if (value is Map) {
          items.add(
            ChatMessage.fromJson(
              key.toString(),
              value.cast<String, dynamic>(),
            ),
          );
        }
      });
      items.sort((a, b) => a.id.compareTo(b.id));
      return items;
    } on IrailException {
      rethrow;
    } catch (e) {
      throw IrailNetworkException(e.toString());
    }
  }

  Future<void> sendMessage({
    required String userName,
    required String message,
    String? roomId,
    String picUrl = '',
    String userId = '',
  }) async {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final formattedDate =
        '${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';

    final payload = ChatMessage(
      id: '',
      userName: userName.trim().isEmpty ? 'Anonymous' : userName.trim(),
      userMessage: message.trim(),
      entryDate: formattedDate,
      trainId: roomId ?? '',
      picUrl: picUrl,
      userId: userId,
    ).toJson();

    final uri = _baseUri.replace(path: '/chat.json');
    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw IrailHttpException(
          response.statusCode,
          'Failed to send (${response.statusCode})',
        );
      }
    } on IrailException {
      rethrow;
    } catch (e) {
      throw IrailNetworkException(e.toString());
    }
  }
}
