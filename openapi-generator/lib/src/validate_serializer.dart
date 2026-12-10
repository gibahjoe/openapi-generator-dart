import 'dart:convert';
import 'dart:io';

import 'package:openapi_generator_annotations/openapi_generator_annotations.dart';
import 'package:openapi_generator_cli/generator_config.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:source_gen/source_gen.dart' show InvalidGenerationSourceError;

void validateSerializer(
    Generator generator, AdditionalProperties? properties, File config) {
  if (properties is! DioProperties ||
      properties.serializationLibrary != DioSerializationLibrary.freezed) {
    return;
  }

  const guide = 'https://github.com/gibahjoe/openapi-generator-dart/blob/'
      'master/README.md#optional-generate-freezed-models-with-dio';
  if (generator != Generator.dio) {
    throw InvalidGenerationSourceError(
        'DioSerializationLibrary.freezed is not supported by $generator. '
        'Set generatorName: Generator.dio to generate Freezed models. See $guide');
  }

  final minimum = Version(7, 27, 0);
  final fix = 'Set "${ConfigKeys.openapiGeneratorVersion}": "$minimum" in '
      '${ConfigDefaults.configFileName}, or use DioSerializationLibrary.builtValue '
      'or DioSerializationLibrary.jsonSerializable instead. After changing only '
      'the JSON config, run "dart run build_runner clean" and rebuild. See $guide';
  Object? version = ConfigDefaults.openapiGeneratorVersion;
  try {
    if (config.existsSync()) {
      final json = jsonDecode(config.readAsStringSync());
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object');
      }
      version = json[ConfigKeys.openapiGeneratorVersion] ?? version;
    }
  } on FormatException catch (e) {
    throw InvalidGenerationSourceError(
        'Invalid ${config.path}: ${e.message}. $fix');
  } on FileSystemException catch (e) {
    throw InvalidGenerationSourceError(
        'Cannot read ${config.path}: ${e.message}. $fix');
  }

  if (version is String) {
    try {
      if (Version.parse(version) >= minimum) return;
    } on FormatException {
      // Unrecognized pins cannot establish compatibility.
    }
  }
  throw InvalidGenerationSourceError('DioSerializationLibrary.freezed requires '
      'OpenAPI Generator $minimum or later; configured version: $version. $fix');
}
