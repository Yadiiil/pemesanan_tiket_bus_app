import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../db/database_helper.dart';
import '../../models/bus_class_model.dart';
import '../../models/user_model.dart';
import '../../services/loket_search_service.dart';
import '../auth/login_screen.dart';

class _AdminBlueBusBrandTitle extends StatelessWidget {
  final String title;
  const _AdminBlueBusBrandTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.directions_bus_rounded,
              color: Color(0xFF1D5FD6),
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  final UserModel user;
  const AdminHomeScreen({super.key, required this.user});

  static const List<String> allLoketOptions = [
    'Terminal Kampung Rambutan',
    'Terminal Pulogebang',
    'Terminal Kalideres',
    'Loket Bekasi',
    'Loket Depok',
    'Loket Bogor',
    'Loket Tangerang / BSD',
    'Terminal Leuwi Panjang Bandung',
    'Terminal Cicaheum Bandung',
    'Loket Cirebon',
    'Terminal Terboyo Semarang',
    'Terminal Tirtonadi Solo',
    'Terminal Giwangan Jogja',
    'Terminal Purabaya Surabaya',
    'Terminal Arjosari Malang',
    'Loket Padang / Bukittinggi (Sumatera)',
  ];

  static String seatModelByClass(String className) {
    switch (className) {
      case 'Sleeper Class':
        return '1-1 Private Capsule / Sleeper (20 Seat)';
      case 'Eksekutif':
        return '2-2 Jumbo + Legrest (32 Seat)';
      case 'Ekonomi AC':
        return '2-3 Standar (59 Seat)';
      case 'Bisnis':
      default:
        return '2-2 Standar Reclining (44 Seat)';
    }
  }

  static int defaultPriceByClass(String className) {
    switch (className) {
      case 'Ekonomi AC':
        return 85000;
      case 'Bisnis':
        return 125000;
      case 'Eksekutif':
        return 175000;
      case 'Sleeper Class':
        return 250000;
      default:
        return 125000;
    }
  }

  static List<String> facilitiesByClass(String className) {
    return const [
      'AC',
      'Toilet',
      'TV Tiap Bangku',
      'USB Charger',
      'Selimut & Bantal',
      'Snack',
      'Voucher Makan',
      'WiFi Gratis',
    ];
  }

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softBg = Color(0xFFF3F6FB);

  static const _classTemplates = [
    'Ekonomi AC',
    'Bisnis',
    'Eksekutif',
    'Sleeper Class',
  ];

  List<BusClassModel> _classes = [];
  List<String> _loketList = List<String>.from(AdminHomeScreen.allLoketOptions);
  bool _isLoading = true;
  late String _companyName;

  @override
  void initState() {
    super.initState();
    final rawPo = (widget.user.companyName ?? '').trim();
    _companyName = rawPo.isEmpty ? 'PO BlueBus Nusantara' : rawPo;
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoading = true);
    final all = await DatabaseHelper.instance.getAllBusClasses();
    if (!mounted) return;

    final loketSet = <String>{...AdminHomeScreen.allLoketOptions};
    for (final item in all) {
      final rawOutlets =
          item.outlets.trim().isNotEmpty ? item.outlets : item.route;
      for (final part in rawOutlets.split(',')) {
        final trimmed = part.trim();
        if (trimmed.isNotEmpty) loketSet.add(trimmed);
      }
    }

    final filtered = all.where((item) {
      final po = item.companyName.trim().isEmpty
          ? 'PO BlueBus Nusantara'
          : item.companyName.trim();
      return po.toLowerCase() == _companyName.toLowerCase();
    }).toList();

