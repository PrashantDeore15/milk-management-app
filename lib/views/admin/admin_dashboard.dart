import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_theme.dart';
import '../../services/firestore_data_service.dart';
import '../../services/user_session.dart';
import '../auth/login_screen.dart';
import 'milk_rates_screen.dart';
import '../bills/monthly_billing_screen.dart';
import '../customers/customer_list_screen.dart';
import '../daily_entry/daily_milk_entry_screen.dart';
import '../daily_entry/todays_milk_screen.dart';
import 'home_metric_detail_screen.dart';
import '../payments/payment_collection_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  static const _titles = ['Prashant Milk', 'Customers', 'Payments', 'Bills'];

  List<Widget> get _pages => [
    const _HomePage(),
    const CustomerListScreen(),
    const PaymentCollectionScreen(),
    const MonthlyBillingScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(82),
        child: AppBar(
          toolbarHeight: 82,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          iconTheme: const IconThemeData(color: Colors.white),
          flexibleSpace: Container(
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
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -25,
                  top: -45,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Positioned(
                  right: 75,
                  bottom: -65,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ],
            ),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedIndex == 0
                          ? 'Prashant Milk'
                          : _titles[_selectedIndex],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedIndex == 0
                          ? 'Fresh service, every day'
                          : 'Manage your business',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () {},
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      drawer: _buildDrawer(),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFE1EFF6))),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF16435B).withValues(alpha: .08),
              blurRadius: 16,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            height: 72,
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFDDF4FF),
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? const Color(0xFF168AAD) : Colors.black54,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                size: 22,
                color: selected ? const Color(0xFF168AAD) : Colors.black54,
              );
            }),
          ),
          child: NavigationBar(
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people_rounded),
                label: 'Customers',
              ),
              NavigationDestination(
                icon: Icon(Icons.payments_outlined),
                selectedIcon: Icon(Icons.payments_rounded),
                label: 'Payments',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Bills',
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFFF7FAFC),
      width: 300,
      elevation: 12,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(26),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Premium Profile Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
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
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -15,
                    top: -25,
                    child: Icon(
                      Icons.water_drop_rounded,
                      size: 125,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 65,
                        width: 65,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.6),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: Color(0xFF078C9E),
                          size: 37,
                        ),
                      ),
                      const SizedBox(height: 17),
                      const Text(
                        'Prashant Milk',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Fresh service, every day',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.17),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Milk Management',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Menu Heading
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MAIN MENU',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF91A4AE),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Navigation Items
            _drawerItem(Icons.home_rounded, 'Home', 0),
            _drawerItem(Icons.people_alt_rounded, 'Customers', 1),
            _drawerItem(Icons.payments_rounded, 'Payments', 2),
            _drawerItem(Icons.receipt_long_rounded, 'Bills', 3),

            const SizedBox(height: 12),

            // Settings Heading
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MANAGEMENT',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF91A4AE),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Milk Rates
            _drawerActionItem(
              icon: Icons.price_change_rounded,
              title: 'Milk Rates',
              subtitle: 'Manage milk prices',
              color: const Color(0xFF168AAD),
              onTap: () {
                Navigator.pop(context);
                _openMilkRates();
              },
            ),

            const Spacer(),

            // Logout Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                children: [
                  const Divider(
                    color: Color(0xFFE3EBEF),
                    height: 1,
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _confirmLogout,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEEE),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            color: Color(0xFFE05252),
                            size: 22,
                          ),
                          SizedBox(width: 13),
                          Expanded(
                            child: Text(
                              'Logout',
                              style: TextStyle(
                                color: Color(0xFFE05252),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Color(0xFFE05252),
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Prashant Milk • Version 1.0.0',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF9AABB3),
                      fontWeight: FontWeight.w500,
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

// Navigation item
  Widget _drawerItem(
      IconData icon,
      String label,
      int index,
      ) {
    final bool selected = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 4,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          setState(() => _selectedIndex = index);
          Navigator.pop(context);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFE0F5F3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            border: selected
                ? Border.all(
              color: const Color(0xFFB8E5DE),
            )
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: selected
                    ? const Color(0xFF078C9E)
                    : const Color(0xFF718792),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: selected
                        ? const Color(0xFF075E73)
                        : const Color(0xFF455A64),
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF078C9E),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

// Additional management item
  Widget _drawerActionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 3,
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF455A64),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black45,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: Colors.black38,
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (shouldLogout != true || !mounted) return;

    try {
      await FirebaseAuth.instance.signOut();
      UserSession.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not logout: $error')));
    }
  }

  Future<void> _openMilkRates() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const MilkRatesScreen()),
    );
    if (mounted) setState(() {});
  }

}

