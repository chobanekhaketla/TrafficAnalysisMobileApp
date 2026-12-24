import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class AppConfig {
  static const String _baseUrlKey = 'baseUrl';
  static const String _apiKeyKey = 'apiKey';
  static const String _producerIdKey = 'producerId';
  static const String _cameraIdKey = 'cameraId';

  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    
    // Generate persistent producer ID on first launch
    if (!_prefs.containsKey(_producerIdKey)) {
      final uuid = const Uuid().v4();
      await _prefs.setString(_producerIdKey, 'flutter-mobile-$uuid');
    }
  }

  static String get baseUrl => _prefs.getString(_baseUrlKey) ?? 'http://192.168.1.50:5000';
  static Future<void> setBaseUrl(String value) => _prefs.setString(_baseUrlKey, value);

  static String get apiKey => _prefs.getString(_apiKeyKey) ?? 'dev-api-key-change-me';
  static Future<void> setApiKey(String value) => _prefs.setString(_apiKeyKey, value);

  static String get producerId => _prefs.getString(_producerIdKey)!;

  static String get cameraId => _prefs.getString(_cameraIdKey) ?? 'PHONE-FRONT-DOOR';
  static Future<void> setCameraId(String value) => _prefs.setString(_cameraIdKey, value);
}
