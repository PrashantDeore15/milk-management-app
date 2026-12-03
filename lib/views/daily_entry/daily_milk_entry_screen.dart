import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../models/customer_models.dart';
import '../../services/firestore_data_service.dart';
import '../../services/user_session.dart';
import 'customer_monthly_summary_screen.dart';

class DailyMilkEntryScreen extends StatefulWidget {
  const DailyMilkEntryScreen({super.key});

  @override
  State<DailyMilkEntryScreen> createState() => _DailyMilkEntryScreenState();
}

class _DailyMilkEntryScreenState extends State<DailyMilkEntryScreen> {
  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color background = Color(0xFFF4F8FA);

  DateTime _selectedDate = DateTime.now();

  List<CustomerModel> _customers = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, bool> _delivered = {};
  final Set<String> _deliverySaving = {};
  final Map<String, double?> _dateRateCache = {};

  bool _loading = true;
  bool _saving = false;

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();

    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // --------------------------------------------------
  // LOAD DATA
  // --------------------------------------------------

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final rows = await FirestoreDataService.instance.getCustomers();

      final customers = rows.map((row) => CustomerModel.fromMap(row)).toList();

      final entries = await FirestoreDataService.instance.getMilkEntries(
        _dateKey,
      );

      final entryMap = {
        for (final entry in entries) entry['customer_id'] as String: entry,
      };

      for (final controller in _quantityControllers.values) {
        controller.dispose();
      }

      _quantityControllers.clear();
      _delivered.clear();

      for (final customer in customers) {
        final existing = entryMap[customer.id];

        _quantityControllers[customer.id] = TextEditingController(
          text: existing == null
              ? customer.morningQuantity.toString()
              : (existing['quantity'] as num).toString(),
        );

        _delivered[customer.id] = existing == null
            ? false
            : (existing['delivered'] == true || existing['delivered'] == 1);
      }

      if (!mounted) return;

      setState(() {
        _customers = customers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      _message('Data load error: $e');
    }
  }

  // --------------------------------------------------
  // DATE SELECTION
  // --------------------------------------------------

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primary,
              onPrimary: Colors.white,
              surface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    setState(() => _selectedDate = picked);
    _dateRateCache.clear();

