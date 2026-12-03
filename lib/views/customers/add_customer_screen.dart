import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../models/customer_models.dart';
import '../../services/user_session.dart';

class AddCustomerScreen extends StatefulWidget {
  final CustomerModel? customer;

  const AddCustomerScreen({super.key, this.customer});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color background = Color(0xFFF4F8FA);

  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _rate = TextEditingController();
  final _quantity = TextEditingController();

  String _milkType = 'cow';

  Map<String, double> _milkRates = const {
    'cow': 60,
    'standard': 65,
    'full_cream': 70,
  };

  DateTime _startDate = DateTime.now();
  bool _saving = false;
  bool _loadingRates = true;

  bool get isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();

    final customer = widget.customer;

    if (customer != null) {
      _name.text = customer.name;
      _mobile.text = customer.mobile;
      _address.text = customer.address;
      _rate.text = customer.rate.toStringAsFixed(2);
      _quantity.text = customer.morningQuantity.toString();

      _milkType = customer.milkType;

      if (_milkType == 'buffalo') {
        _milkType = 'standard';
      }

      _startDate = DateTime.tryParse(customer.startDate) ?? DateTime.now();
    } else {
      _quantity.text = '1';
    }

    _loadMilkRates();
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _address.dispose();
    _rate.dispose();
    _quantity.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // LOAD MILK RATES
  // --------------------------------------------------

  Future<void> _loadMilkRates() async {
    final rates = <String, double>{'cow': 60, 'standard': 65, 'full_cream': 70};

    try {
      if (UserSession.uid == null || !UserSession.isActive) {
        throw StateError('No active user session.');
      }

      if (UserSession.can('settings', 'view')) {
        final snapshot = await UserSession.collection('settings')
            .doc('milk_rates')
            .get();

        final savedRates = snapshot.data()?['rates'];

        if (savedRates is Map) {
          for (final key in rates.keys) {
            final value = savedRates[key];

            if (value is num && value > 0) {
              rates[key] = value.toDouble();
            }
          }
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Milk rates load झाले नाहीत: $error'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _milkRates = rates;
      _loadingRates = false;

      if (!isEditing) {
        _rate.text = (_milkRates[_milkType] ?? 60).toStringAsFixed(2);
      }
    });
  }

  // --------------------------------------------------
  // VALIDATION
  // --------------------------------------------------

  String? _requiredText(String? value, String field) {
    if (value == null || value.trim().isEmpty) {
      return '$field आवश्यक आहे';
    }

    return null;
  }

  String? _validateNumber(
    String? value, {
    required String field,
    required bool allowZero,
  }) {
    final number = double.tryParse(value?.trim() ?? '');

    if (number == null || !number.isFinite) {
      return '$field योग्य प्रकारे भरा';
    }

    if (allowZero ? number < 0 : number <= 0) {
      return allowZero
          ? '$field ऋण असू शकत नाही'
          : '$field शून्यापेक्षा जास्त असावा';
    }

    return null;
  }

  // --------------------------------------------------
  // DATE PICKER
  // --------------------------------------------------

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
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

    if (picked != null && mounted) {
      setState(() => _startDate = picked);
    }
  }

  // --------------------------------------------------
  // MILK TYPE
  // --------------------------------------------------

  void _changeMilkType(String? value) {
    if (value == null) return;

    setState(() {
      _milkType = value;
      _rate.text = (_milkRates[value] ?? 0).toStringAsFixed(2);
    });
  }

  String _milkTypeLabel(String type) {
    switch (type) {
      case 'cow':
        return 'Cow Milk';
      case 'standard':
        return 'Buffalo Milk';
      case 'full_cream':
        return 'Fresh Cream Milk';
      default:
        return 'Milk';
    }
  }

  // --------------------------------------------------
  // SAVE CUSTOMER
  // --------------------------------------------------

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    final permission = isEditing ? 'edit' : 'create';

