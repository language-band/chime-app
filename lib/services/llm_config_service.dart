import 'package:shared_preferences/shared_preferences.dart';

/// Persists and retrieves LLM configuration for the Yes/No card feature.
class LlmConfigService {
  LlmConfigService(this._sharedPreferences);

  static const _baseUrlKey = 'chime.llm.base_url';
  static const _apiKeyKey = 'chime.llm.api_key';
  static const _modelKey = 'chime.llm.model';

  /// Default placeholder values — replace with real values in settings UI.
  static const String _defaultBaseUrl = 'https://api.example.com/v1';
  static const String _defaultApiKey = '';
  static const String _defaultModel = 'gpt-4o-mini';

  final SharedPreferences _sharedPreferences;

  String get baseUrl =>
      _sharedPreferences.getString(_baseUrlKey) ?? _defaultBaseUrl;

  String get apiKey =>
      _sharedPreferences.getString(_apiKeyKey) ?? _defaultApiKey;

  String get model =>
      _sharedPreferences.getString(_modelKey) ?? _defaultModel;

  bool get isConfigured =>
      baseUrl.isNotEmpty &&
      baseUrl != _defaultBaseUrl &&
      apiKey.isNotEmpty &&
      model.isNotEmpty;

  Future<void> load() async {
    // SharedPreferences are already loaded; values are read directly.
  }

  Future<void> save({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) async {
    await _sharedPreferences.setString(_baseUrlKey, baseUrl);
    await _sharedPreferences.setString(_apiKeyKey, apiKey);
    await _sharedPreferences.setString(_modelKey, model);
  }

  LlmConfigData toData() {
    return LlmConfigData(
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
    );
  }
}

/// Immutable LLM configuration data.
class LlmConfigData {
  const LlmConfigData({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
  });

  final String baseUrl;
  final String apiKey;
  final String model;
}
