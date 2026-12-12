import 'dart:convert';
import 'dart:io';

import 'package:betrains/models/json_utils.dart';
import 'package:flutter/services.dart';

/// Real iRail responses captured on 2026-12-12 (see test/fixtures/README.md).
String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

JsonMap fixtureJson(String name) =>
    (jsonDecode(fixture(name)) as Map).cast<String, dynamic>();

/// Serves files from the project directory, like the app's asset bundle.
class DiskAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }

  /// Synchronous read: the default implementation decodes large files in an
  /// isolate, which never completes inside widget tests' fake async zone.
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
}

/// A synthetic `/connections/` response covering what the captured fixtures
/// do not: shared and own alerts, a cancellation, a changed platform, a
/// walking leg and a tight transfer.
JsonMap syntheticConnections() => {
  'version': '1.4',
  'timestamp': '1797071356',
  'connection': [
    {
      'id': '0',
      'duration': '3600',
      'departure': {
        'station': 'Mons',
        'time': '1797072000',
        'delay': '300',
        'platform': '3',
        'platforminfo': {'name': '3', 'normal': '0'},
        'vehicle': 'BE.NMBS.IC2310',
        'canceled': '0',
        'occupancy': {'name': 'high'},
      },
      'arrival': {
        'station': 'Tournai',
        'time': '1797075600',
        'delay': '0',
        'platform': '?',
        'vehicle': 'BE.NMBS.L555',
        'canceled': '0',
      },
      'vias': {
        'number': '1',
        'via': [
          {
            'station': 'Ath',
            'arrival': {
              'station': 'Ath',
              'time': '1797073200',
              'delay': '300',
              'vehicle': 'BE.NMBS.IC2310',
            },
            'departure': {
              'station': 'Ath',
              'time': '1797073380',
              'delay': '0',
              'vehicle': 'BE.NMBS.L555',
              'walking': '0',
            },
            'timebetween': '180',
            'vehicle': 'BE.NMBS.L555',
          },
        ],
      },
      'alerts': {
        'number': '2',
        'alert': [
          {
            'header': 'Grève',
            'description': 'Service <b>réduit</b><br/>toute la journée',
          },
          {'header': 'Travaux à Ath', 'description': 'Quai 2 fermé'},
        ],
      },
    },
    {
      'id': '1',
      'duration': '2580',
      'departure': {
        'station': 'Mons',
        'time': '1797075600',
        'delay': '0',
        'platform': '4',
        'platforminfo': {'name': '4', 'normal': '1'},
        'vehicle': 'BE.NMBS.IC3832',
        'canceled': '1',
      },
      'arrival': {
        'station': 'Tournai',
        'time': '1797078180',
        'delay': '0',
        'vehicle': 'BE.NMBS.IC3832',
        'canceled': '1',
      },
      // A single alert sent as an object rather than a list.
      'alerts': {
        'number': '1',
        'alert': {'header': 'Grève', 'description': 'Service réduit'},
      },
    },
  ],
};
