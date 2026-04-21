class ConfigService {
  // 1. Get your key from: https://aistudio.google.com/
  // 2. Paste it in the 'defaultValue' below or pass it via terminal:
  //    flutter run --dart-define=GEMINI_API_KEY=your_key_here
  static const String _geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'AIzaSyBUGZ_hgKLhgINVjX91w-P3vdWq3p-H5aw', // 👈 PASTE YOUR REAL KEY HERE
  );

  static String get geminiApiKey => _geminiApiKey;

  static const Duration apiTimeout = Duration(seconds: 20);
  static const int maxImageSizeBytes = 10 * 1024 * 1024; // 10MB
}