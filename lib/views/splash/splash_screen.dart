
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/user_session.dart';
import '../../services/legacy_data_migration.dart';
import '../admin/admin_dashboard.dart';
import '../auth/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Color primary = Color(0xFF075E73);
  static const Color secondary = Color(0xFF078C9E);
  static const Color accent = Color(0xFF35B8A8);

  Timer? _timer;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.75,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();

    _timer = Timer(
      const Duration(seconds: 2),
      _openNextScreen,
    );
  }

  Future<void> _openNextScreen() async {
    Widget destination = const LoginScreen();

    try {
      if (FirebaseAuth.instance.currentUser != null) {
        final validProfile = await UserSession.load();

        if (validProfile) {
          try {
            await LegacyDataMigration.run();
          } catch (_) {
            // Retry migration on the next launch.
          }

          destination = const AdminDashboard();
        } else {
          await FirebaseAuth.instance.signOut();
          UserSession.clear();
        }
      }
    } catch (_) {
      // Return to login if profile verification fails.
      await FirebaseAuth.instance.signOut();
      UserSession.clear();
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => destination,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF064B60),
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
            // Decorative background circles
            Positioned(
              top: -90,
              right: -75,
              child: _backgroundCircle(230),
            ),
            Positioned(
              top: 230,
              left: -110,
              child: _backgroundCircle(200),
            ),
            Positioned(
              bottom: -110,
              right: -60,
              child: _backgroundCircle(260),
            ),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 25,
                  ),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),

                        // App Logo
                        ScaleTransition(
                          scale: _scaleAnimation,
                          child: Container(
                            height: 125,
                            width: 125,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(35),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.17,
                                  ),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  height: 105,
                                  width: 105,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F6F5),
                                    borderRadius:
                                    BorderRadius.circular(28),
                                  ),
                                ),
                                const Icon(
                                  Icons.water_drop_rounded,
                                  size: 76,
                                  color: secondary,
                                ),
                                Positioned(
                                  bottom: 20,
                                  right: 22,
                                  child: Container(
                                    height: 17,
                                    width: 17,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // App Name
                        const Text(
                          'PRASHANT MILK',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Tagline
                        Text(
                          'Smart Milk Delivery & Billing',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(
                              alpha: 0.85,
                            ),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.4,
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Small decorative line
                        Container(
                          height: 3,
                          width: 55,
                          decoration: BoxDecoration(
                            color: const Color(0xFF8DE4D5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        const SizedBox(height: 38),

                        // Loading indicator
                        SizedBox(
                          height: 32,
                          width: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor:
                            const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                          ),
                        ),

                        const SizedBox(height: 17),

                        Text(
                          'Preparing your dashboard...',
                          style: TextStyle(
                            color: Colors.white.withValues(
                              alpha: 0.85,
                            ),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        const SizedBox(height: 75),

                        // Bottom branding
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.water_drop_rounded,
                              color: Color(0xFFB6E9DF),
                              size: 14,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'FRESH MILK  •  TRUSTED SERVICE',
                              style: TextStyle(
                                color: Colors.white.withValues(
                                  alpha: 0.85,
                                ),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        Text(
                          'QUALITY  •  CARE  •  TRUST',
                          style: TextStyle(
                            color: Colors.white.withValues(
                              alpha: 0.55,
                            ),
                            fontSize: 9,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backgroundCircle(double size) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.045),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.07),
          width: 1.2,
        ),
      ),
    );
  }
}