    if (!UserSession.can('customers', permission)) {
      _message(
        isEditing
            ? 'तुम्हाला Customer Edit करण्याची परवानगी नाही.'
            : 'तुम्हाला Customer Add करण्याची परवानगी नाही.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      if (UserSession.uid == null || !UserSession.isActive) {
        throw StateError('No active user session.');
      }

      final oldCustomer = widget.customer;
      final now = DateTime.now();

      final customer = CustomerModel(
        id: oldCustomer?.id ?? const Uuid().v4(),
        name: _name.text.trim(),
        mobile: _mobile.text.trim(),
        address: _address.text.trim(),
        milkType: _milkType,
        rate: double.parse(_rate.text.trim()),
        morningQuantity: double.parse(_quantity.text.trim()),
        startDate: DateFormat('yyyy-MM-dd').format(_startDate),
        isActive: oldCustomer?.isActive ?? true,
        createdAt: oldCustomer?.createdAt ?? now.toIso8601String(),
      );

      final customerRef = UserSession.collection('customers').doc(customer.id);

      if (oldCustomer == null) {
        await customerRef.set({
          ...customer.toFirestore(),
          'createdBy': UserSession.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await customerRef.update({
          ...customer.toFirestore(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      _message(
        isEditing ? 'ग्राहकाची माहिती अपडेट झाली' : 'नवीन ग्राहक सेव्ह झाला',
      );

      Navigator.pop(context, true);
    } on FirebaseException catch (error) {
      if (!mounted) return;

      _message('Firestore त्रुटी: ${error.message ?? error.code}');
    } catch (error) {
      if (!mounted) return;

      _message('सेव्ह करताना त्रुटी: $error');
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
  // MAIN UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          isEditing ? 'Edit Customer' : 'Add Customer',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _buildHeader(),
            const SizedBox(height: 22),

            _sectionHeading(
              'Personal Information',
              'Enter customer contact details',
              Icons.person_outline_rounded,
            ),

            const SizedBox(height: 13),

            _buildFieldCard(
              child: Column(
                children: [
                  _buildTextField(
                    controller: _name,
                    label: 'Customer Name',
                    hint: 'Enter full name',
                    icon: Icons.person_outline_rounded,
                    required: true,
                    capitalization: TextCapitalization.words,
                    validator: (v) => _requiredText(v, 'नाव'),
                  ),
                  _fieldDivider(),
                  _buildTextField(
                    controller: _mobile,
                    label: 'Mobile Number',
                    hint: 'Enter 10 digit mobile number',
                    icon: Icons.phone_android_rounded,
                    required: true,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    validator: (v) {
                      if (v == null ||
                          !RegExp(r'^[6-9][0-9]{9}$').hasMatch(v.trim())) {
                        return 'योग्य 10 अंकी भारतीय मोबाईल नंबर भरा';
                      }

                      return null;
                    },
                  ),
                  _fieldDivider(),
                  _buildTextField(
                    controller: _address,
                    label: 'Full Address',
                    hint: 'Enter customer address',
                    icon: Icons.location_on_outlined,
                    required: true,
                    maxLines: 2,
                    capitalization: TextCapitalization.sentences,
                    validator: (v) => _requiredText(v, 'पत्ता'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            _sectionHeading(
              'Milk Details',
              'Select milk type and daily quantity',
              Icons.water_drop_outlined,
            ),

            const SizedBox(height: 13),

            _buildMilkTypeSelector(),

            const SizedBox(height: 15),

            _buildRateCard(),

            const SizedBox(height: 15),

            _buildQuantityCard(),

            const SizedBox(height: 24),

            _sectionHeading(
              'Delivery Information',
              'Set customer delivery start date',
              Icons.calendar_month_rounded,
            ),

            const SizedBox(height: 13),

            _buildDateCard(),

            const SizedBox(height: 20),

            _buildInfoCard(),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.20),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Icon(
              isEditing
                  ? Icons.edit_note_rounded
                  : Icons.person_add_alt_1_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? 'Update Customer' : 'New Customer',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isEditing
                      ? 'Update customer information and delivery details'
                      : 'Add a new customer to your milk business',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SECTION HEADING
  // --------------------------------------------------

  Widget _sectionHeading(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          height: 39,
          width: 39,
          decoration: BoxDecoration(
            color: const Color(0xFFE1F2F4),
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
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF19323B),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // FIELD CARD
  // --------------------------------------------------

  Widget _buildFieldCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: _cardDecoration(),
      child: child,
    );
  }

  Widget _fieldDivider() {
    return Divider(height: 1, color: Colors.grey.shade100);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool required = false,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        maxLines: maxLines,
        maxLength: maxLength,
        validator: validator,
        style: const TextStyle(
          color: Color(0xFF19323B),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          hintText: hint,
          counterText: '',
          prefixIcon: Icon(icon, color: primary, size: 21),
          border: InputBorder.none,
          labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          errorStyle: const TextStyle(fontSize: 11),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MILK TYPE SELECTOR
  // --------------------------------------------------

  Widget _buildMilkTypeSelector() {
    final types = [
      {
        'value': 'cow',
        'label': 'Cow Milk',
        'subtitle': 'Cow',
        'icon': Icons.agriculture_rounded,
      },
      {
        'value': 'standard',
        'label': 'Buffalo Milk',
        'subtitle': 'Buffalo',
        'icon': Icons.water_drop_rounded,
      },
      {
        'value': 'full_cream',
        'label': 'Fresh Cream',
        'subtitle': 'Cream',
        'icon': Icons.local_drink_rounded,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.water_drop_rounded, color: primary, size: 19),
              SizedBox(width: 8),
              Text(
                'Select Milk Type',
                style: TextStyle(
                  color: Color(0xFF19323B),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...types.map((type) {
            final selected = _milkType == type['value'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: InkWell(
                onTap: () => _changeMilkType(type['value'] as String),
                borderRadius: BorderRadius.circular(13),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEAF5F6) : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: selected ? secondary : Colors.grey.shade200,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 39,
                        width: 39,
                        decoration: BoxDecoration(
                          color: selected
                              ? primary.withOpacity(0.12)
                              : const Color(0xFFF2F5F6),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          type['icon'] as IconData,
                          color: selected ? primary : Colors.grey,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          type['label'] as String,
                          style: TextStyle(
                            color: selected ? primary : const Color(0xFF19323B),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected ? primary : Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // RATE CARD
  // --------------------------------------------------

  Widget _buildRateCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE4F5ED),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.currency_rupee_rounded,
              color: Color(0xFF168C73),
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Milk Rate',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF19323B),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Current rate for ${_milkTypeLabel(_milkType)}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 100,
            child: TextFormField(
              controller: _rate,
              readOnly: true,
              validator: (v) =>
                  _validateNumber(v, field: 'दर', allowZero: false),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF168C73),
              ),
              decoration: InputDecoration(
                prefixText: '₹ ',
                suffixText: '/L',
                filled: true,
                fillColor: const Color(0xFFF0F8F4),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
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
    );
  }

  // --------------------------------------------------
  // QUANTITY CARD
  // --------------------------------------------------

  Widget _buildQuantityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.local_drink_rounded, color: primary, size: 20),
              SizedBox(width: 9),
              Text(
                'Morning Milk Quantity',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF19323B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Set the regular daily milk delivery quantity',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) =>
                _validateNumber(v, field: 'दूधाचे प्रमाण', allowZero: true),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
            decoration: InputDecoration(
              hintText: 'Enter quantity',
              prefixIcon: const Icon(Icons.water_drop_outlined, color: primary),
              suffixText: 'Litres / Day',
              filled: true,
              fillColor: const Color(0xFFF5F9FA),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // DATE CARD
  // --------------------------------------------------

  Widget _buildDateCard() {
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F1FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: Color(0xFF5275C5),
                size: 25,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Delivery Start Date',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF19323B),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    DateFormat('dd MMMM yyyy').format(_startDate),
                    style: const TextStyle(
                      color: primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_rounded, color: primary, size: 21),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // INFO CARD
  // --------------------------------------------------

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F6),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFD6EDEF)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: primary, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Milk rate is automatically loaded from your Milk Rates settings. '
              'You can change the rate from the Milk Rates screen.',
              style: TextStyle(
                color: Color(0xFF35616B),
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM BUTTON
  // --------------------------------------------------

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 53,
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saving ? null : _saveCustomer,
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade400,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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
                : Icon(
                    isEditing
                        ? Icons.update_rounded
                        : Icons.person_add_alt_1_rounded,
                  ),
            label: Text(
              _saving
                  ? 'Saving...'
                  : isEditing
                  ? 'Update Customer'
                  : 'Save Customer',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // COMMON DECORATION
  // --------------------------------------------------

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFEAF0F2)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.025),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
