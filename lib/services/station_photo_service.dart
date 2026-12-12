import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum StationPhotoStatus { none, pending, trusted }

class StationPhotoState {
  const StationPhotoState({
    required this.status,
    this.url,
    this.displayUrl,
    this.votes = 0,
    this.reports = 0,
    this.hasVoted = false,
  });

  static const none = StationPhotoState(status: StationPhotoStatus.none);
  static const requiredVotes = 3;

  final StationPhotoStatus status;
  final String? url;
  final String? displayUrl;
  final int votes;
  final int reports;
  final bool hasVoted;

  bool get hasAny => status != StationPhotoStatus.none && displayUrl != null;
  bool get isPending => status == StationPhotoStatus.pending;
}

/// Manages station photos on Cloudinary (`dywgd02hq`) and community votes
/// in Firebase Realtime Database (`/station_photos`).
class StationPhotoService {
  StationPhotoService({
    http.Client? client,
    SharedPreferencesAsync? prefs,
    String firebaseBaseUrl = _defaultFirebaseBase,
  }) : _client = client ?? http.Client(),
       _prefs = prefs ?? SharedPreferencesAsync(),
       _firebaseBase = Uri.parse(firebaseBaseUrl);

  static const cloudName = 'dywgd02hq';
  static const uploadPreset = 'BeTrains';
  static const _defaultFirebaseBase =
      'https://api-project-88757012213.firebaseio.com';

  final http.Client _client;
  final SharedPreferencesAsync _prefs;
  final Uri _firebaseBase;

  static String cleanStationId(String stationId) =>
      stationId.replaceFirst('BE.NMBS.', '').trim();

  static String trustedUrl(String shortId) =>
      'https://res.cloudinary.com/$cloudName/image/upload/$shortId.jpg';

  static String blurredUrl(String secureUrl) {
    const marker = '/image/upload/';
    final idx = secureUrl.indexOf(marker);
    if (idx == -1) return secureUrl;
    return '${secureUrl.substring(0, idx + marker.length)}e_blur:1200/${secureUrl.substring(idx + marker.length)}';
  }

  String _votePrefKey(String shortId, String url) =>
      'station_photo_vote_${shortId}_${url.hashCode}';

  Future<StationPhotoState> resolve(String stationId) async {
    final shortId = cleanStationId(stationId);
    if (shortId.isEmpty) return StationPhotoState.none;

    // 1. Check trusted root asset on Cloudinary.
    final rootUrl = trustedUrl(shortId);
    try {
      final head = await _client
          .head(Uri.parse(rootUrl))
          .timeout(const Duration(seconds: 5));
      if (head.statusCode == 200) {
        return StationPhotoState(
          status: StationPhotoStatus.trusted,
          url: rootUrl,
          displayUrl: rootUrl,
        );
      }
    } catch (_) {}

    // 2. Fall back to community-submitted photo in Firebase RTDB.
    try {
      final rtdbUri = _firebaseBase.replace(
        path: '/station_photos/$shortId.json',
      );
      final res = await _client.get(rtdbUri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return StationPhotoState.none;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map) return StationPhotoState.none;

      final url = (decoded['url'] ?? '').toString().trim();
      final votes = _toInt(decoded['votes']);
      final reports = _toInt(decoded['reports']);
      if (url.isEmpty || reports >= StationPhotoState.requiredVotes) {
        return StationPhotoState.none;
      }

      final voted = await _prefs.getBool(_votePrefKey(shortId, url)) ?? false;
      if (votes >= StationPhotoState.requiredVotes) {
        return StationPhotoState(
          status: StationPhotoStatus.trusted,
          url: url,
          displayUrl: url,
          votes: votes,
          reports: reports,
          hasVoted: voted,
        );
      }
      return StationPhotoState(
        status: StationPhotoStatus.pending,
        url: url,
        displayUrl: blurredUrl(url),
        votes: votes,
        reports: reports,
        hasVoted: voted,
      );
    } catch (_) {
      return StationPhotoState.none;
    }
  }

  Future<StationPhotoState> uploadPending({
    required String stationId,
    required Uint8List bytes,
    required String filename,
  }) async {
    final shortId = cleanStationId(stationId);
    if (shortId.isEmpty) {
      throw StateError('Missing station id');
    }

    final uploadUri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );
    final req = http.MultipartRequest('POST', uploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['public_id'] = shortId
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final streamed = await _client.send(req).timeout(const Duration(seconds: 30));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw StateError('Cloudinary upload failed (${streamed.statusCode})');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map || decoded['secure_url'] == null) {
      throw StateError('Invalid Cloudinary response');
    }
    final secureUrl = decoded['secure_url'].toString();

    final rtdbUri = _firebaseBase.replace(
      path: '/station_photos/$shortId.json',
    );
    final putRes = await _client
        .put(
          rtdbUri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'url': secureUrl,
            'votes': 0,
            'reports': 0,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (putRes.statusCode < 200 || putRes.statusCode >= 300) {
      throw StateError('Firebase save failed (${putRes.statusCode})');
    }

    // Uploader cannot vote on their own submission.
    await _prefs.setBool(_votePrefKey(shortId, secureUrl), true);

    return StationPhotoState(
      status: StationPhotoStatus.pending,
      url: secureUrl,
      displayUrl: blurredUrl(secureUrl),
      votes: 0,
      reports: 0,
      hasVoted: true,
    );
  }

  Future<StationPhotoState> vote({
    required String stationId,
    required StationPhotoState current,
    required bool approve,
  }) async {
    final shortId = cleanStationId(stationId);
    final url = current.url;
    if (shortId.isEmpty || url == null || url.isEmpty) return current;

    final rtdbUri = _firebaseBase.replace(
      path: '/station_photos/$shortId.json',
    );

    final getRes = await _client.get(rtdbUri).timeout(const Duration(seconds: 6));
    var votes = current.votes;
    var reports = current.reports;
    if (getRes.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(getRes.bodyBytes));
      if (decoded is Map) {
        votes = _toInt(decoded['votes']);
        reports = _toInt(decoded['reports']);
      }
    }

    if (approve) {
      votes += 1;
    } else {
      reports += 1;
    }

    if (reports >= StationPhotoState.requiredVotes) {
      await _client.delete(rtdbUri).timeout(const Duration(seconds: 6));
      await _prefs.setBool(_votePrefKey(shortId, url), true);
      return StationPhotoState.none;
    }

    await _client
        .patch(
          rtdbUri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'votes': votes, 'reports': reports}),
        )
        .timeout(const Duration(seconds: 6));

    await _prefs.setBool(_votePrefKey(shortId, url), true);

    if (votes >= StationPhotoState.requiredVotes) {
      return StationPhotoState(
        status: StationPhotoStatus.trusted,
        url: url,
        displayUrl: url,
        votes: votes,
        reports: reports,
        hasVoted: true,
      );
    }

    return StationPhotoState(
      status: StationPhotoStatus.pending,
      url: url,
      displayUrl: blurredUrl(url),
      votes: votes,
      reports: reports,
      hasVoted: true,
    );
  }

  static int _toInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
