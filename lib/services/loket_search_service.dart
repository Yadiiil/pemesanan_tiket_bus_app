import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';

class LoketSearchService {
  LoketSearchService._();
  static final LoketSearchService instance = LoketSearchService._();

  static const List<String> indonesianProvinces = [
    'Semua Provinsi',
    'Aceh',
    'Sumatera Utara',
    'Sumatera Barat',
    'Riau',
    'Kepulauan Riau',
    'Jambi',
    'Sumatera Selatan',
    'Kepulauan Bangka Belitung',
    'Bengkulu',
    'Lampung',
    'DKI Jakarta',
    'Jawa Barat',
    'Banten',
    'Jawa Tengah',
    'DI Yogyakarta',
    'Jawa Timur',
    'Bali',
    'Nusa Tenggara Barat',
    'Nusa Tenggara Timur',
    'Kalimantan Barat',
    'Kalimantan Tengah',
    'Kalimantan Selatan',
    'Kalimantan Timur',
    'Kalimantan Utara',
    'Sulawesi Utara',
    'Gorontalo',
    'Sulawesi Tengah',
    'Sulawesi Barat',
    'Sulawesi Selatan',
    'Sulawesi Tenggara',
    'Maluku',
    'Maluku Utara',
    'Papua',
    'Papua Barat',
    'Papua Selatan',
    'Papua Tengah',
    'Papua Pegunungan',
    'Papua Barat Daya',
  ];

  static const Map<String, List<String>> terminalsByProvince = {
    'DKI Jakarta': [
      'Terminal Kampung Rambutan',
      'Terminal Pulogebang',
      'Terminal Kalideres',
      'Terminal Tanjung Priok',
      'Loket Lebak Bulus',
    ],
    'Jawa Barat': [
      'Terminal Leuwi Panjang Bandung',
      'Terminal Cicaheum Bandung',
      'Loket Bogor',
      'Terminal Baranangsiang Bogor',
      'Loket Bekasi',
      'Terminal Bekasi',
      'Loket Depok',
      'Loket Cirebon',
      'Terminal Harjamukti Cirebon',
    ],
    'Banten': [
      'Loket Tangerang / BSD',
      'Terminal Poris Plawad Tangerang',
      'Terminal Pakupatan Serang',
      'Terminal Merak',
    ],
    'Jawa Tengah': [
      'Terminal Terboyo Semarang',
      'Terminal Mangkang Semarang',
      'Terminal Tirtonadi Solo',
      'Terminal Bulupitu Purwokerto',
      'Terminal Pekalongan',
    ],
    'DI Yogyakarta': [
      'Terminal Giwangan Jogja',
      'Terminal Jombor Jogja',
    ],
    'Jawa Timur': [
      'Terminal Purabaya Surabaya',
      'Terminal Osowilangun Surabaya',
      'Terminal Arjosari Malang',
      'Terminal Landungsari Malang',
      'Terminal Tawang Alun Jember',
      'Terminal Gayatri Tulungagung',
    ],
    'Sumatera Barat': [
      'Loket Padang / Bukittinggi (Sumatera)',
      'Terminal Anak Air Padang',
      'Terminal Aur Kuning Bukittinggi',
    ],
    'Sumatera Utara': [
      'Terminal Amplas Medan',
      'Terminal Pinang Baris Medan',
    ],
    'Sumatera Selatan': [
      'Terminal Alang-Alang Lebar Palembang',
      'Terminal Karya Jaya Palembang',
    ],
    'Lampung': [
      'Terminal Rajabasa Bandar Lampung',
    ],
    'Bali': [
      'Terminal Mengwi Badung',
      'Terminal Ubung Denpasar',
    ],
  };

  static const Map<String, String> _provinceAliases = {
    'jakarta': 'DKI Jakarta',
    'dki jakarta': 'DKI Jakarta',
    'jawa barat': 'Jawa Barat',
    'west java': 'Jawa Barat',
    'banten': 'Banten',
    'jawa tengah': 'Jawa Tengah',
    'central java': 'Jawa Tengah',
    'yogyakarta': 'DI Yogyakarta',
    'di yogyakarta': 'DI Yogyakarta',
    'jogja': 'DI Yogyakarta',
    'jawa timur': 'Jawa Timur',
    'east java': 'Jawa Timur',
    'sumatera barat': 'Sumatera Barat',
    'sumatra barat': 'Sumatera Barat',
    'west sumatra': 'Sumatera Barat',
    'sumatera utara': 'Sumatera Utara',
    'sumatra utara': 'Sumatera Utara',
    'north sumatra': 'Sumatera Utara',
    'sumatera selatan': 'Sumatera Selatan',
    'sumatra selatan': 'Sumatera Selatan',
    'south sumatra': 'Sumatera Selatan',
    'lampung': 'Lampung',
    'bali': 'Bali',
    'aceh': 'Aceh',
    'riau': 'Riau',
    'kepulauan riau': 'Kepulauan Riau',
    'jambi': 'Jambi',
    'bengkulu': 'Bengkulu',
  };

