import 'package:intl/intl.dart';

import 'json_utils.dart';

/// A message in the BeTrains community chat (Android: `bo.Message`).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.userName,
    required this.userMessage,
    required this.entryDate,
    this.trainId = '',
    this.picUrl = '',
    this.userId = '',
    this.donator = false,
    this.beta = false,
  });

  final String id;
  final String userName;
  final String userMessage;
  final String entryDate;
  final String trainId;
  final String picUrl;
  final String userId;
  final bool donator;
  final bool beta;

  static const stationPrefix = 'station:';

  bool get isStationRoom => trainId.startsWith(stationPrefix);

  String get cleanRoomId => trainId.replaceFirst('BE.NMBS.', '');

  String get shortTime {
    final idx = entryDate.lastIndexOf(':');
    if (idx > 10) return entryDate.substring(11, idx);
    return entryDate;
  }

  /// Returns `HH:mm` for today's messages, `dd MMM · HH:mm` for other days
  /// of the current year, or `dd MMM yyyy · HH:mm` for previous years.
  String displayTimestamp({DateTime? now, String? locale}) {
    final dt = DateTime.tryParse(entryDate.trim().replaceFirst(' ', 'T'));
    if (dt == null) return shortTime;
    final ref = now ?? DateTime.now();
    if (dt.year == ref.year && dt.month == ref.month && dt.day == ref.day) {
      return shortTime;
    }
    final pattern = dt.year == ref.year ? 'dd MMM' : 'dd MMM yyyy';
    String dateLabel;
    try {
      dateLabel = DateFormat(pattern, locale).format(dt);
    } catch (_) {
      dateLabel = DateFormat(pattern).format(dt);
    }
    return shortTime.isEmpty ? dateLabel : '$dateLabel · $shortTime';
  }

  /// Extracts the first `.gif` URL from [userMessage] if any (Android parity).
  String? get gifUrl {
    final match = RegExp(
      r'https?://\S+\.gif(?:\?\S*)?',
      caseSensitive: false,
    ).firstMatch(userMessage);
    return match?.group(0);
  }

  String get textWithoutGif {
    final g = gifUrl;
    if (g == null) return userMessage;
    return userMessage.replaceFirst(g, '').trim();
  }

  factory ChatMessage.fromJson(String id, JsonMap json) => ChatMessage(
    id: id,
    userName: parseString(json['user_name']) ?? 'Anonymous',
    userMessage: parseString(json['user_message']) ?? '',
    entryDate: parseString(json['entry_date']) ?? '',
    trainId: (parseString(json['train_id']) ?? '').replaceFirst('BE.NMBS.', ''),
    picUrl: parseString(json['pic_url']) ?? '',
    userId: parseString(json['user_id']) ?? '',
    donator: parseBool(json['donator']),
    beta: parseBool(json['beta']),
  );

  Map<String, dynamic> toJson() => {
    'user_name': userName,
    'user_message': userMessage,
    'entry_date': entryDate,
    'train_id': trainId,
    'pic_url': picUrl,
    'user_id': userId,
    'donator': donator,
    'beta': beta,
  };
}
