/// Default configuration values
class ConfigDefaults {
  static const configFileName = 'openapi_generator_config.json';
  static const openapiGeneratorVersion = '7.17.0';
  static const additionalCommands = '';
  static const downloadUrlOverride = null;
  static const jarCacheDir = '.dart_tool/openapi_generator_cache';
  static const customGeneratorUrls = <String>[
    'https://repo1.maven.org/maven2/com/bluetrainsoftware/maven/openapi-dart-generator/7.2/openapi-dart-generator-7.2.jar'
  ];
}

/// Configuration keys as static constants
class ConfigKeys {
  /// Absolute path to the Java executable; null or omitted uses java on PATH.
  static const javaExecutable = 'javaExecutable';
  static const openapiGeneratorVersion = 'openapiGeneratorVersion';
  static const additionalCommands = 'additionalCommands';
  static const downloadUrlOverride = 'downloadUrlOverride';
  static const jarCachePath = 'jarCacheDir';
  static const customGeneratorUrls = 'customGeneratorUrls';
}
