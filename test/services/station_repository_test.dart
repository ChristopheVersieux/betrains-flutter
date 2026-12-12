import 'package:betrains/models/station.dart';
import 'package:betrains/services/irail_language.dart';
import 'package:betrains/services/station_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final repo = StationRepository(bundle: DiskAssetBundle());

  test('normalize removes accents, case and punctuation', () {
    expect(StationSearch.normalize('Liège-Guillemins'), 'liege guillemins');
    expect(StationSearch.normalize("'s Gravenbrakel"), 's gravenbrakel');
    expect(StationSearch.normalize('  Bruxelles   Midi '), 'bruxelles midi');
  });

  test('loads 647 stations per language, sorted by display name', () async {
    final fr = await repo.load(IrailLanguage.fr);
    final nl = await repo.load(IrailLanguage.nl);
    expect(fr, hasLength(647));
    expect(nl, hasLength(647));
    final names = fr.map((s) => StationSearch.normalize(s.name)).toList();
    expect(names, [...names]..sort());
    expect(
      identical(fr, await repo.load(IrailLanguage.fr)),
      isTrue,
      reason: 'cached',
    );
  });

  test('display names follow the Android rules', () async {
    final fr = await repo.load(IrailLanguage.fr);
    final gent = fr.firstWhere((s) => s.id == 'BE.NMBS.008892007');
    expect(
      StationRepository.displayName(gent, IrailLanguage.fr),
      'Gand-Saint-Pierre',
    );
    expect(
      StationRepository.displayName(gent, IrailLanguage.en),
      'Gent-Sint-Pieters',
    );
    final nl = await repo.load(IrailLanguage.nl);
    final mons = nl.firstWhere((s) => s.id == 'BE.NMBS.008881000');
    expect(StationRepository.displayName(mons, IrailLanguage.nl), 'Bergen');
  });

  group('search', () {
    late List<Station> fr;
    setUpAll(() async => fr = await repo.load(IrailLanguage.fr));
    List<String> search(String q) => StationSearch.filter(
      fr,
      q,
      nameOf: (s) => s.name,
    ).map((s) => s.name).toList();

    test('empty query returns everything', () {
      expect(search(''), hasLength(647));
    });

    test('is accent-insensitive', () {
      expect(search('liege'), contains('Liège-Guillemins'));
    });

    test('ranks prefix matches first', () {
      expect(search('mons').first, 'Mons');
      expect(search('bruxelles m').first, 'Bruxelles-Midi');
    });

    test('matches word starts in any order', () {
      expect(search('midi brux'), contains('Bruxelles-Midi'));
    });

    test('also searches the standard (other language) name', () {
      expect(search('gent sint'), contains('Gand-Saint-Pierre'));
    });

    test('returns nothing for gibberish', () {
      expect(search('zzzqqq'), isEmpty);
    });
  });
}
