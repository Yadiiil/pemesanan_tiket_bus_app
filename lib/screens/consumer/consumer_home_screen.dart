import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../db/database_helper.dart';
import '../../models/bus_class_model.dart';
import '../../models/user_model.dart';
import '../../services/loket_search_service.dart';
import '../admin/admin_home_screen.dart';
import '../auth/login_screen.dart';

class _BlueBusAppBarTitle extends StatelessWidget {
  final String text;
  const _BlueBusAppBarTitle({required this.text});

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
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _BookedTicket {
  final String bookingCode;
  final String ownerKey;
  final String passengerName;
  final String companyName;
  final String className;
  final String departureLoket;
  final String destinationLoket;
  final String departureDate;
  final String departureTime;
  final List<int> seats;
  final int totalPrice;

  const _BookedTicket({
    required this.bookingCode,
    required this.ownerKey,
    required this.passengerName,
    required this.companyName,
    required this.className,
    required this.departureLoket,
    required this.destinationLoket,
    required this.departureDate,
    required this.departureTime,
    required this.seats,
    required this.totalPrice,
  });

  Map<String, dynamic> toMap() => {
        'bookingCode': bookingCode,
        'ownerKey': ownerKey,
        'passengerName': passengerName,
        'companyName': companyName,
        'className': className,
        'departureLoket': departureLoket,
        'destinationLoket': destinationLoket,
        'departureDate': departureDate,
        'departureTime': departureTime,
        'seats': seats,
        'totalPrice': totalPrice,
      };

  factory _BookedTicket.fromMap(Map<String, dynamic> map) => _BookedTicket(
        bookingCode: map['bookingCode']?.toString() ?? '',
        ownerKey: map['ownerKey']?.toString() ?? '',
        passengerName: map['passengerName']?.toString() ?? '',
        companyName: map['companyName']?.toString() ?? '',
        className: map['className']?.toString() ?? '',
        departureLoket: map['departureLoket']?.toString() ?? '',
        destinationLoket: map['destinationLoket']?.toString() ?? '',
        departureDate: map['departureDate']?.toString() ?? '',
        departureTime: map['departureTime']?.toString() ?? '',
        seats: (map['seats'] as List<dynamic>? ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
        totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
      );
}

class _ApiLoketSearchField extends StatefulWidget {
  final String label;
  final String value;
  final List<String> availableLokets;
  final ValueChanged<String> onSelected;

  const _ApiLoketSearchField({
    required this.label,
    required this.value,
    required this.availableLokets,
    required this.onSelected,
  });

  @override
  State<_ApiLoketSearchField> createState() => _ApiLoketSearchFieldState();
}

class _ApiLoketSearchFieldState extends State<_ApiLoketSearchField> {
  late final TextEditingController _controller;
  List<String> _suggestions = [];
  bool _isLoading = false;
  bool _showDropdown = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _ApiLoketSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _triggerSearch(String query) {
    _debounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _suggestions = widget.availableLokets.take(6).toList();
        _isLoading = false;
        _showDropdown = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _showDropdown = true;
    });

    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final results = await LoketSearchService.instance.searchLoket(
        q,
        fallbackLokets: widget.availableLokets,
      );
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _isLoading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          onTap: () {
            if (_suggestions.isEmpty) {
              _triggerSearch(_controller.text);
            } else {
              setState(() => _showDropdown = true);
            }
          },
          onChanged: _triggerSearch,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Ketik kota / terminal (API)...',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.location_on_outlined, size: 18),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: Icon(
                      _showDropdown ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    onPressed: () {
                      if (!_showDropdown) {
                        _triggerSearch(_controller.text);
                      } else {
                        setState(() => _showDropdown = false);
                      }
                    },
                  ),
          ),
        ),
        if (_showDropdown && _suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 190),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _suggestions.length,
              itemBuilder: (_, idx) {
                final item = _suggestions[idx];
                return ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: Color(0xFF1D5FD6),
                  ),
                  title: Text(
                    item,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    _controller.text = item;
                    setState(() => _showDropdown = false);
                    widget.onSelected(item);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

class ConsumerHomeScreen extends StatefulWidget {
  final UserModel user;
  const ConsumerHomeScreen({super.key, required this.user});

  @override
  State<ConsumerHomeScreen> createState() => _ConsumerHomeScreenState();
}

class _ConsumerHomeScreenState extends State<ConsumerHomeScreen> {
  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softBg = Color(0xFFF3F6FB);

  List<BusClassModel> _allClasses = [];
  List<String> _loketOptions =
      List<String>.from(AdminHomeScreen.allLoketOptions);
  bool _isLoading = true;

  String _fromLoket = 'Terminal Kampung Rambutan';
  String _toLoket = 'Terminal Leuwi Panjang Bandung';
  DateTime _departureDate = DateTime.now().add(const Duration(days: 1));
  final TextEditingController _passengerCountController =
      TextEditingController(text: '1');

  List<_BookedTicket> _allTickets = [];
  Map<String, Set<int>> _bookedSeatsByKey = {};

  String get _currentUserKey {
    final phone = widget.user.phone.trim();
    if (phone.isNotEmpty) return 'phone:$phone';
    return 'name:${widget.user.name.trim().toLowerCase()}';
  }

  List<_BookedTicket> get _myTickets => _allTickets.where((t) {
        if (t.ownerKey.trim().isNotEmpty) {
          return t.ownerKey.trim() == _currentUserKey;
        }
        return t.passengerName.trim().toLowerCase() ==
            widget.user.name.trim().toLowerCase();
      }).toList();

  @override
  void initState() {
    super.initState();
    _bookedSeatsByKey = DatabaseHelper.instance.getBookedSeatsMap();
    _allTickets = DatabaseHelper.instance
        .getSavedOrdersRaw()
        .map((e) => _BookedTicket.fromMap(e))
        .toList();
    _loadData();
  }

  @override
  void dispose() {
    _passengerCountController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final classes = await DatabaseHelper.instance.getAllBusClasses();
    if (!mounted) return;

    final loketSet = <String>{...AdminHomeScreen.allLoketOptions};
    for (final c in classes) {
      final raw = c.outlets.trim().isNotEmpty ? c.outlets : c.route;
      for (final part in raw.split(',')) {
        final trimmed = part.trim();
        if (trimmed.isNotEmpty) loketSet.add(trimmed);
      }
    }

    setState(() {
      _allClasses = classes;
      _loketOptions = loketSet.toList();
      _isLoading = false;
    });
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final d = date.day.toString().padLeft(2, '0');
    return '$d ${months[date.month - 1]} ${date.year}';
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

  int get _passengerCount {
    final val = int.tryParse(_passengerCountController.text.trim()) ?? 1;
    return val < 1 ? 1 : (val > 20 ? 20 : val);
  }

  Future<void> _pickDepartureDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _departureDate.isBefore(today) ? today : _departureDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Pilih Tanggal Keberangkatan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() => _departureDate = picked);
    }
  }

  List<String> _parseOutlets(BusClassModel item) {
    final raw = item.outlets.trim().isNotEmpty ? item.outlets : item.route;
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  bool _matchesLoket(List<String> outlets, String queryLoket) {
    final q = queryLoket.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (outlets.any((o) {
      final ol = o.toLowerCase();
      return ol == q || ol.contains(q) || q.contains(ol);
    })) {
      return true;
    }
    final parenMatch = RegExp(r'\(([^)]+)\)').firstMatch(q);
    final innerCity = parenMatch?.group(1)?.trim();
    if (innerCity != null && innerCity.isNotEmpty) {
      if (outlets.any((o) => o.toLowerCase().contains(innerCity))) {
        return true;
      }
    }
    final cleaned = q
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(
            RegExp(r'\b(terminal|loket|stasiun|kota|kabupaten|provinsi)\b'),
            ' ')
        .trim();
    final tokens = cleaned
        .split(RegExp(r'[\s/,&-]+'))
        .where((t) => t.length >= 3)
        .toList();
    if (tokens.isEmpty) return false;
    return outlets.any((o) {
      final ol = o.toLowerCase();
      return tokens.any((tok) => ol.contains(tok));
    });
  }

  bool _servesRoute(BusClassModel item) {
    final outlets = _parseOutlets(item);
    if (outlets.isEmpty) return true;
    return _matchesLoket(outlets, _fromLoket) &&
        _matchesLoket(outlets, _toLoket);
  }

  String? _pickClassPhoto(BusClassModel item) {
    for (final p in item.images) {
      final clean = p.trim();
      if (clean.startsWith('data:image')) return clean;
    }
    for (final p in item.images) {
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
        size: 36,
      ),
    );
  }

  void _openCompanyClasses(
      String companyName, List<BusClassModel> companyClasses) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SelectBusClassScreen(
          companyName: companyName,
          classes: companyClasses,
          fromLoket: _fromLoket,
          toLoket: _toLoket,
          departureDate: _formatDate(_departureDate),
          passengerCount: _passengerCount,
          formatRupiah: _formatRupiah,
          pickClassPhoto: _pickClassPhoto,
          renderImage: _renderImage,
          onSelectClass: (selectedClass) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _SeatAndScheduleScreen(
                  user: widget.user,
                  busClass: selectedClass,
                  fromLoket: _fromLoket,
                  toLoket: _toLoket,
                  departureDate: _formatDate(_departureDate),
                  passengerCount: _passengerCount,
                  bookedSeatsByKey: _bookedSeatsByKey,
                  formatRupiah: _formatRupiah,
                  onBookingSaved: (ticket, scheduleKey) {
                    setState(() {
                      _allTickets.insert(0, ticket);
                      _bookedSeatsByKey.putIfAbsent(scheduleKey, () => <int>{});
                      _bookedSeatsByKey[scheduleKey]!.addAll(ticket.seats);
                    });
                    DatabaseHelper.instance
                        .saveBookedSeatsMap(_bookedSeatsByKey);
                    DatabaseHelper.instance.saveOrdersRaw(
                      _allTickets.map((e) => e.toMap()).toList(),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _removeTicketAfterPrint(String bookingCode) {
    setState(() {
      _allTickets.removeWhere((t) => t.bookingCode == bookingCode);
    });
    DatabaseHelper.instance.saveOrdersRaw(
      _allTickets.map((e) => e.toMap()).toList(),
    );
  }

  void _openMyTickets() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final userTickets = _myTickets;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tiket Saya (${widget.user.name})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _darkBlue,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        child: const Text('Nanti Saja'),
                      ),
                    ],
                  ),
                  const Text(
                    'Pesanan tersimpan di sini. Jika struk dicetak, pesanan otomatis terhapus dari daftar Tiket Saya.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: userTickets.isEmpty
                        ? const Center(
                            child: Text('Belum ada tiket tersimpan di akun ini.'),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: userTickets.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              final t = userTickets[idx];
                              return ListTile(
                                tileColor: _softBg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                title: Text(
                                  '${t.companyName} • ${t.className}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: _darkBlue,
                                  ),
                                ),
                                subtitle: Text(
                                  '${t.departureLoket} → ${t.destinationLoket}\n'
                                  'Tanggal: ${t.departureDate} • Jam: ${t.departureTime} • Kursi: ${t.seats.join(', ')}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: ElevatedButton(
                                  onPressed: () async {
                                    Navigator.pop(sheetCtx);
                                    await showDialog<bool>(
                                      context: context,
                                      builder: (_) => _ReceiptImageDialog(
                                        ticket: t,
                                        formatRupiah: _formatRupiah,
                                        onPrinted: () {
                                          _removeTicketAfterPrint(
                                              t.bookingCode);
                                          setSheetState(() {});
                                        },
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _primaryBlue,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Cetak Struk'),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchingClasses = _allClasses.where(_servesRoute).toList();
    final groupedByPo = <String, List<BusClassModel>>{};
    for (final item in matchingClasses) {
      final po = item.companyName.trim().isEmpty
          ? 'PO BlueBus Nusantara'
          : item.companyName.trim();
      groupedByPo.putIfAbsent(po, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: _softBg,
      appBar: AppBar(
        centerTitle: false,
        title: _BlueBusAppBarTitle(text: 'BlueBus • Halo, ${widget.user.name}'),
        actions: [
          TextButton.icon(
            onPressed: _openMyTickets,
            icon: const Icon(Icons.confirmation_number_outlined,
                color: Colors.white, size: 18),
            label: Text(
              'Tiket Saya (${_myTickets.length})',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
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
          constraints: const BoxConstraints(maxWidth: 1080),
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCE5F4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cari Loket Keberangkatan, Loket Tujuan, Tanggal & Jumlah Penumpang',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: _darkBlue,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 760;
                          final fromField = _ApiLoketSearchField(
                            label: 'Loket Keberangkatan',
                            value: _fromLoket,
                            availableLokets: _loketOptions,
                            onSelected: (val) =>
                                setState(() => _fromLoket = val),
                          );

                          final toField = _ApiLoketSearchField(
                            label: 'Loket Tujuan',
                            value: _toLoket,
                            availableLokets: _loketOptions,
                            onSelected: (val) => setState(() => _toLoket = val),
                          );

                          final dateField = InkWell(
                            onTap: _pickDepartureDate,
                            borderRadius: BorderRadius.circular(8),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Tanggal Keberangkatan',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(
                                  Icons.calendar_month_rounded,
                                  color: _primaryBlue,
                                  size: 20,
                                ),
                              ),
                              child: Text(
                                _formatDate(_departureDate),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: _darkBlue,
                                ),
                              ),
                            ),
                          );

                          final countField = TextField(
                            controller: _passengerCountController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Jumlah',
                              suffixText: 'Org',
                              border: OutlineInputBorder(),
                            ),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: fromField),
                                const SizedBox(width: 10),
                                Expanded(flex: 3, child: toField),
                                const SizedBox(width: 10),
                                Expanded(flex: 2, child: dateField),
                                const SizedBox(width: 10),
                                SizedBox(width: 115, child: countField),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              fromField,
                              const SizedBox(height: 10),
                              toField,
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(flex: 2, child: dateField),
                                  const SizedBox(width: 10),
                                  Expanded(child: countField),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Pilih Perusahaan Bus (PO)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _darkBlue,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'PO yang melayani $_fromLoket → $_toLoket • ${_formatDate(_departureDate)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14),
                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_fromLoket.trim().toLowerCase() ==
                    _toLoket.trim().toLowerCase())
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCE5F4)),
                    ),
                    child: const Text(
                      'Loket keberangkatan dan loket tujuan tidak boleh sama.',
                    ),
                  )
                else if (groupedByPo.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCE5F4)),
                    ),
                    child: const Text(
                      'Belum ada PO Bus yang melayani rute tersebut. Pastikan admin PO sudah menambahkan kedua loket pada kelas armadanya.',
                    ),
                  )
                else
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: groupedByPo.entries.map((entry) {
                      final poName = entry.key;
                      final classes = entry.value;
                      final minPrice = classes
                          .map((e) => e.price)
                          .reduce((a, b) => a < b ? a : b);
                      final savedPoPhoto =
                          DatabaseHelper.instance.getCompanyPhoto(poName);
                      final fallbackClassPhoto = classes
                          .map(_pickClassPhoto)
                          .firstWhere((p) => p != null, orElse: () => null);
                      final coverPhoto = savedPoPhoto.trim().isNotEmpty
                          ? savedPoPhoto.trim()
                          : fallbackClassPhoto;

                      return SizedBox(
                        width: 310,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _openCompanyClasses(poName, classes),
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
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _renderImage(
                                    coverPhoto,
                                    width: double.infinity,
                                    height: 150,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  poName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _darkBlue,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${classes.length} Kelas Tersedia • Mulai ${_formatRupiah(minPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryBlue,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    'Pilih Kelas →',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectBusClassScreen extends StatelessWidget {
  final String companyName;
  final List<BusClassModel> classes;
  final String fromLoket;
  final String toLoket;
  final String departureDate;
  final int passengerCount;
  final String Function(int) formatRupiah;
  final String? Function(BusClassModel) pickClassPhoto;
  final Widget Function(String?, {double? width, double? height}) renderImage;
  final void Function(BusClassModel) onSelectClass;

  const _SelectBusClassScreen({
    required this.companyName,
    required this.classes,
    required this.fromLoket,
    required this.toLoket,
    required this.departureDate,
    required this.passengerCount,
    required this.formatRupiah,
    required this.pickClassPhoto,
    required this.renderImage,
    required this.onSelectClass,
  });

  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softBg = Color(0xFFF3F6FB);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _softBg,
      appBar: AppBar(
        centerTitle: false,
        title: _BlueBusAppBarTitle(text: 'BlueBus • $companyName'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCE5F4)),
                ),
                child: Text(
                  'Rute: $fromLoket → $toLoket • Tanggal: $departureDate ($passengerCount Penumpang)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _darkBlue,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...classes.map((item) {
                final facilities = item.facilities
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                final classPhoto = pickClassPhoto(item);

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCE5F4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: renderImage(classPhoto, width: 150, height: 110),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.className,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: _darkBlue,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.seatModel.isEmpty
                                  ? AdminHomeScreen.seatModelByClass(
                                      item.className)
                                  : item.seatModel,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: facilities
                                  .map((f) => Chip(
                                        label: Text(f,
                                            style:
                                                const TextStyle(fontSize: 11)),
                                        visualDensity: VisualDensity.compact,
                                      ))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatRupiah(item.price),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _primaryBlue,
                            ),
                          ),
                          const Text(
                            '/ orang',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => onSelectClass(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryBlue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Pilih Kursi'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatAndScheduleScreen extends StatefulWidget {
  final UserModel user;
  final BusClassModel busClass;
  final String fromLoket;
  final String toLoket;
  final String departureDate;
  final int passengerCount;
  final Map<String, Set<int>> bookedSeatsByKey;
  final String Function(int) formatRupiah;
  final void Function(_BookedTicket ticket, String scheduleKey) onBookingSaved;

  const _SeatAndScheduleScreen({
    required this.user,
    required this.busClass,
    required this.fromLoket,
    required this.toLoket,
    required this.departureDate,
    required this.passengerCount,
    required this.bookedSeatsByKey,
    required this.formatRupiah,
    required this.onBookingSaved,
  });

  @override
  State<_SeatAndScheduleScreen> createState() => _SeatAndScheduleScreenState();
}

class _SeatAndScheduleScreenState extends State<_SeatAndScheduleScreen> {
  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softBg = Color(0xFFF3F6FB);

  static const _javaSchedules = [
    '06:30 WIB',
    '09:30 WIB',
    '13:00 WIB',
    '17:00 WIB',
    '20:00 WIB',
  ];

  static const _sumatraSchedules = [
    '08:00 WIB',
    '10:30 WIB',
    '13:30 WIB',
    '16:30 WIB',
    '20:00 WIB',
  ];

  late final bool _isSumatraRoute;
  late final List<String> _schedules;
  late String _selectedTime;
  final Set<int> _selectedSeats = {};

  @override
  void initState() {
    super.initState();
    final combined = '${widget.fromLoket} ${widget.toLoket}'.toLowerCase();
    _isSumatraRoute = combined.contains('sumatra') ||
        combined.contains('sumatera') ||
        combined.contains('padang') ||
        combined.contains('bukittinggi');
    _schedules = _isSumatraRoute ? _sumatraSchedules : _javaSchedules;
    _selectedTime = _schedules.first;
  }

  int get _totalSeats {
    switch (widget.busClass.className) {
      case 'Sleeper Class':
        return 20;
      case 'Eksekutif':
        return 32;
      case 'Ekonomi AC':
        return 59;
      case 'Bisnis':
      default:
        return 44;
    }
  }

  String get _scheduleKey =>
      '${widget.busClass.companyName.trim()}|${widget.busClass.className.trim()}|${widget.departureDate.trim()}|${_selectedTime.trim()}';

  Set<int> get _occupiedSeats => widget.bookedSeatsByKey[_scheduleKey] ?? {};

  Widget _buildSeatButton(int seatNum, {double width = 44}) {
    final isBooked = _occupiedSeats.contains(seatNum);
    final isSelected = _selectedSeats.contains(seatNum);

    Color bg = const Color(0xFF2E7D32);
    if (isBooked) {
      bg = const Color(0xFFC62828);
    } else if (isSelected) {
      bg = _primaryBlue;
    }

    return InkWell(
      onTap: isBooked
          ? null
          : () {
              setState(() {
                if (isSelected) {
                  _selectedSeats.remove(seatNum);
                } else {
                  if (_selectedSeats.length >= widget.passengerCount) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Maksimal memilih ${widget.passengerCount} kursi sesuai jumlah penumpang.',
                        ),
                      ),
                    );
                    return;
                  }
                  _selectedSeats.add(seatNum);
                }
              });
            },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        height: 38,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          '$seatNum',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDynamicSeatRows() {
    final cls = widget.busClass.className;

    if (cls == 'Sleeper Class') {
      return List.generate(10, (rowIdx) {
        final leftSeat = rowIdx * 2 + 1;
        final rightSeat = rowIdx * 2 + 2;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSeatButton(leftSeat, width: 58),
            const SizedBox(width: 48),
            _buildSeatButton(rightSeat, width: 58),
          ],
        );
      });
    }

    if (cls == 'Ekonomi AC') {
      final rows = <Widget>[];
      int current = 1;
      for (int r = 0; r < 11; r++) {
        rows.add(
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSeatButton(current++, width: 40),
              _buildSeatButton(current++, width: 40),
              const SizedBox(width: 22),
              _buildSeatButton(current++, width: 40),
              _buildSeatButton(current++, width: 40),
              _buildSeatButton(current++, width: 40),
            ],
          ),
        );
      }
      rows.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSeatButton(current++, width: 40),
            _buildSeatButton(current++, width: 40),
            const SizedBox(width: 68),
            _buildSeatButton(current++, width: 40),
            _buildSeatButton(current++, width: 40),
          ],
        ),
      );
      return rows;
    }

    final rowCount = cls == 'Eksekutif' ? 8 : 11;
    return List.generate(rowCount, (rowIdx) {
      final base = rowIdx * 4;
      return Padding(
        padding: EdgeInsets.only(bottom: cls == 'Eksekutif' ? 4 : 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSeatButton(base + 1),
            _buildSeatButton(base + 2),
            const SizedBox(width: 34),
            _buildSeatButton(base + 3),
            _buildSeatButton(base + 4),
          ],
        ),
      );
    });
  }

  void _confirmBooking() {
    if (_selectedSeats.length != widget.passengerCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pilih tepat ${widget.passengerCount} kursi terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    final sortedSeats = _selectedSeats.toList()..sort();
    final total = widget.busClass.price * sortedSeats.length;
    final code =
        'BB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final phone = widget.user.phone.trim();
    final ownerKey = phone.isNotEmpty
        ? 'phone:$phone'
        : 'name:${widget.user.name.trim().toLowerCase()}';

    final ticket = _BookedTicket(
      bookingCode: code,
      ownerKey: ownerKey,
      passengerName: widget.user.name,
      companyName: widget.busClass.companyName,
      className: widget.busClass.className,
      departureLoket: widget.fromLoket,
      destinationLoket: widget.toLoket,
      departureDate: widget.departureDate,
      departureTime: _selectedTime,
      seats: sortedSeats,
      totalPrice: total,
    );

    widget.onBookingSaved(ticket, _scheduleKey);
    setState(() => _selectedSeats.clear());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pesanan ${ticket.bookingCode} tersimpan di Tiket Saya. Buka Tiket Saya untuk cetak struk atau simpan nanti.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableCount = _totalSeats - _occupiedSeats.length;
    final totalPrice = widget.busClass.price * _selectedSeats.length;

    return Scaffold(
      backgroundColor: _softBg,
      appBar: AppBar(
        centerTitle: false,
        title: _BlueBusAppBarTitle(
          text:
              'BlueBus • ${widget.busClass.companyName} • ${widget.busClass.className}',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCE5F4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rute: ${widget.fromLoket} → ${widget.toLoket}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _darkBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isSumatraRoute
                          ? 'Tanggal: ${widget.departureDate} • Jadwal keberangkatan lintas Sumatra (mulai jam 08:00 WIB):'
                          : 'Tanggal: ${widget.departureDate} • Jadwal keberangkatan (${widget.passengerCount} Orang):',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _schedules.map((time) {
                        final selected = _selectedTime == time;
                        return ChoiceChip(
                          label: Text(time),
                          selected: selected,
                          selectedColor: _primaryBlue,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : _darkBlue,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedTime = time;
                              _selectedSeats.clear();
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFDCE5F4)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'DENAH TEMPAT DUDUK',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: _darkBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelas: ${widget.busClass.className} ($_totalSeats Seat) • Kursi kosong: $availableCount',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _SeatLegend(
                            color: Color(0xFF2E7D32), label: 'Kosong'),
                        SizedBox(width: 14),
                        _SeatLegend(
                            color: Color(0xFFC62828), label: 'Terisi'),
                        SizedBox(width: 14),
                        _SeatLegend(color: _primaryBlue, label: 'Dipilih'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Pintu Depan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'SOPIR',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ..._buildDynamicSeatRows(),
                          const SizedBox(height: 8),
                          const Text(
                            'Pintu Keluar',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCE5F4)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kursi Dipilih (${_selectedSeats.length}/${widget.passengerCount}): ${_selectedSeats.isEmpty ? '-' : (_selectedSeats.toList()..sort()).join(', ')}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: _darkBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total Pembayaran: ${widget.formatRupiah(totalPrice)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: _primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: _confirmBooking,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Simpan ke Tiket Saya'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _SeatLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _ReceiptImageDialog extends StatefulWidget {
  final _BookedTicket ticket;
  final String Function(int) formatRupiah;
  final VoidCallback onPrinted;

  const _ReceiptImageDialog({
    required this.ticket,
    required this.formatRupiah,
    required this.onPrinted,
  });

  @override
  State<_ReceiptImageDialog> createState() => _ReceiptImageDialogState();
}

class _ReceiptImageDialogState extends State<_ReceiptImageDialog> {
  final GlobalKey _receiptKey = GlobalKey();
  bool _isSaving = false;

  Future<void> _downloadReceiptAsPng() async {
    setState(() => _isSaving = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final boundary = _receiptKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      final base64Png = base64Encode(pngBytes);

      if (kIsWeb) {
        final document = globalContext['document'] as JSObject;
        final anchor =
            document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
        anchor['href'] = 'data:image/png;base64,$base64Png'.toJS;
        anchor['download'] =
            'Struk_BlueBus_${widget.ticket.bookingCode}.png'.toJS;
        anchor.callMethod<JSAny?>('click'.toJS);
      }

      widget.onPrinted();

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Struk PNG berhasil dicetak & pesanan dipindahkan dari Tiket Saya.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    return Dialog(
      backgroundColor: Colors.white,
      alignment: Alignment.center,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: _receiptKey,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D5FD6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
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
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'BlueBus',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'E-Tiket Resmi Perjalanan Bus',
                                  style: TextStyle(
                                    color: Color(0xFFDCE7FF),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _row('Kode Booking', t.bookingCode, bold: true),
                      _row('Penumpang', t.passengerName),
                      _row('Perusahaan Bus', t.companyName),
                      _row('Kelas Armada', t.className),
                      const Divider(height: 18),
                      _row('Keberangkatan', t.departureLoket),
                      _row('Tujuan', t.destinationLoket),
                      _row('Tanggal', t.departureDate),
                      _row('Jam Berangkat', t.departureTime),
                      _row('Nomor Kursi', t.seats.join(', '), bold: true),
                      const Divider(height: 18),
                      _row(
                        'Total Bayar',
                        widget.formatRupiah(t.totalPrice),
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Nanti Saja'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _downloadReceiptAsPng,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(
                      _isSaving ? 'Mencetak...' : 'Cetak Struk (PNG)',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D5FD6),
                      foregroundColor: Colors.white,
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

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              k,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: const Color(0xFF123B8A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}