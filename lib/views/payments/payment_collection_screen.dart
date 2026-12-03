import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../services/firestore_data_service.dart';
import '../../services/user_session.dart';

class PaymentCollectionScreen extends StatefulWidget {
  const PaymentCollectionScreen({super.key});

  @override
  State<PaymentCollectionScreen> createState() =>
      _PaymentCollectionScreenState();
}

class _PaymentCollectionScreenState extends State<PaymentCollectionScreen> {
  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color accent = Color(0xFF35B8A8);
  static const Color background = Color(0xFFF4F8FA);

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _notesController = TextEditingController();

  List<Map<String, Object?>> _customers = [];
  List<Map<String, Object?>> _payments = [];

  String? _customerId;
  String _paymentMode = 'cash';
  DateTime _paymentDate = DateTime.now();

  bool _loading = true;
  bool _saving = false;
  bool _loadingMonthlyHistory = false;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ---------------- DATA ----------------

  Future<void> _loadCustomers() async {
    try {
      final customers = await FirestoreDataService.instance.getCustomers();

      if (!mounted) return;

      setState(() {
        _customers = customers;
        _loading = false;

        if (_customerId == null && customers.isNotEmpty) {
          _customerId = customers.first['id'] as String;
        }
      });

      await _loadPayments();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('ग्राहक लोड करताना त्रुटी: $e');
    }
  }

  Future<void> _loadPayments() async {
    final id = _customerId;

    if (id == null) {
      if (mounted) setState(() => _payments = []);
      return;
    }

    try {
      final payments = await FirestoreDataService.instance.getPayments(id);

      if (!mounted) return;

      setState(() => _payments = payments);
    } catch (e) {
      if (!mounted) return;
      _message('Payment History लोड झाली नाही: $e');
    }
  }

  Future<void> _refreshData() async {
    await _loadCustomers();
  }