class _HomePage extends StatefulWidget {
  const _HomePage();

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  late DateTime _now;
  Timer? _clockTimer;
  bool _loadingStats = true;
  int _customerCount = 0;
  double _todayMilk = 0;
  double _monthlyBilling = 0;
  double _pendingAmount = 0;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _loadStats();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    try {
      final service = FirestoreDataService.instance;
      final now = DateTime.now();
      final today = DateFormat('yyyy-MM-dd').format(now);
      final monthStart = DateFormat('yyyy-MM-dd')
          .format(DateTime(now.year, now.month));
      final nextMonth = DateFormat('yyyy-MM-dd')
          .format(DateTime(now.year, now.month + 1));
      final billingMonth = DateFormat('yyyy-MM').format(now);

      final customers = await service.getCustomers();
      final todayEntries = await service.getMilkEntries(today);
      final todayMilk = todayEntries
          .where((row) => row['delivered'] == true || row['delivered'] == 1)
          .fold<double>(
            0,
            (sum, row) => sum + ((row['quantity'] as num?)?.toDouble() ?? 0),
          );
      // Query each active customer because Firestore entries are partitioned by customer.
      var monthlyMilk = 0.0;
      var pending = 0.0;
      for (final customer in customers) {
        final id = customer['id'].toString();
        final entries = await service.getMilkEntriesForPeriod(
          customerId: id,
          startDate: monthStart,
          endDate: nextMonth,
        );
        monthlyMilk += entries.fold<double>(
          0,
          (sum, row) =>
              sum +
              ((row['quantity'] as num?)?.toDouble() ?? 0) *
                  ((row['rate'] as num?)?.toDouble() ?? 0),
        );
        final previous = await service.getPreviousBills(id, billingMonth);
        final payments = await service.getPaymentsForPeriod(
          customerId: id,
          startDate: monthStart,
          endDate: nextMonth,
        );
        final extras = await service.getDailyProductsForPeriod(
          customerId: id,
          startDate: monthStart,
          endDate: nextMonth,
        );
        final previousDue = previous.isEmpty
            ? 0.0
            : service.unpaidPreviousDue(previous.first);
        final extraAmount = extras.fold<double>(
          0,
          (sum, row) =>
              sum +
              ((row['quantity'] as num?)?.toDouble() ?? 0) *
                  ((row['unit_price'] as num?)?.toDouble() ?? 0),
        );
        final milkAmount =
            entries.fold<double>(
              0,
              (sum, row) =>
                  sum +
                  ((row['quantity'] as num?)?.toDouble() ?? 0) *
                      ((row['rate'] as num?)?.toDouble() ?? 0),
            ) +
            extraAmount;
        monthlyMilk += extraAmount;
        final received = payments.fold<double>(
          0,
          (sum, row) => sum + ((row['amount'] as num?)?.toDouble() ?? 0),
        );
        final balance = previousDue + milkAmount + 60 - received;
        if (balance > 0) pending += balance;
      }

      if (!mounted) return;
      setState(() {
        _customerCount = customers.length;
        _todayMilk = todayMilk;
        _monthlyBilling = monthlyMilk + customers.length * 60;
        _pendingAmount = pending;
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadStats,
      color: const Color(0xFF078C9E),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Compact welcome card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF075E73),
                    Color(0xFF078C9E),
                    Color(0xFF35B8A8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF078C9E).withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 45,
                    width: 45,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.water_drop_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _greeting,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Welcome to Your Dashboard',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEE, dd MMM yyyy').format(_now),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white.withValues(alpha: 0.75),
                    size: 21,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // All business statistics grouped inside one card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE5EFF2)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF16435B).withValues(alpha: 0.055),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        height: 37,
                        width: 37,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5F7F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.analytics_rounded,
                          color: Color(0xFF078C9E),
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Business Overview',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF183B4E),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Your business at a glance',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.black45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh overview',
                        visualDensity: VisualDensity.compact,
                        onPressed: _loadStats,
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: Color(0xFF078C9E),
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  const Divider(height: 1, color: Color(0xFFEDF2F4)),
                  const SizedBox(height: 13),

                  // First row
                  Row(
                    children: [
                      Expanded(
                        child: _OverviewMetric(
                          title: 'Customers',
                          value: _loadingStats ? '...' : '$_customerCount',
                          caption: 'Active accounts',
                          icon: Icons.people_alt_rounded,
                          color: const Color(0xFF168AAD),
                        ),
                      ),
                      Container(
                        height: 62,
                        width: 1,
                        color: const Color(0xFFEDF2F4),
                      ),
                      Expanded(
                        child: _OverviewMetric(
                          title: "Today's Milk",
                          value: _loadingStats
                              ? '...'
                              : '${_todayMilk.toStringAsFixed(2)} L',
                          caption: 'Delivered today',
                          icon: Icons.water_drop_rounded,
                          color: const Color(0xFF2A9D8F),
                          onTap: () => _open(context, const TodaysMilkScreen()),
                        ),
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: Color(0xFFEDF2F4)),
                  ),

                  // Second row
                  Row(
                    children: [
                      Expanded(
                        child: _OverviewMetric(
                          title: 'Monthly Billing',
                          value: _loadingStats
                              ? '...'
                              : _money(_monthlyBilling),
                          caption: DateFormat('MMMM yyyy').format(_now),
                          icon: Icons.receipt_long_rounded,
                          color: const Color(0xFF8064B5),
                          onTap: () => _open(
                            context,
                            const HomeMetricDetailScreen(
                              metric: HomeMetric.monthlyBilling,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        height: 62,
                        width: 1,
                        color: const Color(0xFFEDF2F4),
                      ),
                      Expanded(
                        child: _OverviewMetric(
                          title: 'Pending Amount',
                          value: _loadingStats ? '...' : _money(_pendingAmount),
                          caption: 'To be collected',
                          icon: Icons.account_balance_wallet_rounded,
                          color: const Color(0xFFE58A23),
                          onTap: () => _open(
                            context,
                            const HomeMetricDetailScreen(
                              metric: HomeMetric.pendingAmount,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 23),

            // Quick actions
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF183B4E),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your daily activities',
              style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11),
            ),
            const SizedBox(height: 13),
            _QuickAction(
              width: double.infinity,
              icon: Icons.local_drink_rounded,
              title: 'Daily Milk Entry',
              subtitle: 'Manage today’s milk delivery & customer entries',
              color: const Color(0xFF35B8A8),
              onTap: () => _open(context, const DailyMilkEntryScreen()),
            ),
          ],
        ),
      ),
    );
  }

  String get _greeting {
    if (_now.hour < 12) return 'Good morning! 👋';
    if (_now.hour < 17) return 'Good afternoon! 👋';
    return 'Good evening! 👋';
  }

  String _money(double amount) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  ).format(amount);

  Future<void> _open(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _loadStats();
  }
}

class _OverviewMetric extends StatelessWidget {
  final String title;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _OverviewMetric({
    required this.title,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF557080),
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF183B4E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9, color: Colors.black45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _QuickAction extends StatelessWidget {
  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color color;

  const _QuickAction({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF075E73),
                  const Color(0xFF078C9E),
                  color,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF075E73)
                      .withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Decorative background circles
                Positioned(
                  right: -25,
                  top: -35,
                  child: Container(
                    height: 130,
                    width: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),

                Positioned(
                  right: 75,
                  bottom: -55,
                  child: Container(
                    height: 105,
                    width: 105,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      // Milk icon
                      Container(
                        height: 57,
                        width: 57,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.17),
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 31,
                        ),
                      ),

                      const SizedBox(width: 15),

                      // Card content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.17),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: const Text(
                                'QUICK ACTION',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),

                            const SizedBox(height: 5),

                            Text(
                              subtitle,
                              maxLines: 2,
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

                      const SizedBox(width: 10),

                      // Arrow
                      Container(
                        height: 37,
                        width: 37,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
