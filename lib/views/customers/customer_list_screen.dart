import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/customer_models.dart';
import '../../services/user_session.dart';
import 'add_customer_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final _searchController = TextEditingController();

  List<CustomerModel> _customers = [];
  bool _loading = true;
  String _query = '';

  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color background = Color(0xFFF4F8FA);

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      if (UserSession.uid == null || !UserSession.isActive) {
        throw StateError('No active user session.');
      }

      if (!UserSession.can('customers', 'view')) {
        throw StateError('You do not have permission to view customers.');
      }

      final snapshot = await UserSession.collection('customers').get();

      final customers = snapshot.docs
          .map((doc) {
            final data = doc.data();

            return CustomerModel.fromFirestore(doc.id, data);
          })
          .where((customer) => customer.isActive)
          .toList();

      customers.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      if (!mounted) return;

      setState(() {
        _customers = customers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ग्राहक लोड झाले नाहीत: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  List<CustomerModel> get _filteredCustomers {
    final query = _query.trim().toLowerCase();

    if (query.isEmpty) return _customers;

    return _customers.where((customer) {
      return customer.name.toLowerCase().contains(query) ||
          customer.mobile.contains(query) ||
          customer.address.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _addCustomer() async {
    if (!UserSession.can('customers', 'create')) {
      _showMessage('तुम्हाला ग्राहक जोडण्याची परवानगी नाही.');
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
    );

    if (result == true) {
      await _loadCustomers();
    }
  }

  Future<void> _editCustomer(CustomerModel customer) async {
    if (!UserSession.can('customers', 'edit')) {
      _showMessage('तुम्हाला ग्राहक Edit करण्याची परवानगी नाही.');
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddCustomerScreen(customer: customer)),
    );

    if (result == true) {
      await _loadCustomers();
    }
  }

  Future<void> _deactivateCustomer(CustomerModel customer) async {
    if (!UserSession.can('customers', 'edit')) {
      _showMessage('तुम्हाला ग्राहक Deactivate करण्याची परवानगी नाही.');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Deactivate Customer?'),
        content: Text(
          '${customer.name} यांचा जुना रेकॉर्ड कायम ठेवून '
          'त्यांना Active यादीतून काढायचे आहे का?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await UserSession.collection('customers')
          .doc(customer.id.toString())
          .update({
            'is_active': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _loadCustomers();

      if (!mounted) return;
      _showMessage('ग्राहक Deactivate झाला');
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage('Firestore त्रुटी: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;
      _showMessage('त्रुटी: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return 'C';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool _isCow(CustomerModel customer) {
    return customer.milkType.toLowerCase() == 'cow';
  }

  @override
  Widget build(BuildContext context) {
    final customers = _filteredCustomers;

    return Scaffold(
      backgroundColor: background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustomer,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 5,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text(
          'Add Customer',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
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
                        _buildListHeading(customers.length),
                        Expanded(
                          child: customers.isEmpty
                              ? _buildEmptyState()
                              : RefreshIndicator(
                                  color: primary,
                                  onRefresh: _loadCustomers,
                                  child: ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      8,
                                      16,
                                      100,
                                    ),
                                    itemCount: customers.length,
                                    itemBuilder: (context, index) {
                                      return _buildCustomerCard(
                                        customers[index],
                                      );
                                    },
                                  ),
                                ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // Header section

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 18),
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
      child: Row(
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
              Icons.people_alt_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Customer Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_customers.length} Active Customers • Manage your customers',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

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
              tooltip: 'Refresh Customers',
              onPressed: _loadCustomers,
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

  Widget _headerStat({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.13),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 25),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Search section
  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() => _query = value);
          },
          decoration: InputDecoration(
            hintText: 'Search name, mobile or address...',
            hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, color: primary),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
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

  Widget _buildListHeading(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
      child: Row(
        children: [
          const Text(
            'Customer List',
            style: TextStyle(
              color: Color(0xFF18323B),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F2F4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.verified_rounded,
            color: Color(0xFF18A77B),
            size: 17,
          ),
          const SizedBox(width: 4),
          Text(
            'Active',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Customer card
  Widget _buildCustomerCard(CustomerModel customer) {
    final isCow = _isCow(customer);
    final milkColor = isCow ? const Color(0xFF168C73) : const Color(0xFF5275C5);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFEAF0F2)),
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
          onTap: () => _editCustomer(customer),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      height: 49,
                      width: 49,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            primary.withOpacity(0.12),
                            secondary.withOpacity(0.20),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Center(
                        child: Text(
                          _initials(customer.name),
                          style: const TextStyle(
                            color: primary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF19323B),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                Icons.phone_rounded,
                                size: 13,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                customer.mobile,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Customer options',
                      icon: Icon(
                        Icons.more_vert_rounded,
                        color: Colors.grey.shade600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onSelected: (action) {
                        if (action == 'edit') {
                          _editCustomer(customer);
                        } else if (action == 'deactivate') {
                          _deactivateCustomer(customer);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 19),
                              SizedBox(width: 10),
                              Text('Edit Customer'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'deactivate',
                          child: Row(
                            children: [
                              Icon(
                                Icons.person_off_outlined,
                                color: Colors.red,
                                size: 19,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Deactivate',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Divider(height: 1, color: Colors.grey.shade100),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _infoItem(
                        icon: Icons.water_drop_rounded,
                        label: 'Milk Type',
                        value: isCow ? 'Cow Milk' : 'Buffalo Milk',
                        color: milkColor,
                      ),
                    ),
                    Expanded(
                      child: _infoItem(
                        icon: Icons.local_drink_rounded,
                        label: 'Daily Quantity',
                        value: '${customer.morningQuantity} L',
                        color: const Color(0xFF2876B9),
                      ),
                    ),
                    Expanded(
                      child: _infoItem(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Rate / Litre',
                        value: '₹${customer.rate.toStringAsFixed(2)}',
                        color: const Color(0xFF168C73),
                      ),
                    ),
                  ],
                ),
                if (customer.address.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          customer.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF19323B),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // Empty state
  Widget _buildEmptyState() {
    final isSearching = _query.trim().isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 105,
              width: 105,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F3F5),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Icon(
                isSearching
                    ? Icons.search_off_rounded
                    : Icons.people_outline_rounded,
                size: 52,
                color: primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isSearching ? 'No Customers Found' : 'No Customers Yet',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF19323B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? 'Try searching with another name or mobile number.'
                  : 'Start managing your milk business by adding your first customer.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            if (!isSearching) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _addCustomer,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add First Customer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
