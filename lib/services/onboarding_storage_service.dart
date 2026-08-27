import 'package:shared_preferences/shared_preferences.dart';

class OnboardingStorageService {
  const OnboardingStorageService();

  static const completedStorageKey = 'lumi.onboarding.completed';

  Future<bool> isCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(completedStorageKey) ?? false;
  }

  Future<void> markCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    final wasSaved = await preferences.setBool(completedStorageKey, true);
    if (!wasSaved) {
      throw const OnboardingStorageException(
        'Não foi possível salvar a apresentação inicial.',
      );
    }
  }
}

class OnboardingStorageException implements Exception {
  const OnboardingStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}