    await _loadData();
  }

  // --------------------------------------------------
  // MILK RATE
  // --------------------------------------------------

  Future<double> _rateFor(CustomerModel customer) async {
    if (!_dateRateCache.containsKey(customer.milkType)) {
      _dateRateCache[customer.milkType] = await FirestoreDataService.instance
          .getMilkRateForDate(milkType: customer.milkType, date: _dateKey);
    }

    return _dateRateCache[customer.milkType] ?? customer.rate;
  }

  // --------------------------------------------------
  // EXTRA PRODUCTS
  // --------------------------------------------------

  Future<void> _showMoreProducts(CustomerModel customer) async {
    if (!UserSession.can('customerDailyProducts', 'view') ||
        !UserSession.can('customerDailyProducts', 'create') ||
        !UserSession.can('customerDailyProducts', 'delete')) {
      _message(
        'तुम्हाला Extra Products पाहण्याची/सेव्ह करण्याची परवानगी नाही.',
      );
      return;
    }

    final existing = await FirestoreDataService.instance
        .getCustomerDailyProducts(customer.id, _dateKey);

    final milkRates = await FirestoreDataService.instance.getMilkRates();

    if (!mounted) return;

    const products = <(String, String, double, String)>[
      ('Cow Milk', 'cow_milk', 0, 'L'),
      ('Buffalo Milk', 'buffalo_milk', 0, 'L'),
      ('Fresh Cream Milk', 'fresh_milk', 0, 'L'),
      ('Tak 500 ml', 'tak_500ml', 22, 'pack'),
      ('Dahi 100 gm', 'dahi_100', 16, 'pack'),
      ('Dahi 200 gm', 'dahi_200', 32, 'pack'),
      ('Dahi 500 gm', 'dahi_500', 43, 'pack'),
      ('Dahi 1 kg', 'dahi_1kg', 130, 'pack'),
    ];

    final savedByKey = {
      for (final row in existing) row['product_name'] as String: row,
    };

    final quantities = <String, TextEditingController>{};

    for (final (label, key, _, unit) in products) {
      final row = savedByKey[key];

      quantities[key] = TextEditingController(
        text: row == null ? '' : (row['quantity'] as num).toString(),
      );
    }

    final selected = <String>{
      for (final item in products)
        if (savedByKey.containsKey(item.$2)) item.$2,
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              const Icon(Icons.shopping_basket_rounded, color: primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Extra Products',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogSectionTitle('Milk Products'),
                  ...products.where((p) => !p.$2.startsWith('dahi_')).map((
                    product,
                  ) {
                    final (label, key, _, unit) = product;

                    return _extraProductTile(
                      label: label,
                      keyName: key,
                      unit: unit,
                      controller: quantities[key]!,
                      selected: selected.contains(key),
                      onChanged: (checked) {
                        refreshDialog(() {
                          if (checked == true) {
                            selected.add(key);
                          } else {
                            selected.remove(key);
                          }
                        });
                      },
                    );
                  }),
                  const SizedBox(height: 10),
                  _dialogSectionTitle('Dahi Products'),
                  ...products.where((p) => p.$2.startsWith('dahi_')).map((
                    product,
                  ) {
                    final (label, key, _, unit) = product;

                    return _extraProductTile(
                      label: label,
                      keyName: key,
                      unit: unit,
                      controller: quantities[key]!,
                      selected: selected.contains(key),
                      onChanged: (checked) {
                        refreshDialog(() {
                          if (checked == true) {
                            selected.add(key);
                          } else {
                            selected.remove(key);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: primary),
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Save Items'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final rows = <Map<String, Object?>>[];

      for (final (label, key, listedPrice, unit) in products) {
        if (!selected.contains(key)) continue;

        final qty = double.tryParse(quantities[key]!.text) ?? 0;

        final price =
            milkRates[key] ?? (listedPrice == 0 ? customer.rate : listedPrice);

        if (qty <= 0 || !qty.isFinite) {
          _message('Enter a valid quantity for $label.');

          for (final c in quantities.values) {
            c.dispose();
          }

          return;
        }

        rows.add({
          'id': const Uuid().v4(),
          'customer_id': customer.id,
          'entry_date': _dateKey,
          'product_name': key,
          'quantity': qty,
          'unit': unit,
          'unit_price': price,
        });
      }

      await FirestoreDataService.instance.saveCustomerDailyProducts(
        rows.map((row) => Map<String, dynamic>.from(row)).toList(),
        customer.id,
        _dateKey,
      );

      if (mounted) {
        _message('Extra items saved for this customer.');
      }
    }

    for (final c in quantities.values) {
      c.dispose();
    }
  }

  Widget _dialogSectionTitle(String title) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8, top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        title,
        style: const TextStyle(color: primary, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _extraProductTile({
    required String label,
    required String keyName,
    required String unit,
    required TextEditingController controller,
    required bool selected,
    required ValueChanged<bool?> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFF0F8F9) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? secondary.withOpacity(0.5) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeColor: primary,
            title: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            value: selected,
            onChanged: onChanged,
          ),
          if (selected)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  suffixText: unit,
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUMMARY CALCULATIONS
  // --------------------------------------------------

  double get _totalMilk {
    double total = 0;

    for (final customer in _customers) {
      if (_delivered[customer.id] != true) continue;

      final quantity =
          double.tryParse(_quantityControllers[customer.id]?.text ?? '') ?? 0;

      if (quantity.isFinite && quantity > 0) {
        total += quantity;
      }
    }

    return total;
  }

  int get _deliveredCount =>
      _customers.where((c) => _delivered[c.id] == true).length;

  int get _pendingCount => _customers.length - _deliveredCount;

  // --------------------------------------------------
  // MARK DELIVERED
  // --------------------------------------------------

  Future<void> _markDelivered(CustomerModel customer) async {
    final customerId = customer.id;

    if (_delivered[customerId] == true ||
        _deliverySaving.contains(customerId)) {
      return;
    }

    final quantity = double.tryParse(
      _quantityControllers[customerId]?.text ?? '',
    );

    if (quantity == null ||
        !quantity.isFinite ||
        quantity < 0 ||
        quantity > 100) {
      _message('${customer.name}: enter a quantity from 0 to 100 liters.');
      return;
    }

    setState(() => _deliverySaving.add(customerId));

    try {
      final rate = await _rateFor(customer);

      await FirestoreDataService.instance.saveMilkEntry({
        'id': const Uuid().v4(),
        'customer_id': customerId,
        'entry_date': _dateKey,
        'quantity': quantity,
        'delivered': true,
        'rate': rate,
        'notes': '',
        'synced': false,
      });

      if (!mounted) return;

      setState(() => _delivered[customerId] = true);

      _message('${customer.name} marked as delivered!');
    } catch (error) {
      if (mounted) {
        _message('Could not mark ${customer.name} delivered: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _deliverySaving.remove(customerId));
      }
    }
  }

  // --------------------------------------------------
  // SAVE ENTRIES
  // --------------------------------------------------

  Future<void> _saveEntries() async {
    if (_saving) return;

    for (final customer in _customers) {
      final controller = _quantityControllers[customer.id];
      final value = double.tryParse(controller?.text ?? '');

      if (value == null || !value.isFinite || value < 0 || value > 100) {
        _message('${customer.name}: दूधाचे प्रमाण 0 ते 100 लिटरमध्ये भरा.');
        return;
      }
    }

    if (!UserSession.can('milkEntries', 'create')) {
      _message('तुम्हाला Daily Milk Entry सेव्ह करण्याची परवानगी नाही.');
      return;
    }

    setState(() => _saving = true);

    try {
      for (final customer in _customers) {
        final rate = await _rateFor(customer);
        final delivered = _delivered[customer.id] ?? false;

        final quantity = double.parse(_quantityControllers[customer.id]!.text);

        await FirestoreDataService.instance.saveMilkEntry({
          'id': const Uuid().v4(),
          'customer_id': customer.id,
          'entry_date': _dateKey,
          'quantity': quantity,
          'delivered': delivered,
          'rate': rate,
          'notes': delivered ? '' : 'Not delivered',
          'synced': false,
        });
      }

      if (!mounted) return;

      _message('आजच्या दूध नोंदी सेव्ह झाल्या!');

      await _loadData();
    } catch (e) {
      if (!mounted) return;

      _message('Save error: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final visibleCustomers = _customers.where((customer) {
      final query = _searchQuery.trim().toLowerCase();

      return customer.name.toLowerCase().contains(query) ||
          customer.mobile.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: primary),
                    )
                  : Column(
                      children: [
                        _buildSearch(),
                        _buildListTitle(visibleCustomers.length),
                        Expanded(
                          child: _customers.isEmpty
                              ? _buildEmptyState(
                                  'No active customers',
                                  'Add customers before starting daily milk delivery.',
                                  Icons.people_outline_rounded,
                                )
                              : visibleCustomers.isEmpty
                              ? _buildEmptyState(
                                  'No customers found',
                                  'Try searching with another name or mobile number.',
                                  Icons.search_off_rounded,
                                )
                              : RefreshIndicator(
                                  color: primary,
                                  onRefresh: _loadData,
                                  child: ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      6,
                                      16,
                                      16,
                                    ),
                                    itemCount: visibleCustomers.length,
                                    itemBuilder: (context, index) {
                                      return _buildCustomerCard(
                                        visibleCustomers[index],
                                      );
                                    },
                                  ),
                                ),
                        ),
                        _buildBottomButton(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------


  Widget _buildHeader() {
    final dateText = DateFormat('dd MMM yyyy').format(_selectedDate);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF075E73),
            Color(0xFF078C9E),
            Color(0xFF35B8A8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header title row - same Admin Dashboard style
          Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Daily Milk Entry',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Manage daily milk deliveries',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: 'Refresh',
                  onPressed: _loadData,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Compact date selector
          InkWell(
            onTap: _selectDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DELIVERY DATE',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Compact summary cards
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  'Customers',
                  '${_customers.length}',
                  Icons.people_alt_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryCard(
                  'Delivered',
                  '$_deliveredCount',
                  Icons.check_circle_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryCard(
                  'Total Milk',
                  '${_totalMilk.toStringAsFixed(1)} L',
                  Icons.water_drop_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 21),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SEARCH
  // --------------------------------------------------

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() => _searchQuery = value);
          },
          decoration: InputDecoration(
            hintText: 'Search customer name or mobile...',
            hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, color: primary),
            suffixIcon: _searchQuery.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 17),
          ),
        ),
      ),
    );
  }

  Widget _buildListTitle(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 3, 18, 9),
      child: Row(
        children: [
          const Text(
            'Customer Deliveries',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF19323B),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F2F4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: primary,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const Spacer(),
          Icon(
            Icons.pending_actions_rounded,
            size: 16,
            color: Colors.orange.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            '$_pendingCount Pending',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // CUSTOMER CARD
  // --------------------------------------------------

  Widget _buildCustomerCard(CustomerModel customer) {
    final isDelivered = _delivered[customer.id] ?? false;
    final isSaving = _deliverySaving.contains(customer.id);
    final controller = _quantityControllers[customer.id];

    final milkColor = customer.milkType == 'cow'
        ? const Color(0xFF168C73)
        : const Color(0xFF5275C5);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isDelivered
              ? const Color(0xFFBDE8D8)
              : const Color(0xFFEAF0F2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    CustomerMonthlySummaryScreen(customer: customer),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      height: 47,
                      width: 47,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            primary.withOpacity(0.10),
                            secondary.withOpacity(0.20),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          customer.name.isNotEmpty
                              ? customer.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: primary,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF19323B),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                Icons.water_drop_rounded,
                                color: milkColor,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${_milkLabel(customer.milkType)}  •  ₹${customer.rate}/L',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _deliveryBadge(isDelivered),
                  ],
                ),

                const SizedBox(height: 14),

                Divider(height: 1, color: Colors.grey.shade100),

                const SizedBox(height: 13),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DELIVERY QUANTITY',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 7),
                          SizedBox(
                            height: 43,
                            child: TextField(
                              controller: controller,
                              enabled: !isDelivered,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) {
                                setState(() {});
                              },
                              decoration: InputDecoration(
                                hintText: 'Quantity',
                                suffixText: 'Litres',
                                filled: true,
                                fillColor: isDelivered
                                    ? const Color(0xFFF0F5F6)
                                    : const Color(0xFFF6F9FA),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(11),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Extra products button
                    Column(
                      children: [
                        Text(
                          'EXTRA ITEMS',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 7),
                        SizedBox(
                          height: 43,
                          child: OutlinedButton.icon(
                            onPressed: () => _showMoreProducts(customer),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primary,
                              side: BorderSide(
                                color: primary.withOpacity(0.25),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'More',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 13),

                // Delivery action
                SizedBox(
                  width: double.infinity,
                  height: 43,
                  child: FilledButton.icon(
                    onPressed: isDelivered || _saving || isSaving
                        ? null
                        : () => _markDelivered(customer),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDelivered
                          ? const Color(0xFFE4F5ED)
                          : primary,
                      foregroundColor: isDelivered
                          ? const Color(0xFF168C73)
                          : Colors.white,
                      disabledBackgroundColor: isDelivered
                          ? const Color(0xFFE4F5ED)
                          : Colors.grey.shade300,
                      disabledForegroundColor: isDelivered
                          ? const Color(0xFF168C73)
                          : Colors.grey.shade600,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            height: 17,
                            width: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            isDelivered
                                ? Icons.check_circle_rounded
                                : Icons.local_shipping_rounded,
                            size: 18,
                          ),
                    label: Text(
                      isSaving
                          ? 'Saving Delivery...'
                          : isDelivered
                          ? 'Milk Delivered Successfully'
                          : 'Mark as Delivered',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Tap customer card to view monthly summary',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _deliveryBadge(bool delivered) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: delivered ? const Color(0xFFE4F5ED) : const Color(0xFFFFF3E1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            delivered ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 12,
            color: delivered ? const Color(0xFF168C73) : Colors.orange.shade800,
          ),
          const SizedBox(width: 4),
          Text(
            delivered ? 'Delivered' : 'Pending',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: delivered
                  ? const Color(0xFF168C73)
                  : Colors.orange.shade800,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM SAVE BUTTON
  // --------------------------------------------------

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _saving || _deliverySaving.isNotEmpty
                ? null
                : _saveEntries,
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade400,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
            icon: _saving
                ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              _saving ? 'Saving Entries...' : 'Save Daily Entries',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F3F5),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(icon, size: 48, color: primary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF19323B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MILK LABEL
  // --------------------------------------------------

  String _milkLabel(String type) {
    switch (type) {
      case 'cow':
        return 'Cow Milk';
      case 'buffalo':
        return 'Buffalo Milk';
      case 'full_cream':
        return 'Fresh Cream Milk';
      default:
        return 'Standard Milk';
    }
  }
}