  Future<void> _showMonthlyPaymentHistory() async {
    if (_loadingMonthlyHistory) return;

    setState(() => _loadingMonthlyHistory = true);

    final now = DateTime.now();

    final startDate = DateFormat('yyyy-MM-dd')
        .format(DateTime(now.year, now.month));

    final endDate = DateFormat('yyyy-MM-dd')
        .format(DateTime(now.year, now.month + 1));

    try {
      final payments = await FirestoreDataService.instance
          .getAllPaymentsForPeriod(startDate: startDate, endDate: endDate);

      if (!mounted) return;

      final customerNames = {
        for (final customer in _customers)
          customer['id'].toString(): customer['name']?.toString() ?? 'Customer',
      };

      final monthLabel = DateFormat('MMMM yyyy').format(now);

      final total = payments.fold<double>(
        0,
        (sum, payment) => sum + ((payment['amount'] as num?)?.toDouble() ?? 0),
      );

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 42,
                        width: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F5F5),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Payment History',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              monthLabel,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primary, secondary],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 27,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${payments.length} Payments Received',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _money(total),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (payments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text(
                          'No payments received this month.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: MediaQuery.sizeOf(dialogContext).height * .45,
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: payments.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final payment = payments[index];

                          final customerId =
                              payment['customer_id']?.toString() ?? '';

                          final mode =
                              (payment['payment_mode'] as String? ?? 'cash')
                                  .toUpperCase();

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 3,
                            ),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE7F5F5),
                              child: Icon(
                                Icons.payments_rounded,
                                color: primary,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              customerNames[customerId] ?? 'Customer',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              '${payment['payment_date'] ?? ''} • $mode',
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: Text(
                              _money(payment['amount']),
                              style: const TextStyle(
                                color: primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _message('Could not load this month’s payment history: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _loadingMonthlyHistory = false);
      }
    }
  }

  // ---------------- DATE ----------------

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primary,
              secondary: accent,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => _paymentDate = selected);
    }
  }

  // ---------------- SAVE PAYMENT ----------------

  Future<void> _savePayment() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    final customerId = _customerId;

    if (customerId == null) {
      _message('प्रथम ग्राहक तयार करा.');
      return;
    }

    if (!UserSession.can('payments', 'create')) {
      _message('तुम्हाला Payment नोंदवण्याची परवानगी नाही.');
      return;
    }

    final amount = double.parse(_amountController.text.trim());

    setState(() => _saving = true);

    try {
      await FirestoreDataService.instance.addPayment({
        'id': const Uuid().v4(),
        'customer_id': customerId,
        'payment_date': DateFormat('yyyy-MM-dd').format(_paymentDate),
        'amount': amount,
        'payment_mode': _paymentMode,
        'reference': _referenceController.text.trim(),
        'notes': _notesController.text.trim(),
        'synced': false,
      });

      _amountController.clear();
      _referenceController.clear();
      _notesController.clear();

      await _loadPayments();

      if (!mounted) return;

      _message('Payment यशस्वीरीत्या सेव्ह झाले.');
    } catch (e) {
      if (!mounted) return;
      _message('Payment सेव्ह करताना त्रुटी: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------------- HELPERS ----------------

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  double get _totalPayments {
    return _payments.fold<double>(
      0,
      (sum, payment) => sum + ((payment['amount'] as num?)?.toDouble() ?? 0),
    );
  }

  String _money(Object? value) {
    final amount = (value as num?)?.toDouble() ?? 0;

    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(amount);
  }

  String get _selectedCustomerName {
    final customer = _customers.where((item) => item['id'] == _customerId);

    if (customer.isEmpty) return 'Select Customer';

    return customer.first['name']?.toString() ?? 'Customer';
  }

  // ---------------- UI ----------------


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: _loading
          ? const Center(
        child: CircularProgressIndicator(color: primary),
      )
          : _customers.isEmpty
          ? _buildEmptyCustomers()
          : RefreshIndicator(
        color: primary,
        onRefresh: _refreshData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 25),
          children: [
            // 1. Total Recorded Payments - TOP SECTION
            _buildSummaryCard(),
            const SizedBox(height: 16),

            // 2. Monthly Payment History
            _buildMonthlyHistoryButton(),
            const SizedBox(height: 17),

            // 3. Customer Selection
            _buildCustomerSelector(),
            const SizedBox(height: 23),

            // 4. Record New Payment
            _buildSectionTitle(
              'Record New Payment',
              'Add customer payment details',
              Icons.add_card_rounded,
            ),
            const SizedBox(height: 13),

            _buildPaymentForm(),
            const SizedBox(height: 25),

            // 5. Payment History
            _buildSectionTitle(
              'Payment History',
              'Recent payments for $_selectedCustomerName',
              Icons.receipt_long_rounded,
            ),
            const SizedBox(height: 13),

            _buildPaymentHistory(),
          ],
        ),
      ),
    );
  }


  // ---------------- HEADER ----------------

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, secondary, accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(23),
          bottomRight: Radius.circular(23),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.17),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment Collection',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Manage customer payments',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            height: 39,
            width: 39,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: IconButton(
              onPressed: _refreshData,
              padding: EdgeInsets.zero,
              tooltip: 'Refresh',
              icon: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- MONTHLY HISTORY BUTTON ----------------

  Widget _buildMonthlyHistoryButton() {
    return InkWell(
      onTap: _loadingMonthlyHistory ? null : _showMonthlyPaymentHistory,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE3ECEF)),
        ),
        child: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFE7F5F5),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: primary,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Payment History',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'View all payments received this month',
                    style: TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ],
              ),
            ),
            if (_loadingMonthlyHistory)
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primary,
                ),
              )
            else
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: primary,
              ),
          ],
        ),
      ),
    );
  }

  // ---------------- CUSTOMER SELECTOR ----------------

  Widget _buildCustomerSelector() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person_search_rounded, color: primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Select Customer',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _customerId,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Choose customer',
              icon: Icons.person_outline_rounded,
            ),
            items: _customers.map((customer) {
              return DropdownMenuItem<String>(
                value: customer['id'] as String,
                child: Text(
                  '${customer['name']} - ${customer['mobile']}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              );
            }).toList(),
            onChanged: (value) async {
              setState(() {
                _customerId = value;
                _payments = [];
              });
              await _loadPayments();
            },
          ),
        ],
      ),
    );
  }

  // ---------------- SUMMARY ----------------

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.17),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Recorded Payments',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.payments_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            _money(_totalPayments),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 13),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.20)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                color: Colors.white70,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                '${_payments.length} payment transactions',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 5),
              const Text(
                'Recorded',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- SECTION TITLE ----------------

  Widget _buildSectionTitle(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          height: 39,
          width: 39,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F3F4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primary, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1D3038),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------- PAYMENT FORM ----------------

  Widget _buildPaymentForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Details',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),

            // Amount
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              decoration: _inputDecoration(
                hint: 'Enter payment amount',
                label: 'Payment Amount (₹)',
                icon: Icons.currency_rupee_rounded,
              ),
              validator: (value) {
                final amount = double.tryParse(value?.trim() ?? '');

                if (amount == null || !amount.isFinite || amount <= 0) {
                  return 'योग्य रक्कम भरा';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            // Payment Mode
            DropdownButtonFormField<String>(
              value: _paymentMode,
              isExpanded: true,
              decoration: _inputDecoration(
                label: 'Payment Mode',
                icon: Icons.account_balance_wallet_outlined,
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'upi', child: Text('UPI')),
                DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _paymentMode = value);
                }
              },
            ),

            const SizedBox(height: 16),

            // Payment Date
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(13),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFB),
                  border: Border.all(color: const Color(0xFFE1EAED)),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F3F4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PAYMENT DATE',
                            style: TextStyle(
                              fontSize: 9,
                              letterSpacing: 0.8,
                              color: Colors.black54,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM yyyy').format(_paymentDate),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.edit_calendar_rounded,
                      color: primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Reference
            TextFormField(
              controller: _referenceController,
              decoration: _inputDecoration(
                label: 'Transaction Reference (Optional)',
                hint: 'Enter transaction ID',
                icon: Icons.tag_rounded,
              ),
            ),

            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: _inputDecoration(
                label: 'Notes (Optional)',
                hint: 'Add payment notes...',
                icon: Icons.notes_rounded,
              ),
            ),

            const SizedBox(height: 20),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 51,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _savePayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: primary.withValues(alpha: 0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        height: 19,
                        width: 19,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save_rounded, size: 20),
                label: Text(
                  _saving ? 'Saving Payment...' : 'Save Payment',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- PAYMENT HISTORY ----------------

  Widget _buildPaymentHistory() {
    if (_payments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: _cardDecoration(),
        child: const Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 42,
              color: Color(0xFF9AAEB5),
            ),
            SizedBox(height: 10),
            Text(
              'No Payment History',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 5),
            Text(
              'Payments for this customer will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _payments.map((payment) {
        final mode = payment['payment_mode'] as String? ?? 'cash';

        final reference = payment['reference'] as String? ?? '';

        final notes = payment['notes'] as String? ?? '';

        final isCash = mode == 'cash';
        final isUpi = mode == 'upi';

        final icon = isCash
            ? Icons.payments_rounded
            : isUpi
            ? Icons.qr_code_rounded
            : Icons.account_balance_rounded;

        final modeColor = isCash
            ? const Color(0xFF168A66)
            : isUpi
            ? const Color(0xFF5371C8)
            : const Color(0xFFB17A27);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: modeColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: modeColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _money(payment['amount']),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF20343C),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${payment['payment_date'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: modeColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        mode.toUpperCase(),
                        style: TextStyle(
                          color: modeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                    if (reference.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Ref: $reference',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                    if (notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notes,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF2B9A78),
                size: 19,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------- EMPTY CUSTOMER STATE ----------------

  Widget _buildEmptyCustomers() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 85,
              width: 85,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F3F4),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.people_alt_rounded,
                color: primary,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No Customers Found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Payment घेण्यापूर्वी ग्राहक जोडा.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _refreshData,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- DESIGN HELPERS ----------------

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE9EFF1)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF163D4A).withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    String? label,
    String? hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: primary, size: 20),
      filled: true,
      fillColor: const Color(0xFFF7FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE1EAED)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE1EAED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }
}
