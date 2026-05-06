import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'login_screen.dart';
import 'signup_screen.dart';
import 'dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: EggIncubatorApp()));
}

/// =====================
/// APP
/// =====================
class EggIncubatorApp extends StatelessWidget {
  const EggIncubatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Egg Incubator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/dashboard': (_) => const DashboardScreen(),
      },
    );
  }
}

/// =====================
/// THEME
/// =====================
class AppTheme {
  static const _bg = Color(0xFF07130F);
  static const _card = Color(0xFF10241E);
  static const _primary = Color(0xFF14B88A);
  static const _secondary = Color(0xFF2BD4A7);

  static ThemeData get darkTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: _primary,
      brightness: Brightness.dark,
      primary: _primary,
      secondary: _secondary,
      surface: _card,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: _bg,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0D1C18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _primary, width: 1.2),
        ),
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      ),
      cardTheme: CardThemeData(
        color: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF11241E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(color: Colors.white),
      ),
    );
  }
}

/// =====================
/// MODEL
/// =====================
class IncubatorData {
  final double temperature;
  final double humidity;

  final bool relayOn;
  final bool trayTimerEnabled;

  final double temperatureThreshold;
  final double humidityThreshold;

  final bool tempRelayOn;
  final bool humidityRelayOn;

  final int lastTrayMoveAt;
  final bool deviceOnline;
  final int updatedAt;

  const IncubatorData({
    required this.temperature,
    required this.humidity,
    required this.relayOn,
    required this.trayTimerEnabled,
    required this.temperatureThreshold,
    required this.humidityThreshold,
    required this.tempRelayOn,
    required this.humidityRelayOn,
    required this.lastTrayMoveAt,
    required this.deviceOnline,
    required this.updatedAt,
  });

  static double _toDouble(dynamic value, [double defaultValue = 0.0]) {
    if (value == null) return defaultValue;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  static int _toInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is num) return value.toInt();
    if (value is String) {
      final parsedInt = int.tryParse(value);
      if (parsedInt != null) return parsedInt;
      final parsedDouble = double.tryParse(value);
      if (parsedDouble != null) return parsedDouble.round();
    }
    return defaultValue;
  }

  static bool _toBool(dynamic value, [bool defaultValue = false]) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1') return true;
      if (v == 'false' || v == '0') return false;
    }
    return defaultValue;
  }

  factory IncubatorData.fromMap(Map<dynamic, dynamic>? map) {
    final m = map ?? {};

    return IncubatorData(
      temperature: _toDouble(m['temperature']),
      humidity: _toDouble(m['humidity']),
      relayOn: _toBool(m['relayOn']),
      trayTimerEnabled: _toBool(m['trayTimerEnabled']),
      temperatureThreshold: _toDouble(m['temperatureThreshold'], 37.5),
      humidityThreshold: _toDouble(m['humidityThreshold'], 60.0),
      tempRelayOn: _toBool(m['tempRelayOn']),
      humidityRelayOn: _toBool(m['humidityRelayOn']),
      lastTrayMoveAt: _toInt(m['lastTrayMoveAt'], 0),
      deviceOnline: _toBool(m['deviceOnline']),
      updatedAt: _toInt(m['updatedAt'], 0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'temperature': temperature,
      'humidity': humidity,
      'relayOn': relayOn,
      'trayTimerEnabled': trayTimerEnabled,
      'temperatureThreshold': temperatureThreshold,
      'humidityThreshold': humidityThreshold,
      'tempRelayOn': tempRelayOn,
      'humidityRelayOn': humidityRelayOn,
      'lastTrayMoveAt': lastTrayMoveAt,
      'deviceOnline': deviceOnline,
      'updatedAt': updatedAt,
    };
  }
}

/// =====================
/// SERVICES
/// =====================
class AuthService {
  final FirebaseAuth _auth;
  final FirebaseDatabase _db;

  AuthService(this._auth, this._db);

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );

    final uid = cred.user!.uid;

    await _db.ref('users/$uid').set({
      'name': name.trim(),
      'email': email.trim(),
      'createdAt': ServerValue.timestamp,
    });

    final incubatorRef = _db.ref('incubator');
    final incubatorSnap = await incubatorRef.get();

    if (!incubatorSnap.exists) {
      await incubatorRef.set({
        'temperature': 0,
        'humidity': 0,
        'relayOn': false,
        'trayTimerEnabled': false,
        'temperatureThreshold': 37.5,
        'humidityThreshold': 60.0,
        'tempRelayOn': false,
        'humidityRelayOn': false,
        'lastTrayMoveAt': 0,
        'deviceOnline': false,
        'updatedAt': ServerValue.timestamp,
      });
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}

class IncubatorService {
  final FirebaseDatabase _db;

  IncubatorService(this._db);

  DatabaseReference get _ref => _db.ref('incubator');

  Stream<IncubatorData> streamIncubatorData() {
    return _ref.onValue.map((event) {
      final raw = event.snapshot.value;

      if (raw == null) {
        return IncubatorData.fromMap(null);
      }

      if (raw is Map) {
        return IncubatorData.fromMap(Map<dynamic, dynamic>.from(raw));
      }

      return IncubatorData.fromMap(null);
    });
  }

  Future<IncubatorData?> fetchOnce() async {
    final snap = await _ref.get();

    if (!snap.exists || snap.value == null) {
      return IncubatorData.fromMap(null);
    }

    final raw = snap.value;
    if (raw is Map) {
      return IncubatorData.fromMap(Map<dynamic, dynamic>.from(raw));
    }

    return IncubatorData.fromMap(null);
  }

  Future<void> updateRelay(bool value) async {
    await _ref.update({
      'relayOn': value,
      'updatedAt': ServerValue.timestamp,
    });
  }

  Future<void> updateTrayTimer(bool value) async {
    await _ref.update({
      'trayTimerEnabled': value,
      'updatedAt': ServerValue.timestamp,
    });
  }

  Future<void> updateTemperatureThreshold(double value) async {
    await _ref.update({
      'temperatureThreshold': double.parse(value.toStringAsFixed(1)),
      'updatedAt': ServerValue.timestamp,
    });
  }

  Future<void> updateHumidityThreshold(double value) async {
    await _ref.update({
      'humidityThreshold': double.parse(value.toStringAsFixed(1)),
      'updatedAt': ServerValue.timestamp,
    });
  }
}

/// =====================
/// PROVIDERS
/// =====================
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseDatabaseProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instance;
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.read(firebaseAuthProvider),
    ref.read(firebaseDatabaseProvider),
  );
});

final incubatorServiceProvider = Provider<IncubatorService>((ref) {
  return IncubatorService(ref.read(firebaseDatabaseProvider));
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.read(authServiceProvider).authStateChanges();
});

final incubatorStreamProvider = StreamProvider<IncubatorData>((ref) {
  return ref.read(incubatorServiceProvider).streamIncubatorData();
});

/// =====================
/// SPLASH / AUTH GATE
/// =====================
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      final auth = ref.read(firebaseAuthProvider).currentUser;
      Navigator.of(context).pushReplacementNamed(
        auth == null ? '/login' : '/dashboard',
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  BoxDecoration _bg() {
    return const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Color(0xFF04110C),
          Color(0xFF0A1E18),
          Color(0xFF102C24),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: _bg(),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF14B88A), Color(0xFF2BD4A7)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF14B88A).withOpacity(0.35),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.egg_alt_rounded,
                    size: 54,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Egg Incubator',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Monitoring & Tray Control System',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.72),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}