    setState(() {
      _loketList = loketSet.toList();
      _classes = filtered;
      _isLoading = false;
    });
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString().split('').reversed.join()}';
  }

  Future<String> _readSingleFileAsDataUrl(
      JSObject file, JSFunction readerCtor) {
    final completer = Completer<String>();
    final reader = readerCtor.callAsConstructor<JSObject>();

    final onload = ((JSAny? _) {
      try {
        final res = reader['result'];
        if (res != null && res.isA<JSString>()) {
          completer.complete((res as JSString).toDart);
          return;
        }
      } catch (_) {}
      completer.complete('');
    }).toJS;

    final onerror = ((JSAny? _) {
      if (!completer.isCompleted) completer.complete('');
    }).toJS;

    reader['onload'] = onload;
    reader['onerror'] = onerror;
    reader.callMethod<JSAny?>('readAsDataURL'.toJS, file);

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => '',
    );
  }

  Future<List<String>> _pickImagesFromDevice({int maxCount = 3}) async {
    if (!kIsWeb || maxCount <= 0) return [];
    try {
      final document = globalContext['document'] as JSObject;
      final input =
          document.callMethod<JSObject>('createElement'.toJS, 'input'.toJS);
      input['type'] = 'file'.toJS;
      input['accept'] = 'image/*'.toJS;
      input['multiple'] = 'true'.toJS;
      input.setProperty('multiple'.toJS, true.toJS);

      final completer = Completer<List<String>>();
      bool handled = false;

      final onchange = ((JSAny? _) {
        if (handled) return;
        handled = true;
        unawaited(() async {
          try {
            final files = input['files'];
            if (files == null || !files.isA<JSObject>()) {
              completer.complete([]);
              return;
            }
            final filesObj = files as JSObject;
            final lenVal = filesObj['length'];
            final length = (lenVal != null && lenVal.isA<JSNumber>())
                ? (lenVal as JSNumber).toDartInt
                : 0;
            if (length <= 0) {
              completer.complete([]);
              return;
            }

            final takeCount = length < maxCount ? length : maxCount;
            final readerCtor = globalContext['FileReader'] as JSFunction;
            final results = <String>[];

            for (int i = 0; i < takeCount; i++) {
              final file = filesObj.callMethod<JSObject>('item'.toJS, i.toJS);
              final dataUrl = await _readSingleFileAsDataUrl(file, readerCtor);
              if (dataUrl.isNotEmpty) {
                results.add(dataUrl);
              }
            }
            completer.complete(results);
          } catch (_) {
            completer.complete([]);
          }
        }());
      }).toJS;

      input['onchange'] = onchange;
      input.callMethod<JSAny?>('click'.toJS);

      return await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => [],
      );
    } catch (_) {
      return [];
    }
  }

  Future<void> _uploadCompanyPhoto() async {
    final picked = await _pickImagesFromDevice(maxCount: 1);
    if (!mounted) return;
    if (picked.isNotEmpty && picked.first.isNotEmpty) {
      DatabaseHelper.instance.saveCompanyPhoto(_companyName, picked.first);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Foto utama $_companyName berhasil disimpan.'),
        ),
      );
    }
  }

  String? _resolveUploadedPhoto(List<String> images) {
    for (final p in images) {
      final clean = p.trim();
      if (clean.startsWith('data:image')) return clean;
    }
    for (final p in images) {
      final clean = p.trim();
      if (clean.isNotEmpty && clean != 'assets/images/terminal.jpg') {
        return clean;
      }
    }
    return null;
  }

  Widget _renderImage(String? source, {double? width, double? height}) {
    if (source != null && source.startsWith('data:image')) {
      final commaIdx = source.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(source.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: BoxFit.cover,
          );
        } catch (_) {}
      }
    }
    if (source != null && source.startsWith('assets/')) {
      return Image.asset(
        source,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    }
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFEAF1FB),
      alignment: Alignment.center,
      child: const Icon(
        Icons.directions_bus_rounded,
        color: _primaryBlue,
        size: 32,
      ),
    );
  }

  Future<void> _openClassFormDialog({BusClassModel? existing}) async {
    final existingClass = existing?.className ?? _classTemplates.first;
    String selectedClass = _classTemplates.contains(existingClass)
        ? existingClass
        : _classTemplates.first;

    bool priceEditedManually = existing != null;

    final unitController = TextEditingController(
      text: existing != null ? existing.unitCount.toString() : '10',
    );
    final priceController = TextEditingController(
      text: existing != null
          ? existing.price.toString()
          : AdminHomeScreen.defaultPriceByClass(selectedClass).toString(),
    );
    final newFacilityController = TextEditingController();
    final loketSearchController = TextEditingController();

    final facilityOptions = <String>{
      ...AdminHomeScreen.facilitiesByClass(selectedClass),
      if (existing != null)
        ...existing.facilities
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
    }.toList();

    final selectedFacilities = <String>{
      if (existing == null)
        ...AdminHomeScreen.facilitiesByClass(selectedClass)
      else
        ...existing.facilities
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
    };

    final localLoketOptions = <String>{..._loketList}.toList();
    String selectedProvince = 'Semua Provinsi';
    String activeProvinceFilter = 'Semua Provinsi';
    List<String> apiSuggestions = [];
    bool isSearchingApi = false;
    Timer? debounceTimer;

    final rawOutlets = existing == null
        ? ''
        : (existing.outlets.trim().isNotEmpty
            ? existing.outlets
            : existing.route);
    final initialOutlets = existing == null
        ? {
            'Terminal Kampung Rambutan',
            'Terminal Leuwi Panjang Bandung',
          }
        : rawOutlets
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
    final selectedOutlets = <String>{...initialOutlets};

    final photos = <String>[
      if (existing != null) ...existing.images.take(3),
    ];

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final autoSeat = AdminHomeScreen.seatModelByClass(selectedClass);

          void addCustomFacility() {
            final text = newFacilityController.text.trim();
            if (text.isEmpty) return;
            setDialogState(() {
              if (!facilityOptions.contains(text)) {
                facilityOptions.add(text);
              }
              selectedFacilities.add(text);
              newFacilityController.clear();
            });
          }

          void addLoketLabel(String label) {
            final clean = label.trim();
            if (clean.isEmpty) return;
            setDialogState(() {
              if (!localLoketOptions.contains(clean)) {
                localLoketOptions.add(clean);
              }
              selectedOutlets.add(clean);
            });
          }

          Future<void> runLoketSearch({
            required String query,
            required String province,
          }) async {
            setDialogState(() => isSearchingApi = true);
            final res = await LoketSearchService.instance.searchLoket(
              query,
              province: province,
              fallbackLokets: localLoketOptions,
            );
            if (!ctx.mounted) return;
            setDialogState(() {
              for (final item in res) {
                if (!localLoketOptions.contains(item)) {
                  localLoketOptions.add(item);
                }
              }
              apiSuggestions = res;
              isSearchingApi = false;
            });
          }

          void onLoketQueryChanged(String q) {
            debounceTimer?.cancel();
            if (q.trim().isEmpty && activeProvinceFilter == 'Semua Provinsi') {
              setDialogState(() {
                apiSuggestions = [];
                isSearchingApi = false;
              });
              return;
            }
            debounceTimer = Timer(const Duration(milliseconds: 280), () {
              runLoketSearch(
                query: q,
                province: activeProvinceFilter,
              );
            });
          }

          final visibleChipLokets = localLoketOptions.where((loket) {
            if (activeProvinceFilter == 'Semua Provinsi') return true;
            final prov =
                LoketSearchService.instance.detectProvinceForLoket(loket);
            return prov == activeProvinceFilter ||
                loket
                    .toLowerCase()
                    .contains(activeProvinceFilter.toLowerCase());
          }).toList();

          return Dialog(
            backgroundColor: Colors.white,
            alignment: Alignment.center,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620, maxHeight: 750),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      existing == null
                          ? 'Tambah Tipe Kelas & Armada Bus'
                          : 'Edit Tipe Kelas & Armada • ${existing.className}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _darkBlue,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Atur golongan kelas, konfigurasi seat, fasilitas, loket keberangkatan/tujuan, harga otomatis, dan maksimal 3 foto interior.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(top: 8, bottom: 12),
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: selectedClass,
                            decoration: const InputDecoration(
                              labelText: 'Golongan Kelas Armada',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                            ),
                            items: _classTemplates
                                .map((t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(t),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setDialogState(() {
                                  selectedClass = v;
                                  if (!priceEditedManually) {
                                    priceController.text =
                                        AdminHomeScreen.defaultPriceByClass(v)
                                            .toString();
                                  }
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _softBg,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFDCE5F4)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Informasi Konfigurasi Seat & Pasaran Kelas',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Seat / Bangku: $autoSeat',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _darkBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Harga pasaran otomatis $selectedClass: ${_formatRupiah(AdminHomeScreen.defaultPriceByClass(selectedClass))}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _primaryBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: unitController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Jumlah Unit Armada',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: priceController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (_) => priceEditedManually = true,
                                  decoration: const InputDecoration(
                                    labelText: 'Harga Tiket (Rp)',
                                    helperText: 'Otomatis sesuai kelas',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Fasilitas yang Tersedia di Kelas Ini',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pilih fasilitas yang ada atau ketik fasilitas baru lalu tekan Tambah Fitur.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: facilityOptions.map((fac) {
                              final checked = selectedFacilities.contains(fac);
                              return FilterChip(
                                label: Text(
                                  fac,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                selected: checked,
                                onSelected: (val) {
                                  setDialogState(() {
                                    if (val) {
                                      selectedFacilities.add(fac);
                                    } else {
                                      selectedFacilities.remove(fac);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: newFacilityController,
                                  onSubmitted: (_) => addCustomFacility(),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Tambah fitur lain (misal: Legrest, Dispenser, Selimut Tebal)',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: addCustomFacility,
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Tambah Fitur'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Loket / Terminal Keberangkatan & Tujuan',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Cari nama terminal/loket/daerah atau pilih Provinsi lalu klik OK untuk memunculkan terminal & loket di provinsi tersebut.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedProvince,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Provinsi Indonesia',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: LoketSearchService
                                      .indonesianProvinces
                                      .map((prov) => DropdownMenuItem(
                                            value: prov,
                                            child: Text(
                                              prov,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setDialogState(() => selectedProvince = v);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () {
                                  setDialogState(() {
                                    activeProvinceFilter = selectedProvince;
                                  });
                                  unawaited(runLoketSearch(
                                    query: loketSearchController.text,
                                    province: selectedProvince,
                                  ));
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: loketSearchController,
                                  onChanged: onLoketQueryChanged,
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 18),
                                    suffixIcon: isSearchingApi
                                        ? const Padding(
                                            padding: EdgeInsets.all(10),
                                            child: SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            ),
                                          )
                                        : null,
                                    hintText:
                                        'Cari terminal / loket / daerah (misal: Baranangsiang, Tirtonadi, Bogor)',
                                    isDense: true,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () {
                                  addLoketLabel(loketSearchController.text);
                                  loketSearchController.clear();
                                  setDialogState(() => apiSuggestions = []);
                                },
                                icon: const Icon(
                                    Icons.add_location_alt_outlined,
                                    size: 16),
                                label: const Text('Tambah'),
                              ),
                            ],
                          ),
                          if (apiSuggestions.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _softBg,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFFDCE5F4)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeProvinceFilter == 'Semua Provinsi'
                                        ? 'Terminal / Loket / Daerah Ditemukan (Klik untuk tambah):'
                                        : 'Terminal & Loket di $activeProvinceFilter (Klik untuk tambah):',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _darkBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: apiSuggestions.map((sug) {
                                      return ActionChip(
                                        avatar: const Icon(Icons.add, size: 15),
                                        label: Text(
                                          sug,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        onPressed: () => addLoketLabel(sug),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: visibleChipLokets.map((loket) {
                              final checked = selectedOutlets.contains(loket);
                              return FilterChip(
                                label: Text(
                                  loket,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                selected: checked,
                                onSelected: (val) {
                                  setDialogState(() {
                                    if (val) {
                                      selectedOutlets.add(loket);
                                    } else {
                                      selectedOutlets.remove(loket);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Foto Interior Armada (${photos.length}/3 Maksimal)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: _darkBlue,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Bisa blok / pilih sekaligus beberapa foto interior (maks. 3 foto).',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (photos.length < 3) ...[
                                const SizedBox(width: 10),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final pickedList =
                                        await _pickImagesFromDevice(
                                      maxCount: 3 - photos.length,
                                    );
                                    if (pickedList.isNotEmpty) {
                                      setDialogState(() {
                                        for (final img in pickedList) {
                                          if (photos.length < 3) {
                                            photos.add(img);
                                          }
                                        }
                                      });
                                    }
                                  },
                                  icon: const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 16),
                                  label: const Text('Pilih Foto'),
                                ),
                              ],
                            ],
                          ),
                          if (photos.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: List.generate(photos.length, (i) {
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: _renderImage(
                                        photos[i],
                                        width: 104,
                                        height: 74,
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: InkWell(
                                        onTap: () => setDialogState(
                                            () => photos.removeAt(i)),
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          padding: const EdgeInsets.all(2),
                                          child: const Icon(
                                            Icons.close,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final units =
                                int.tryParse(unitController.text.trim()) ?? 1;
                            final price =
                                int.tryParse(priceController.text.trim()) ?? 0;
                            if (units < 1 || price <= 0) return;

                            final outletsStr = selectedOutlets.join(', ');
                            final facilitiesStr = selectedFacilities.join(', ');

                            final model = BusClassModel(
                              id: existing?.id,
                              companyName: _companyName,
                              className: selectedClass,
                              seatModel: autoSeat,
                              unitCount: units,
                              price: price,
                              facilities: facilitiesStr,
                              route: outletsStr,
                              outlets: outletsStr,
                              images: photos.take(3).toList(),
                            );

                            if (existing == null) {
                              await DatabaseHelper.instance
                                  .insertBusClass(model);
                            } else {
                              await DatabaseHelper.instance
                                  .updateBusClass(model);
                            }

                            if (ctx.mounted) Navigator.pop(ctx, true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryBlue,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Simpan Kelas'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    debounceTimer?.cancel();
    unitController.dispose();
    priceController.dispose();
    newFacilityController.dispose();
    loketSearchController.dispose();

    if (saved == true && mounted) {
      await _loadClasses();
    }
  }

  Future<void> _deleteClass(BusClassModel item) async {
    if (item.id == null) return;
    await DatabaseHelper.instance.deleteBusClass(item.id!);
    if (mounted) {
      await _loadClasses();
    }
  }

  void _openClassDetail(BusClassModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _BusClassDetailScreen(
          busClass: item,
          formatRupiah: _formatRupiah,
          renderImage: _renderImage,
          onEdit: () async {
            Navigator.pop(context);
            await _openClassFormDialog(existing: item);
          },
          onDelete: () async {
            Navigator.pop(context);
            await _deleteClass(item);
          },
        ),
      ),
    );
  }

  Widget _buildCenterAddClassBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE5F4)),
      ),
      child: Column(
        children: [
          const Text(
            'Tambahkan kelas yang diinginkan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _darkBlue,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Atur kelas armada, jumlah unit, fasilitas, loket, dan foto interior untuk ditampilkan ke penumpang.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => _openClassFormDialog(),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: const Text('Tambah Kelas'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalUnits =
        _classes.fold<int>(0, (sum, item) => sum + item.unitCount);
    final poPhoto = DatabaseHelper.instance.getCompanyPhoto(_companyName);

    return Scaffold(
      backgroundColor: _softBg,
      appBar: AppBar(
        centerTitle: false,
        title: _AdminBlueBusBrandTitle(title: 'BlueBus • $_companyName'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            icon: const Icon(Icons.logout, color: Colors.white, size: 18),
            label: const Text(
              'Sign in',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: RefreshIndicator(
            onRefresh: _loadClasses,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_primaryBlue, _darkBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _companyName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pemilik: ${widget.user.name} • Kontak: ${widget.user.phone}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFDCE7FF),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Tipe Kelas Aktif',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFDCE7FF),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_classes.length} Kelas',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Unit Armada',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFDCE7FF),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$totalUnits Unit',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCE5F4)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _renderImage(
                          poPhoto.isEmpty ? null : poPhoto,
                          width: 92,
                          height: 62,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Foto Armada PO Bus (Tampilan Konsumen)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: _darkBlue,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Foto utama yang tampil di kartu PO halaman konsumen.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _uploadCompanyPhoto,
                        icon: const Icon(Icons.upload_outlined, size: 17),
                        label: Text(
                          poPhoto.isEmpty ? 'Upload Foto PO' : 'Ganti Foto PO',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _buildCenterAddClassBar(),
                const SizedBox(height: 22),
                const Text(
                  'Daftar Tipe Kelas & Armada Bus',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _darkBlue,
                  ),
                ),
                const SizedBox(height: 14),
                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_classes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCE5F4)),
                    ),
                    child: const Text(
                      'Belum ada tipe kelas armada. Tekan "Tambah Kelas" di atas untuk menambahkan.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900
                          ? 3
                          : (constraints.maxWidth >= 600 ? 2 : 1);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _classes.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.02,
                        ),
                        itemBuilder: (_, idx) {
                          final item = _classes[idx];
                          final cardPhoto = _resolveUploadedPhoto(item.images);
                          final outletsText = item.outlets.trim().isNotEmpty
                              ? item.outlets.trim()
                              : item.route.trim();

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openClassDetail(item),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border:
                                    Border.all(color: const Color(0xFFDCE5F4)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEAF1FB),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          item.className,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                            color: _primaryBlue,
                                          ),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        onSelected: (val) async {
                                          if (val == 'edit') {
                                            await _openClassFormDialog(
                                                existing: item);
                                          } else if (val == 'delete') {
                                            await _deleteClass(item);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Edit Kelas & Foto'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Hapus Kelas'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: _renderImage(
                                        cardPhoto,
                                        width: double.infinity,
                                        height: double.infinity,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _formatRupiah(item.price),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: _darkBlue,
                                        ),
                                      ),
                                      Text(
                                        '${item.unitCount} Unit',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                          color: _primaryBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.seatModel.isEmpty
                                        ? AdminHomeScreen.seatModelByClass(
                                            item.className)
                                        : item.seatModel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    outletsText.isEmpty
                                        ? 'Loket belum diatur'
                                        : outletsText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BusClassDetailScreen extends StatelessWidget {
  final BusClassModel busClass;
  final String Function(int) formatRupiah;
  final Widget Function(String?, {double? width, double? height}) renderImage;
  final Future<void> Function() onEdit;
  final Future<void> Function() onDelete;

  const _BusClassDetailScreen({
    required this.busClass,
    required this.formatRupiah,
    required this.renderImage,
    required this.onEdit,
    required this.onDelete,
  });

  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softBg = Color(0xFFF3F6FB);

  @override
  Widget build(BuildContext context) {
    final photos = busClass.images
        .where((p) =>
            p.trim().isNotEmpty && p.trim() != 'assets/images/terminal.jpg')
        .toList();
    final facilities = busClass.facilities
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final rawOutlets = busClass.outlets.trim().isNotEmpty
        ? busClass.outlets
        : busClass.route;
    final outlets = rawOutlets
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: _softBg,
      appBar: AppBar(
        centerTitle: false,
        title: _AdminBlueBusBrandTitle(
          title: 'BlueBus • Detail Kelas • ${busClass.className}',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (photos.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCE5F4)),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: photos
                        .map((p) => ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: renderImage(p, width: 220, height: 140),
                            ))
                        .toList(),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFDCE5F4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            busClass.className,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${busClass.companyName} • ${busClass.unitCount} Unit Aktif',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${formatRupiah(busClass.price)} / tiket',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Konfigurasi: ${busClass.seatModel.isEmpty ? AdminHomeScreen.seatModelByClass(busClass.className) : busClass.seatModel}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Fasilitas di Dalam Bus',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: facilities
                                .map((f) => Chip(label: Text(f)))
                                .toList(),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Loket Daerah Tersedia',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: outlets
                                .map((o) => Chip(
                                      label: Text(
                                        o,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFDCE5F4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Kelola Tipe Kelas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _darkBlue,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Perbarui informasi unit, foto, harga, atau loket keberangkatan kelas ini.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit Kelas & Foto'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: onDelete,
                            icon: const Icon(Icons.delete_outline,
                                size: 18, color: Color(0xFFD32F2F)),
                            label: const Text(
                              'Hapus Kelas',
                              style: TextStyle(color: Color(0xFFD32F2F)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}