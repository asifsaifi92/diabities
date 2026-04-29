import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'providers/tracker_provider.dart';
import 'providers/instructor_provider.dart';
import 'providers/settings_provider.dart';
import 'services/google_auth_service.dart';
import 'services/notification_service.dart';
import 'services/analytics_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/splash_screen.dart';
import 'screens/disclaimer_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/instructor_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/history_screen.dart';
import 'screens/more_screen.dart';
import 'utils/app_theme.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await MobileAds.instance.initialize();
  await NotificationService.initialize();
  await NotificationService.requestPermission();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: DT.bg1,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DiabetesTrackerApp());
}

class DiabetesTrackerApp extends StatelessWidget {
  const DiabetesTrackerApp({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => TrackerProvider()..loadData()),
      ChangeNotifierProvider(create: (_) => InstructorProvider()..initialize()),
      ChangeNotifierProvider(create: (_) => GoogleAuthService()..initialize()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()..initialize()),
    ],
    child: MaterialApp(
      title: 'GlucoAI: Diabetes Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      navigatorObservers: [AnalyticsService.observer],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('es'),
        Locale('pt'),
        Locale('ar'),
        Locale('hi'),
      ],
      home: const _AppRoot(),
    ),
  );
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();
  @override State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> with SingleTickerProviderStateMixin {
  bool _showSplash        = true;
  bool _disclaimerAccepted = true;
  bool _signInDone        = false;
  bool _onboardingDone    = true;
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeOut;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeOut  = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut)
        .drive(Tween(begin: 1.0, end: 0.0));
    _checkState();
  }

  Future<void> _checkState() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool('disclaimer_accepted') ?? false;
    final signedIn = prefs.getBool('google_signed_in')       ?? false;
    final skipped  = prefs.getBool('google_sign_in_skipped') ?? false;
    final onboarded = prefs.getBool('onboarding_complete')   ?? false;
    final lastLogMs = prefs.getInt('last_log_timestamp');
    final lastSentMs = prefs.getInt('re_engagement_sent_ms');
    if (lastLogMs != null && (signedIn || skipped)) {
      final lastLog = DateTime.fromMillisecondsSinceEpoch(lastLogMs);
      final sentRecently = lastSentMs != null &&
          DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastSentMs)).inDays < 2;
      if (!sentRecently && DateTime.now().difference(lastLog).inDays >= 2) {
        NotificationService.showReEngagement();
        await prefs.setInt('re_engagement_sent_ms', DateTime.now().millisecondsSinceEpoch);
      }
    }
    if (mounted) setState(() {
      _disclaimerAccepted = accepted;
      _signInDone = signedIn || skipped;
      _onboardingDone = onboarded;
    });
  }

  @override void dispose() { _fadeCtrl.dispose(); super.dispose(); }

  Future<void> _onSplashComplete() async {
    await _fadeCtrl.forward();
    if (mounted) setState(() => _showSplash = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return Stack(children: [
        const MainNavigation(),
        AnimatedBuilder(
          animation: _fadeOut,
          builder: (_, child) => Opacity(opacity: _fadeOut.value, child: child),
          child: SplashScreen(onComplete: _onSplashComplete),
        ),
      ]);
    }
    if (!_disclaimerAccepted) {
      return DisclaimerScreen(onAccepted: () => setState(() => _disclaimerAccepted = true));
    }
    if (!_signInDone) {
      return SignInScreen(onDone: () => setState(() => _signInDone = true));
    }
    if (!_onboardingDone) {
      return OnboardingScreen(onDone: () => setState(() => _onboardingDone = true));
    }
    return const MainNavigation();
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _idx = 0;

  static const _screens = [
    DashboardScreen(),
    InstructorScreen(),
    AnalyticsScreen(),
    HistoryScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: DT.bg0,
      body: IndexedStack(index: _idx, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: DT.border, width: 1)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 20),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _idx,
          onDestinationSelected: (i) => setState(() => _idx = i),
          height: 64,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined),      selectedIcon: const Icon(Icons.home_rounded),       label: l10n.navHome),
            NavigationDestination(icon: const Icon(Icons.psychology_outlined), selectedIcon: const Icon(Icons.psychology_rounded),  label: l10n.navCoach),
            NavigationDestination(icon: const Icon(Icons.analytics_outlined),  selectedIcon: const Icon(Icons.analytics_rounded),   label: l10n.navInsights),
            NavigationDestination(icon: const Icon(Icons.history_outlined),    selectedIcon: const Icon(Icons.history_rounded),     label: l10n.navHistory),
            NavigationDestination(icon: const Icon(Icons.grid_view_outlined),  selectedIcon: const Icon(Icons.grid_view_rounded),   label: l10n.navMore),
          ],
        ),
      ),
    );
  }
}