  String? detectProvinceForLoket(String loketName) {
    final lower = loketName.toLowerCase();
    for (final entry in terminalsByProvince.entries) {
      if (entry.value.any((t) => t.toLowerCase() == lower)) {
        return entry.key;
      }
    }
    for (final entry in _provinceAliases.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    if (lower.contains('rambutan') ||
        lower.contains('pulogebang') ||
        lower.contains('kalideres') ||
        lower.contains('priok') ||
        lower.contains('lebak bulus')) {
      return 'DKI Jakarta';
    }
    if (lower.contains('bandung') ||
        lower.contains('leuwi panjang') ||
        lower.contains('cicaheum') ||
        lower.contains('bogor') ||
        lower.contains('baranangsiang') ||
        lower.contains('bekasi') ||
        lower.contains('depok') ||
        lower.contains('cirebon')) {
      return 'Jawa Barat';
    }
    if (lower.contains('tangerang') ||
        lower.contains('bsd') ||
        lower.contains('serang') ||
        lower.contains('merak')) {
      return 'Banten';
    }
    if (lower.contains('semarang') ||
        lower.contains('terboyo') ||
        lower.contains('solo') ||
        lower.contains('tirtonadi') ||
        lower.contains('purwokerto')) {
      return 'Jawa Tengah';
    }
    if (lower.contains('jogja') ||
        lower.contains('giwangan') ||
        lower.contains('jombor')) {
      return 'DI Yogyakarta';
    }
    if (lower.contains('surabaya') ||
        lower.contains('purabaya') ||
        lower.contains('malang') ||
        lower.contains('arjosari')) {
      return 'Jawa Timur';
    }
    if (lower.contains('padang') ||
        lower.contains('bukittinggi') ||
        lower.contains('sumatra') ||
        lower.contains('sumatera')) {
      return 'Sumatera Barat';
    }
    return null;
  }

  Future<List<String>> searchLoket(
    String query, {
    String province = 'Semua Provinsi',
    List<String> fallbackLokets = const [],
  }) async {
    final trimmed = query.trim();
    final lowerQuery = trimmed.toLowerCase();
    final hasProvince =
        province.isNotEmpty && province != 'Semua Provinsi';

    final provincePresets = hasProvince
        ? (terminalsByProvince[province] ?? const <String>[])
        : <String>[];

    final matchingFallbacks = fallbackLokets.where((item) {
      final matchesProv = !hasProvince ||
          detectProvinceForLoket(item) == province ||
          item.toLowerCase().contains(province.toLowerCase());
      final matchesQ =
          trimmed.isEmpty || item.toLowerCase().contains(lowerQuery);
      return matchesProv && matchesQ;
    }).toList();

    final matchingPresets = provincePresets.where((item) {
      return trimmed.isEmpty || item.toLowerCase().contains(lowerQuery);
    }).toList();

    final localCombined = <String>{
      ...matchingPresets,
      ...matchingFallbacks,
    }.toList();

    if (!kIsWeb) return localCombined.take(10).toList();

    if (trimmed.isEmpty && !hasProvince) {
      return fallbackLokets.take(8).toList();
    }

    try {
      final searchTerms = trimmed.isNotEmpty
          ? (hasProvince ? '$trimmed $province Indonesia' : '$trimmed Indonesia')
          : 'terminal bus $province Indonesia';
      final encoded = Uri.encodeQueryComponent(searchTerms);
      final url =
          'https://photon.komoot.io/api/?q=$encoded&limit=10&lat=-2.5&lon=118.0';

      final promise = _jsFetch(url.toJS);
      final response = await promise.toDart.timeout(
        const Duration(seconds: 5),
      );

      final okVal = response.getProperty('ok'.toJS);
      if (okVal == null || !(okVal as JSBoolean).toDart) {
        return localCombined.take(10).toList();
      }

      final textPromise = response.callMethod<JSPromise<JSString>>('text'.toJS);
      final bodyStr =
          (await textPromise.toDart.timeout(const Duration(seconds: 5))).toDart;

      final decoded = jsonDecode(bodyStr);
      if (decoded is! Map<String, dynamic>) {
        return localCombined.take(10).toList();
      }

      final features = decoded['features'];
      if (features is! List) {
        return localCombined.take(10).toList();
      }

      final apiResults = <String>[];
      for (final f in features) {
        if (f is! Map<String, dynamic>) continue;
        final props = f['properties'];
        if (props is! Map<String, dynamic>) continue;

        final country = (props['country']?.toString() ?? '').toLowerCase();
        final countryCode =
            (props['countrycode']?.toString() ?? '').toLowerCase();
        if (country.isNotEmpty &&
            country != 'indonesia' &&
            countryCode != 'id') {
          continue;
        }

        final name = (props['name']?.toString() ?? '').trim();
        final city = (props['city']?.toString() ??
                props['county']?.toString() ??
                props['state']?.toString() ??
                '')
            .trim();
        final state = (props['state']?.toString() ?? '').trim();

        if (hasProvince) {
          final combinedState = '$city $state$name'.toLowerCase();
          final mappedProv = _provinceAliases.entries
              .where((e) => e.value == province)
              .map((e) => e.key)
              .toList();
          final matchesProv = combinedState.contains(province.toLowerCase()) ||
              mappedProv.any((alias) => combinedState.contains(alias));
          if (!matchesProv) continue;
        }

        String label = '';
        if (name.isNotEmpty &&
            city.isNotEmpty &&
            name.toLowerCase() != city.toLowerCase()) {
          label = '$name ($city)';
        } else if (name.isNotEmpty) {
          label = name;
        } else if (city.isNotEmpty) {
          label = city;
        }

        if (label.isNotEmpty && !apiResults.contains(label)) {
          apiResults.add(label);
        }
      }

      final merged = <String>{
        ...localCombined,
        ...apiResults,
      };
      return merged.take(10).toList();
    } catch (_) {
      return localCombined.take(10).toList();
    }
  }
}

@JS('fetch')
external JSPromise<JSResponse> _jsFetch(JSString input);

@JS()
extension type JSResponse(JSObject _) implements JSObject {}