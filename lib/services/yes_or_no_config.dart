class YesOrNoConfig {
  const YesOrNoConfig._();

  // Fill these in with your Alibaba Cloud Bailian / DashScope settings.
  static const String baseUrl =
      'https://dashscope.aliyuncs.com/compatible-mode/v1';
  static const String apiKey = 'sk-19e45bad9e1c4e989f34fd02ab1a4884';
  static const String model = 'qwen-turbo-latest';

  static bool get isConfigured {
    return baseUrl.trim().isNotEmpty &&
        apiKey.trim().isNotEmpty &&
        model.trim().isNotEmpty;
  }
}
