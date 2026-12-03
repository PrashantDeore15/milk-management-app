import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/firestore_data_service.dart';
import '../../services/user_session.dart';

class MilkRatesScreen extends StatefulWidget {
  const MilkRatesScreen({super.key});

  @override
  State<MilkRatesScreen> createState() => _MilkRatesScreenState();
}

class _MilkRatesScreenState extends State<MilkRatesScreen> {
  final _formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> _controllers = {
    'cow_milk': TextEditingController(),
    'buffalo_milk': TextEditingController(),
    'fresh_milk': TextEditingController(),
    'tak_500ml': TextEditingController(),
    'dahi_100': TextEditingController(),
    'dahi_200': TextEditingController(),
    'dahi_500': TextEditingController(),
    'dahi_1kg': TextEditingController(),
  };

  bool _loading = true;
  bool _saving = false;

  DateTime _effectiveDate = DateTime.now();

  static const Map<String, String> _labels = {
    'cow_milk': 'Cow Milk',
    'buffalo_milk': 'Buffalo Milk',
    'fresh_milk': 'Fresh Cream Milk',
    'tak_500ml': 'Tak 500 ml',
    'dahi_100': 'Dahi 100 gm',
    'dahi_200': 'Dahi 200 gm',
    'dahi_500': 'Dahi 500 gm',
    'dahi_1kg': 'Dahi 1 kg',
  };

  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color accent = Color(0xFF35B8A8);
  static const Color background = Color(0xFFF5F9FB);

  @override
  void initState() {
    super.initState();
    _loadRates();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // Load rates from Firebase
  Future<void> _loadRates() async {
    try {
      if (UserSession.uid == null || !UserSession.isActive) {
        throw StateError('No active user session.');
      }

      final rates = await FirestoreDataService.instance.getMilkRates();

      for (final key in _labels.keys) {
        _controllers[key]!.text = (rates[key] ?? 0.0).toStringAsFixed(2);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load rates: $error'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Save rates to Firebase
  Future<void> _saveRates() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    try {
      final rates = {
        for (final key in _labels.keys)
          key: double.parse(_controllers[key]!.text.trim()),
      };

      await FirestoreDataService.instance.saveDatedMilkRates(
        effectiveDate: DateFormat('yyyy-MM-dd').format(_effectiveDate),
        rates: rates,
      );

      if (!mounted) return;

      // Show success toast on the dashboard messenger.
      final messenger = ScaffoldMessenger.of(context);

      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF168A72),
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 23),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Milk rates saved successfully!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      // Return to the previous screen (Home Dashboard).
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.redAccent,
            content: Text('Could not save rates: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // Select effective date
  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _effectiveDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: secondary,
              onPrimary: Colors.white,
              surface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _effectiveDate = picked);
    }
  }

  // Common rate input field
  Widget _buildRateField({
    required String keyName,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String unit,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EEF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF183B4E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          SizedBox(
            width: 112,
            child: TextFormField(
              controller: _controllers[keyName],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
              decoration: InputDecoration(
                prefixText: '₹ ',
                prefixStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: secondary,
                ),
                hintText: '0.00',
                filled: true,
                fillColor: const Color(0xFFF3F9FA),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2EFF1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: secondary, width: 1.5),
                ),
                errorStyle: const TextStyle(fontSize: 9),
              ),
              validator: (value) {
                final rate = double.tryParse(value?.trim() ?? '');

                if (rate == null || !rate.isFinite || rate <= 0) {
                  return 'Invalid rate';
                }

                return null;
              },
            ),
          ),
          const SizedBox(width: 5),
          Text(
            unit,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.black45,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Section heading
  Widget _sectionHeading({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 14),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF183B4E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      // App Bar
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        backgroundColor: Colors.transparent,
        title: const Text(
          'Milk Rates',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, secondary, accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),

      body: _loading
          ? const Center(child: CircularProgressIndicator(color: secondary))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
                children: [

                  // Effective Date Card
                  InkWell(
                    onTap: _selectDate,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5EEF1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 46,
                            width: 46,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2F5F2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: secondary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Rates Effective From',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  DateFormat('dd MMMM yyyy')
                                      .format(_effectiveDate),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.edit_calendar_rounded,
                            color: secondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Milk Rates
                  _sectionHeading(
                    title: 'Milk Products',
                    subtitle: 'Price per liter',
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF168AAD),
                  ),

                  _buildRateField(
                    keyName: 'cow_milk',
                    title: 'Cow Milk',
                    subtitle: 'Fresh cow milk',
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF168AAD),
                    unit: '/ L',
                  ),

                  _buildRateField(
                    keyName: 'buffalo_milk',
                    title: 'Buffalo Milk',
                    subtitle: 'Fresh buffalo milk',
                    icon: Icons.local_drink_rounded,
                    color: const Color(0xFF8064B5),
                    unit: '/ L',
                  ),

                  _buildRateField(
                    keyName: 'fresh_milk',
                    title: 'Fresh Cream Milk',
                    subtitle: 'Full cream milk',
                    icon: Icons.opacity_rounded,
                    color: const Color(0xFF2A9D8F),
                    unit: '/ L',
                  ),

                  const SizedBox(height: 12),

                  // Dairy Products
                  _sectionHeading(
                    title: 'Dairy Products',
                    subtitle: 'Price per pack',
                    icon: Icons.inventory_2_rounded,
                    color: const Color(0xFFE58A23),
                  ),

                  _buildRateField(
                    keyName: 'tak_500ml',
                    title: 'Tak',
                    subtitle: '500 ml pack',
                    icon: Icons.local_drink_rounded,
                    color: const Color(0xFF168AAD),
                    unit: '/ Pack',
                  ),

                  _buildRateField(
                    keyName: 'dahi_100',
                    title: 'Dahi',
                    subtitle: '100 gm pack',
                    icon: Icons.icecream_rounded,
                    color: const Color(0xFFE58A23),
                    unit: '/ Pack',
                  ),

                  _buildRateField(
                    keyName: 'dahi_200',
                    title: 'Dahi',
                    subtitle: '200 gm pack',
                    icon: Icons.icecream_rounded,
                    color: const Color(0xFF8064B5),
                    unit: '/ Pack',
                  ),

                  _buildRateField(
                    keyName: 'dahi_500',
                    title: 'Dahi',
                    subtitle: '500 gm pack',
                    icon: Icons.icecream_rounded,
                    color: const Color(0xFF2A9D8F),
                    unit: '/ Pack',
                  ),

                  _buildRateField(
                    keyName: 'dahi_1kg',
                    title: 'Dahi',
                    subtitle: '1 kg pack',
                    icon: Icons.inventory_2_rounded,
                    color: const Color(0xFFE58A23),
                    unit: '/ Pack',
                  ),

                  const SizedBox(height: 12),

                  // Information Card
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF6FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD6EDF4)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: secondary,
                          size: 21,
                        ),
                        SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'These rates will be effective from the '
                            'selected date and will apply to later '
                            'dates according to your dated-rate setup.',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.5,
                              color: Color(0xFF426777),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),

      // Fixed Save Button
      bottomNavigationBar: _loading
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 15,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveRates,
                    style: FilledButton.styleFrom(
                      backgroundColor: secondary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: secondary.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                    icon: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 22),
                    label: Text(
                      _saving ? 'Saving Rates...' : 'Save Milk Item Rates',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
