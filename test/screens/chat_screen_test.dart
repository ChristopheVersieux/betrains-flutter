import 'dart:convert';

import 'package:betrains/l10n/app_localizations.dart';
import 'package:betrains/screens/chat/chat_screen.dart';
import 'package:betrains/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets(
    'chat alternates bubble side on speaker change and highlights my messages',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();

      // Messages in chronological order (oldest first; ChatScreen renders newest at top).
      final payload = jsonEncode({
        'm1': {
          'user_name': 'Alice',
          'user_id': 'alice@example.com',
          'user_message': 'First from Alice',
          'entry_date': '2026-12-13 09:00:00',
        },
        'm2': {
          'user_name': 'Bob',
          'user_id': 'bob@example.com',
          'user_message': 'Reply from Bob',
          'entry_date': '2026-12-13 09:01:00',
        },
        'm3': {
          'user_name': 'Me',
          'user_id': 'me@example.com',
          'user_message': 'My message 1',
          'entry_date': '2026-12-13 09:02:00',
        },
        'm4': {
          'user_name': 'Me',
          'user_id': 'me@example.com',
          'user_message': 'My message 2',
          'entry_date': '2026-12-13 09:03:00',
        },
      });

      final service = ChatService(
        client: MockClient((_) async => http.Response(payload, 200)),
      );
      await service.writeNickname('Me');

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fr'),
          home: ChatScreen(service: service),
        ),
      );
      await tester.pumpAndSettle();

      Align alignForText(String text) => tester.widget<Align>(
        find.ancestor(of: find.text(text), matching: find.byType(Align)).first,
      );

      Material bubbleMaterialForText(String text) => tester.widget<Material>(
        find.ancestor(of: find.text(text), matching: find.byType(Material)).first,
      );

      final scheme = Theme.of(
        tester.element(find.byType(ChatScreen)),
      ).colorScheme;

      // Top-to-bottom order: m4 (Me), m3 (Me), m2 (Bob), m1 (Alice)
      // m4 (Me) starts on the right; m3 (Me) stays on the right;
      // m2 (Bob) flips to left; m1 (Alice) flips to right.
      expect(alignForText('My message 2').alignment, Alignment.centerRight);
      expect(alignForText('My message 1').alignment, Alignment.centerRight);
      expect(alignForText('Reply from Bob').alignment, Alignment.centerLeft);
      expect(alignForText('First from Alice').alignment, Alignment.centerRight);

      // My messages use primaryContainer; other speakers use surfaceContainer.
      expect(bubbleMaterialForText('My message 2').color, scheme.primaryContainer);
      expect(bubbleMaterialForText('My message 1').color, scheme.primaryContainer);
      expect(bubbleMaterialForText('Reply from Bob').color, scheme.surfaceContainer);
      expect(
        bubbleMaterialForText('First from Alice').color,
        scheme.surfaceContainer,
      );
    },
  );
}
