import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  static Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
  }

  static Future<void> logAppOpen() async {
    await _analytics.logAppOpen();
  }

  static Future<void> logGlucoseEntry({
    required double value,
    required String unit,
  }) async {
    await _analytics.logEvent(
      name: 'log_glucose',
      parameters: {'value': value, 'unit': unit},
    );
  }

  static Future<void> logInsulinEntry({
    required double units,
    required String type,
  }) async {
    await _analytics.logEvent(
      name: 'log_insulin',
      parameters: {'units': units, 'type': type},
    );
  }

  static Future<void> logMealEntry({
    required double carbs,
    required String mealType,
  }) async {
    await _analytics.logEvent(
      name: 'log_meal',
      parameters: {'carbs': carbs, 'meal_type': mealType},
    );
  }

  static Future<void> logSignIn(String method) async {
    await _analytics.logLogin(loginMethod: method);
  }

  static Future<void> logSignUp(String method) async {
    await _analytics.logSignUp(signUpMethod: method);
  }

  static Future<void> logFeatureUsed(String featureName) async {
    await _analytics.logEvent(
      name: 'feature_used',
      parameters: {'feature_name': featureName},
    );
  }

  static Future<void> logAiCoachInteraction() async {
    await _analytics.logEvent(name: 'ai_coach_interaction');
  }

  static Future<void> logExport(String format) async {
    await _analytics.logEvent(
      name: 'export_data',
      parameters: {'format': format},
    );
  }

  static Future<void> setDiabetesType(String type) async {
    await _analytics.setUserProperty(name: 'diabetes_type', value: type);
  }
}
