import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';

class Openapi {
  /// Additional properties to pass to the compiler (CSV)
  ///
  /// --additional-properties
  final AdditionalProperties? additionalProperties;

  // /// Allows you to customize how inline schemas are handled or named
  // ///
  // /// --inline-schema-options
  // final InlineSchemaOptions? inlineSchemaOptions;

  /// The package of the api. defaults to lib.api
  ///
  /// --api-package
  final String? apiPackage;

  /// Provides the access information to the input spec file.
  ///
  /// For use with useNextGen.
  ///
  /// The next generation of the OAS spec file information. Allows for local and
  /// remote spec files.
  ///
  /// This version of the spec file configuration allows for custom authorization
  /// to be applied to the fetch request when the spec file is in a remote
  /// location. There is also special handling for when the spec file lives within
  /// AWS.
  final InputSpec inputSpec;

  /// folder containing the template files
  ///
  /// You can read more about templating here
  /// https://github.com/OpenAPITools/openapi-generator/blob/master/docs/templating.md
  /// -t
  final String? templateDirectory;

  /// Generator to use (dart|dart2-api|dart-jaguar|dart-dio)
  ///
  /// -g, --generator-name
  final Generator generatorName;

  ///  Where to write the generated files (current dir by default)
  ///
  ///  -o, --output
  final String? outputDirectory;

  /// Defines whether the output directory should be cleaned up before generating the output.
  ///
  /// e.g [''], ['lib/src']
  final List<String>? cleanSubOutputDirectory;

  /// When set to `true`, the entire [outputDirectory] is deleted before
  /// generation runs. This gives you a clean slate on every build, removing
  /// stale generated files that the openapi-generator no longer produces.
  ///
  /// Defaults to `false`.
  final bool cleanOutputDirectory;

  /// Skips the default behavior of validating an input specification.
  ///
  /// --skip-validate-spec
  final bool? skipSpecValidation;

  /// Add reserved words mappings as reservedWord=replacement format.
  /// It is supported by the dart2-api and dart-dio generator.
  ///
  /// --reserved-words-mappings
  final Map<String, String>? reservedWordsMappings;

  /// if set to true, flutter pub get will be run on the [outputDirectory] after the code has been generated.
  /// Defaults to true for backwards compatibility
  final bool? fetchDependencies;

  ///if set to true, source gen will be run on the output of openapi-generator
  ///Defaults to true
  final bool? runSourceGenOnOutput;

  ///  sets mappings between OpenAPI spec types and generated code types in
  ///  the format of OpenAPIType=generatedType,OpenAPIType=generatedType.
  ///  For example: array=List,map=Map,string=String. You can also have
  ///  multiple occurrences of this option. To map a specified format, use
  ///  type+format, e.g. string+password=EncryptedString will map `type:
  ///  string, format: password` to `EncryptedString`.
  ///
  ///   --type-mappings
  final Map<String, String>? typeMappings;

  /// a map to store the mapping between property name and the name provided by the user
  ///
  ///  specifies mappings between the property name and the new name in the format
  ///  of property_a=firstProperty,property_b=secondProperty.
  ///  [HTTP](https://openapi-generator.tech/docs/customization/#name-mapping)

  ///   --name-mappings
  final Map<String, String>? nameMappings;

  ///  Specifies mappings between the enum name and the new name in the
  ///  format of enum_name=AnotherName,enum_name2=OtherName2. You can also
  ///  have multiple occurrences of this option.

  ///  --enum-name-mappings
  final Map<String, String>? enumNameMappings;

  /// specifies mappings between a given class and the import that should
  /// be used for that class in the format of type=import,type=import. You
  /// can also have multiple occurrences of this option.
  ///
  /// --import-mappings
  ///
  /// e.g {'OffsetDate': 'package:time_machine/time_machine.dart'}
  final Map<String, String>? importMappings;

  /// Inline schemas are created as separate schemas automatically and the
  /// auto-generated schema name may not look good to everyone. One can customize
  /// the name using the title field or the inlineSchemaNameMapping option.
  ///
  /// --inline-schema-name-mappings
  ///
  /// e.g {'inline_object_2': 'SomethingMapped'}
  final Map<String, String>? inlineSchemaNameMappings;

  /// The path where to store the cached copy of the specification.
  ///
  /// If you have more than one spec file, you can use this to cache them separately otherwise they will all be cached
  /// in the exact same file which means only the last spec that was processed with end up being cached.
  ///
  /// e.g .dart_tool/spec/specA.json
  final String? cachePath;

  /// Use a custom pubspec when running the generator.
  final String? projectPubspecPath;

  /// Include in depth logging output from run commands.
  final bool debugLogging;

  /// If `true`, the annotated file will be modified after code generation completes.
  ///
  /// This is a workaround to ensure this library runs every time you execute the `build_runner` command.
  ///
  /// **Why modify the file?**
  ///
  /// `build_runner` only processes files that have changed since the last run. By modifying the file, you
  /// force `build_runner` to recognize it as changed and re-run the generation process.
  ///
  /// Note: Setting this to `true` can lead to merge conflicts in team environments,
  /// as each developer may end up modifying the annotated file.
  ///
  ///
  /// Defaults to [false].
  final bool forceAlwaysRun;

  const Openapi({
    this.additionalProperties,
    this.skipSpecValidation = false,
    required this.inputSpec,
    this.templateDirectory,
    required this.generatorName,
    this.outputDirectory,
    this.cleanSubOutputDirectory,
    this.cleanOutputDirectory = false,
    this.typeMappings,
    this.nameMappings,
    this.enumNameMappings,
    this.importMappings,
    this.reservedWordsMappings,
    this.inlineSchemaNameMappings,
    // this.inlineSchemaOptions,
    this.apiPackage,
    this.fetchDependencies = true,
    this.runSourceGenOnOutput = true,
    this.cachePath,
    this.projectPubspecPath,
    this.debugLogging = false,
    this.forceAlwaysRun = false,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('@Openapi(');
    if (additionalProperties != null) {
      buffer.writeln('  additionalProperties: $additionalProperties,');
    }
    if (apiPackage != null) {
      buffer.writeln('  apiPackage: "$apiPackage",');
    }
    buffer.writeln('  inputSpec: $inputSpec,');
    if (templateDirectory != null) {
      buffer.writeln('  templateDirectory: "$templateDirectory",');
    }
    buffer.writeln('  generatorName: $generatorName,');
    if (outputDirectory != null) {
      buffer.writeln('  outputDirectory: "$outputDirectory",');
    }
    if (cleanSubOutputDirectory != null) {
      buffer.writeln(
          '  cleanSubOutputDirectory: ["${cleanSubOutputDirectory!.join('", "')}"],');
    }
    if (cleanOutputDirectory) {
      buffer.writeln('  cleanOutputDirectory: $cleanOutputDirectory,');
    }
    if (skipSpecValidation != null) {
      buffer.writeln('  skipSpecValidation: $skipSpecValidation,');
    }
    if (reservedWordsMappings != null) {
      buffer.writeln(
          '  reservedWordsMappings: ${reservedWordsMappings.toString()},');
    }
    if (fetchDependencies != null) {
      buffer.writeln('  fetchDependencies: $fetchDependencies,');
    }
    if (runSourceGenOnOutput != null) {
      buffer.writeln('  runSourceGenOnOutput: $runSourceGenOnOutput,');
    }
    if (typeMappings != null) {
      buffer.writeln('  typeMappings: ${_formatMap(typeMappings!)},');
    }
    if (nameMappings != null) {
      buffer.writeln('  nameMappings: ${_formatMap(nameMappings!)},');
    }
    if (enumNameMappings != null) {
      buffer.writeln('  enumNameMappings: ${_formatMap(enumNameMappings!)},');
    }
    if (importMappings != null) {
      buffer.writeln('  importMappings: ${_formatMap(importMappings!)},');
    }
    if (inlineSchemaNameMappings != null) {
      buffer.writeln(
          '  inlineSchemaNameMappings: ${_formatMap(inlineSchemaNameMappings!)},');
    }
    if (cachePath != null) {
      buffer.writeln('  cachePath: "$cachePath",');
    }
    if (projectPubspecPath != null) {
      buffer.writeln('  projectPubspecPath: "$projectPubspecPath",');
    }
    buffer.writeln('  debugLogging: $debugLogging,');
    buffer.writeln('  forceAlwaysRun: $forceAlwaysRun,');
    buffer.write(')');
    return buffer.toString();
  }
}

String _formatMap(Map<String, String> map) {
  final buffer = StringBuffer();
  buffer.write('{');
  buffer.writeAll(
      map.entries.map((entry) => "'${entry.key}':'${entry.value}'"), ', ');
  buffer.write('}');
  return buffer.toString();
}

class OpenApiTest {
  const OpenApiTest();
}

/// Provides the input spec file to be used.
///
/// Provides the location of the input spec file to be used by the generator.
/// Includes the option to use the default json or yaml paths.
class InputSpec {
  final String path;

  const InputSpec({required this.path});

  const InputSpec.json() : this(path: 'openapi.json');

  const InputSpec.yaml({bool shortExtension = false})
      : this(path: 'openapi.y${shortExtension ? '' : 'a'}ml');

  InputSpec.fromMap(Map<String, dynamic> map) : this(path: map['path']);

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('InputSpec(');
    buffer.writeln('  path: "$path"');
    buffer.write(')');
    return buffer.toString();
  }
}

/// Provides the location for the remote specification.
///
/// Provides basic support for fetching remote specification files hidden behind
/// an authenticated endpoint.
///
/// By default when no [url] is provided a default [Uri.http] to
/// localhost:8080/ is used.
///
/// This contains authentication information for fetching the OAS spec ONLY. This
/// does not apply security to the entry points defined in the OAS spec.
class RemoteSpec extends InputSpec {
  final RemoteSpecHeaderDelegate headerDelegate;

  const RemoteSpec({
    required String path,
    this.headerDelegate = const RemoteSpecHeaderDelegate(),
  }) : super(path: path);

  const RemoteSpec.empty() : this(path: 'http://localhost:8080/');

  Uri get url => Uri.parse(path);

  RemoteSpec.fromMap(Map<String, dynamic> map)
      : headerDelegate =
            map['headerDelegate'] ?? const RemoteSpecHeaderDelegate(),
        super.fromMap(map);

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('RemoteSpec(');
    buffer.writeln('  path: "$path",');
    buffer.writeln('  headerDelegate: $headerDelegate');
    buffer.write(')');
    return buffer.toString();
  }
}

/// Default [RemoteSpecHeaderDelegate] used when retrieving a remote OAS spec.
class RemoteSpecHeaderDelegate {
  const RemoteSpecHeaderDelegate();

  Map<String, String>? header() => null;

  RemoteSpecHeaderDelegate.fromMap(Map<String, dynamic> map) : this();

  @override
  String toString() => 'RemoteSpecHeaderDelegate()';
}

/// Indicates whether or not the spec file live within AWS.
///
/// Since AWS handles the authentication header differently, we need to inform
/// the builder to include the alternate auth header.
///
/// This currently only supports AWS Object GET.
///
/// This contains authentication information for fetching the OAS spec ONLY. This
/// does not apply security to the entry points defined in the OAS spec.
///
/// This delegate makes the assumption that the AWS credentials to be used are
/// provided by the environment and are not empty.
class AWSRemoteSpecHeaderDelegate extends RemoteSpecHeaderDelegate {
  /// The [bucket] where the OAS spec is stored within AWS.
  final String bucket;
  final String? accessKeyId;
  final String? secretAccessKey;

  const AWSRemoteSpecHeaderDelegate({
    required this.bucket,
    this.secretAccessKey,
    this.accessKeyId,
  }) : super();

  AWSRemoteSpecHeaderDelegate.fromMap(Map<String, dynamic> map)
      : bucket = map['bucket'],
        accessKeyId = map['accessKeyId'],
        secretAccessKey = map['secretAccessKey'],
        super.fromMap(map);

  /// Generates the [header] map used within the GET request.
  ///
  /// Assumes that the user's auth AWS credentials
  @override
  Map<String, String>? header({
    String? path,
  }) {
    if (!(path != null && path.isNotEmpty)) {
      throw AssertionError('The path to the OAS spec should be provided');
    }

    // Use the provided credentials to the constructor, if any, otherwise
    // fallback to the environment values or throw.
    final accessKey = accessKeyId ?? Platform.environment['AWS_ACCESS_KEY_ID'];
    final secretKey =
        secretAccessKey ?? Platform.environment['AWS_SECRET_ACCESS_KEY'];
    if ((accessKey == null || accessKey.isEmpty) ||
        (secretKey == null || secretKey.isEmpty)) {
      throw AssertionError(
          'AWS_SECRET_KEY_ID & AWS_SECRET_ACCESS_KEY should be defined and not empty or they should be provided in the delegate constructor.');
    }

    final now = DateTime.now();

    return {
      'Authorization': authHeaderContent(
        now: now,
        bucket: bucket,
        path: path,
        accessKeyId: accessKey,
        secretAccessKey: secretKey,
      ),
      'x-amz-date': now.toIso8601String(),
    };
  }

  /// The [Authentication] header content.
  ///
  /// This builds the Authorization header content format used by AWS.
  @visibleForTesting
  String authHeaderContent({
    required DateTime now,
    required String bucket,
    required String path,
    required String accessKeyId,
    required String secretAccessKey,
  }) {
    // https://docs.aws.amazon.com/AmazonS3/latest/userguide/RESTAuthentication.html#RESTAuthenticationExamples
    String toSign = [
      'GET',
      '',
      '',
      now.toIso8601String(),
      '/$bucket/$path',
    ].join('\n');

    final utf8AKey = utf8.encode(secretAccessKey);
    final utf8ToSign = utf8.encode(toSign);

    final signature =
        base64Encode(Hmac(sha1, utf8AKey).convert(utf8ToSign).bytes);
    return 'AWS $accessKeyId:$signature';
  }
}

class AdditionalProperties {
  /// Generate `Optional<T>` fields to distinguish omitted values from explicit
  /// nulls in Dart and Dart-Dio (upstream 7.21.0+). Omit to use upstream defaults.
  final bool? useOptional;

  /// Limit [useOptional] to PATCH request models. For Dart-Dio with built_value,
  /// use upstream 7.25.0+ for correct PATCH serialization.
  final bool? patchOnly;

  /// Generate final fields and `copyWith` in plain Dart models (upstream 7.24.0+).
  final bool? useFinalProperties;

  ///  toggles whether unicode identifiers are allowed in names or not, default is false
  final bool? allowUnicodeIdentifiers;

  /// Whether to ensure parameter names are unique in an operation (rename parameters that are not).
  final bool? ensureUniqueParams;

  /// Add form or body parameters to the beginning of the parameter list.
  final bool? prependFormOrBodyParameters;

  ///	Author name in generated pubspec
  final String? pubAuthor;

  /// 	Email address of the author in generated pubspec
  final String? pubAuthorEmail;

  ///	Description in generated pubspec
  final String? pubDescription;

  ///	Homepage in generated pubspec
  final String? pubHomepage;

  ///	Name in generated pubspec
  final String? pubName;

  /// Version in generated pubspec
  final String? pubVersion;

  /// Publish to in generated pubspec
  final String? pubPublishTo;

  /// Sort model properties to place required parameters before optional parameters.
  final bool? sortModelPropertiesByRequiredFlag;

  /// Sort method arguments to place required parameters before optional parameters.
  final bool? sortParamsByRequiredFlag;

  /// Source folder for generated code
  final String? sourceFolder;

  /// Allow the 'x-enum-values' extension for enums
  final bool? useEnumExtension;

  /// If the server adds new enum cases, that are unknown by an old spec/client,
  /// the client will fail to parse the network response.With this option enabled, each enum will have a new case, 'unknown_default_open_api',
  /// so that when the server sends an enum case that is not known by the client/spec,
  /// they can safely fallback to this case.
  ///
  /// Default: false
  final bool enumUnknownDefaultCase;

  /// Flutter wrapper to use (none|flutterw|fvm)
  final Wrapper wrapper;

  /// Set to true for generators with better support for discriminators.
  /// (Python, Java, Go, PowerShell, C#have this enabled by default).
  ///
  /// true
  /// The mapping in the discriminator includes descendent schemas that allOf
  /// inherit from self and the discriminator mapping schemas in the OAS document.
  ///
  /// false
  /// The mapping in the discriminator includes any descendent schemas that allOf
  /// inherit from self, any oneOf schemas, any anyOf schemas, any x-discriminator-values,
  /// and the discriminator mapping schemas in the OAS document AND Codegen validates
  /// that oneOf and anyOf schemas contain the required discriminator and throws
  /// an error if the discriminator is missing.
  final bool legacyDiscriminatorBehavior;

  const AdditionalProperties({
    this.useOptional,
    this.patchOnly,
    this.useFinalProperties,
    this.allowUnicodeIdentifiers = false,
    this.ensureUniqueParams = true,
    this.useEnumExtension = false,
    this.enumUnknownDefaultCase = false,
    this.prependFormOrBodyParameters = false,
    this.pubAuthor,
    this.pubAuthorEmail,
    this.pubDescription,
    this.pubHomepage,
    this.legacyDiscriminatorBehavior = true,
    this.pubName,
    this.pubVersion,
    this.pubPublishTo,
    this.sortModelPropertiesByRequiredFlag = true,
    this.sortParamsByRequiredFlag = true,
    this.sourceFolder,
    this.wrapper = Wrapper.none,
  });

  /// Produces an [AdditionalProperties] object from the [ConstantReader] [map].
  AdditionalProperties.fromMap(Map<String, dynamic> map)
      : this(
          useOptional: map['useOptional'],
          patchOnly: map['patchOnly'],
          useFinalProperties: map['useFinalProperties'],
          allowUnicodeIdentifiers: map['allowUnicodeIdentifiers'] ?? false,
          ensureUniqueParams: map['ensureUniqueParams'] ?? true,
          useEnumExtension: map['useEnumExtension'] ?? true,
          enumUnknownDefaultCase: map['enumUnknownDefaultCase'] ?? false,
          prependFormOrBodyParameters:
              map['prependFormOrBodyParameters'] ?? false,
          pubAuthor: map['pubAuthor'],
          pubAuthorEmail: map['pubAuthorEmail'],
          pubDescription: map['pubDescription'],
          pubHomepage: map['pubHomepage'],
          pubName: map['pubName'],
          pubVersion: map['pubVersion'],
          pubPublishTo: map['pubPublishTo'],
          legacyDiscriminatorBehavior:
              map['legacyDiscriminatorBehavior'] ?? true,
          sortModelPropertiesByRequiredFlag:
              map['sortModelPropertiesByRequiredFlag'] ?? true,
          sortParamsByRequiredFlag: map['sortParamsByRequiredFlag'] ?? true,
          sourceFolder: map['sourceFolder'],
          wrapper: EnumTransformer.wrapper(map['wrapper']),
        );

  Map<String, dynamic> toMap() => {
        if (useOptional != null) 'useOptional': useOptional,
        if (patchOnly != null) 'patchOnly': patchOnly,
        if (useFinalProperties != null)
          'useFinalProperties': useFinalProperties,
        'allowUnicodeIdentifiers': allowUnicodeIdentifiers,
        'ensureUniqueParams': ensureUniqueParams,
        'useEnumExtension': useEnumExtension,
        'enumUnknownDefaultCase': enumUnknownDefaultCase,
        'prependFormOrBodyParameters': prependFormOrBodyParameters,
        if (pubAuthor != null) 'pubAuthor': pubAuthor,
        if (pubAuthorEmail != null) 'pubAuthorEmail': pubAuthorEmail,
        if (pubDescription != null) 'pubDescription': pubDescription,
        if (pubHomepage != null) 'pubHomepage': pubHomepage,
        if (pubName != null) 'pubName': pubName,
        if (pubVersion != null) 'pubVersion': pubVersion,
        if (pubPublishTo != null) 'pubPublishTo': pubPublishTo,
        'legacyDiscriminatorBehavior': legacyDiscriminatorBehavior,
        'sortModelPropertiesByRequiredFlag': sortModelPropertiesByRequiredFlag,
        'sortParamsByRequiredFlag': sortParamsByRequiredFlag,
        if (sourceFolder != null) 'sourceFolder': sourceFolder,
        'wrapper': EnumTransformer.wrapperName(wrapper)
      };

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('AdditionalProperties(');
    if (useOptional != null) buffer.writeln('  useOptional: $useOptional,');
    if (patchOnly != null) buffer.writeln('  patchOnly: $patchOnly,');
    if (useFinalProperties != null) {
      buffer.writeln('  useFinalProperties: $useFinalProperties,');
    }
    if (allowUnicodeIdentifiers != null) {
      buffer.writeln('  allowUnicodeIdentifiers: $allowUnicodeIdentifiers,');
    }
    if (ensureUniqueParams != null) {
      buffer.writeln('  ensureUniqueParams: $ensureUniqueParams,');
    }
    if (prependFormOrBodyParameters != null) {
      buffer.writeln(
          '  prependFormOrBodyParameters: $prependFormOrBodyParameters,');
    }
    if (pubAuthor != null) buffer.writeln('  pubAuthor: "$pubAuthor",');
    if (pubAuthorEmail != null) {
      buffer.writeln('  pubAuthorEmail: "$pubAuthorEmail",');
    }
    if (pubDescription != null) {
      buffer.writeln('  pubDescription: "$pubDescription",');
    }
    if (pubHomepage != null) buffer.writeln('  pubHomepage: "$pubHomepage",');
    if (pubName != null) buffer.writeln('  pubName: "$pubName",');
    if (pubVersion != null) buffer.writeln('  pubVersion: "$pubVersion",');
    if (sortModelPropertiesByRequiredFlag != null) {
      buffer.writeln(
          '  sortModelPropertiesByRequiredFlag: $sortModelPropertiesByRequiredFlag,');
    }
    if (sortParamsByRequiredFlag != null) {
      buffer.writeln('  sortParamsByRequiredFlag: $sortParamsByRequiredFlag,');
    }
    if (sourceFolder != null) {
      buffer.writeln('  sourceFolder: "$sourceFolder",');
    }
    if (useEnumExtension != null) {
      buffer.writeln('  useEnumExtension: $useEnumExtension,');
    }
    buffer.writeln('  enumUnknownDefaultCase: $enumUnknownDefaultCase,');
    buffer.writeln('  wrapper: $wrapper,');
    buffer.writeln(
        '  legacyDiscriminatorBehavior: $legacyDiscriminatorBehavior,');
    buffer.write(')');
    return buffer.toString();
  }
}

/// Allows you to customize how inline schemas are handled or named
class InlineSchemaOptions {
  ///  sets the array item suffix
  final String? arrayItemSuffix;

  /// set the map item suffix
  final String? mapItemSuffix;

  /// special value to skip reusing inline schemas during refactoring
  final bool skipSchemaReuse;

  ///	will restore the 6.x (or below) behaviour to refactor allOf inline schemas
  ///into $ref. (v7.0.0 will skip the refactoring of these allOf inline schemas by default)
  final bool refactorAllofInlineSchemas;

  /// Email address of the author in generated pubspec
  final bool resolveInlineEnums;

  const InlineSchemaOptions(
      {this.arrayItemSuffix,
      this.mapItemSuffix,
      this.skipSchemaReuse = true,
      this.refactorAllofInlineSchemas = true,
      this.resolveInlineEnums = true});

  /// Produces an [InlineSchemaOptions] that is easily consumable from the [ConstantReader].
  InlineSchemaOptions.fromMap(Map<String, dynamic> map)
      : this(
          arrayItemSuffix: map['arrayItemSuffix'],
          mapItemSuffix: map['mapItemSuffix'],
          skipSchemaReuse: map['skipSchemaReuse'] ?? true,
          refactorAllofInlineSchemas: map['refactorAllofInlineSchemas'] ?? true,
          resolveInlineEnums: map['resolveInlineEnums'] ?? true,
        );

  /// A convenience function that simplifies the output to the compiler.
  Map<String, dynamic> toMap() => {
        if (arrayItemSuffix != null) 'arrayItemSuffix': arrayItemSuffix!,
        if (mapItemSuffix != null) 'mapItemSuffix': mapItemSuffix!,
        'skipSchemaReuse': skipSchemaReuse,
        'refactorAllofInlineSchemas': refactorAllofInlineSchemas,
        'resolveInlineEnums': resolveInlineEnums,
      };

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('InlineSchemaOptions(');
    if (arrayItemSuffix != null) {
      buffer.writeln('  arrayItemSuffix: "$arrayItemSuffix",');
    }
    if (mapItemSuffix != null) {
      buffer.writeln('  mapItemSuffix: "$mapItemSuffix",');
    }
    buffer.writeln('  skipSchemaReuse: $skipSchemaReuse,');
    buffer
        .writeln('  refactorAllofInlineSchemas: $refactorAllofInlineSchemas,');
    buffer.writeln('  resolveInlineEnums: $resolveInlineEnums');
    buffer.write(')');
    return buffer.toString();
  }
}

class DioProperties extends AdditionalProperties {
  /// Choose serialization format JSON or PROTO is supported
  final DioDateLibrary? dateLibrary;
  final DioSerializationLibrary? serializationLibrary;

  /// Is the null fields should be in the JSON payload
  final bool? nullableFields;

  const DioProperties(
      {this.dateLibrary,
      bool? useOptional,
      bool? patchOnly,
      this.nullableFields,
      this.serializationLibrary,
      bool allowUnicodeIdentifiers = false,
      bool ensureUniqueParams = true,
      bool prependFormOrBodyParameters = false,
      String? pubAuthor,
      String? pubAuthorEmail,
      String? pubDescription,
      String? pubHomepage,
      String? pubName,
      String? pubVersion,
      String? pubPublishTo,
      bool sortModelPropertiesByRequiredFlag = true,
      bool sortParamsByRequiredFlag = true,
      bool useEnumExtension = true,
      bool enumUnknownDefaultCase = false,
      String? sourceFolder,
      Wrapper wrapper = Wrapper.none})
      : super(
            useOptional: useOptional,
            patchOnly: patchOnly,
            allowUnicodeIdentifiers: allowUnicodeIdentifiers,
            ensureUniqueParams: ensureUniqueParams,
            prependFormOrBodyParameters: prependFormOrBodyParameters,
            pubAuthor: pubAuthor,
            pubAuthorEmail: pubAuthorEmail,
            pubDescription: pubDescription,
            pubHomepage: pubHomepage,
            pubName: pubName,
            pubVersion: pubVersion,
            pubPublishTo: pubPublishTo,
            sortModelPropertiesByRequiredFlag:
                sortModelPropertiesByRequiredFlag,
            sortParamsByRequiredFlag: sortParamsByRequiredFlag,
            sourceFolder: sourceFolder,
            useEnumExtension: useEnumExtension,
            enumUnknownDefaultCase: enumUnknownDefaultCase,
            wrapper: wrapper);

  DioProperties.fromMap(Map<String, dynamic> map)
      : dateLibrary = EnumTransformer.dioDateLibrary(map['dateLibrary']),
        nullableFields = map['nullableFields'],
        serializationLibrary = EnumTransformer.dioSerializationLibrary(
            map['serializationLibrary']),
        super.fromMap(map);

  @override
  Map<String, dynamic> toMap() => Map.from(super.toMap())
    ..addAll({
      if (dateLibrary != null)
        'dateLibrary': EnumTransformer.dioDateLibraryName(dateLibrary!),
      if (nullableFields != null) 'nullableFields': nullableFields,
      if (serializationLibrary != null)
        'serializationLibrary':
            EnumTransformer.dioSerializationLibraryName(serializationLibrary!),
    });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('DioProperties(');
    buffer.writeln(super
        .toString()
        .replaceAll(RegExp(r'AdditionalProperties\(|\)$'), '')
        .replaceAll('\n', '\n  ')); // Indent base class fields
    if (dateLibrary != null) buffer.writeln('  dateLibrary: $dateLibrary,');
    if (nullableFields != null) {
      buffer.writeln('  nullableFields: $nullableFields,');
    }
    if (serializationLibrary != null) {
      buffer.writeln('  serializationLibrary: $serializationLibrary,');
    }
    buffer.write(')');
    return buffer.toString();
  }
}

class DioAltProperties extends AdditionalProperties {
  /// This will turn off AnyOf support. This would be a bit weird, but you can do it if you want.
  final bool? listAnyOf;

  /// Anything in this will be split on a command added to the dependencies section of your generated code.
  /// pubspec-dependencies
  ///
  /// this allows a user to specify additional dependencies required for this artifact, it spits
  /// the comma separated list into a proper list, removing empty ones and makes it available in the appropriate
  /// vendor-prefix to allow the mustache template to pick it up.
  ///
  /// dependencies should be comma separated
  final String? pubspecDependencies;

  /// pubspec-dev-dependencies
  /// Anything here will be added to the dev dependencies of your generated code.
  final String? pubspecDevDependencies;

  const DioAltProperties(
      {this.pubspecDependencies,
      this.pubspecDevDependencies,
      this.listAnyOf,
      bool allowUnicodeIdentifiers = false,
      bool ensureUniqueParams = true,
      bool prependFormOrBodyParameters = false,
      String? pubAuthor,
      String? pubAuthorEmail,
      String? pubDescription,
      String? pubHomepage,
      String? pubName,
      String? pubVersion,
      String? pubPublishTo,
      bool sortModelPropertiesByRequiredFlag = true,
      bool sortParamsByRequiredFlag = true,
      bool useEnumExtension = true,
      bool enumUnknownDefaultCase = false,
      String? sourceFolder,
      Wrapper wrapper = Wrapper.none})
      : super(
            allowUnicodeIdentifiers: allowUnicodeIdentifiers,
            ensureUniqueParams: ensureUniqueParams,
            prependFormOrBodyParameters: prependFormOrBodyParameters,
            pubAuthor: pubAuthor,
            pubAuthorEmail: pubAuthorEmail,
            pubDescription: pubDescription,
            pubHomepage: pubHomepage,
            pubName: pubName,
            pubVersion: pubVersion,
            pubPublishTo: pubPublishTo,
            sortModelPropertiesByRequiredFlag:
                sortModelPropertiesByRequiredFlag,
            sortParamsByRequiredFlag: sortParamsByRequiredFlag,
            sourceFolder: sourceFolder,
            useEnumExtension: useEnumExtension,
            enumUnknownDefaultCase: enumUnknownDefaultCase,
            wrapper: wrapper);

  DioAltProperties.fromMap(Map<String, dynamic> map)
      : listAnyOf = map['listAnyOf'],
        pubspecDependencies = map['pubspecDependencies'],
        pubspecDevDependencies = map['pubspecDevDependencies'],
        super.fromMap(map);

  @override
  Map<String, dynamic> toMap() => Map.from(super.toMap())
    ..addAll({
      if (listAnyOf != null) 'listAnyOf': listAnyOf,
      if (pubspecDependencies != null)
        'pubspecDependencies': pubspecDependencies,
      if (pubspecDevDependencies != null)
        'pubspecDevDependencies': pubspecDevDependencies,
    });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('DioAltProperties(');

    // Indent the fields from AdditionalProperties
    buffer.writeln(super
        .toString()
        .replaceAll(RegExp(r'AdditionalProperties\(|\)$'), '')
        .replaceAll('\n', '\n  '));

    // Add DioAltProperties-specific fields
    if (listAnyOf != null) buffer.writeln('  listAnyOf: $listAnyOf,');
    if (pubspecDependencies != null) {
      buffer.writeln('  pubspecDependencies: "$pubspecDependencies",');
    }
    if (pubspecDevDependencies != null) {
      buffer.writeln('  pubspecDevDependencies: "$pubspecDevDependencies",');
    }

    buffer.write(')');
    return buffer.toString();
  }
}

enum DioDateLibrary {
  /// Dart core library (DateTime)
  core,

  /// Time Machine is date and time library for Flutter, Web, and Server with
  /// support for timezones, calendars, cultures, formatting and parsing.
  timemachine
}

enum DioSerializationLibrary {
  builtValue,
  jsonSerializable,

  /// Requires upstream dart-dio 7.27.0+ and Dart 3.8+ in the generated SDK.
  freezed,
}

enum SerializationFormat { json, proto }

/// The name of the generator to use
enum Generator {
  /// This generator uses the default http package that comes with dart
  /// corresponds to dart
  dart,

  /// This generator uses the dio package. Source gen is required after generating code with this generator
  /// corresponds to dart-dio
  ///
  /// A powerful Http client for Dart, which supports Interceptors, Global configuration,
  /// FormData, Request Cancellation, File downloading, Timeout etc
  /// https://pub.flutter-io.cn/packages/dio
  dio,

  /// This uses the generator provided by bluetrainsoftware which internally uses the dio package
  ///
  /// You can read more about it here https://github.com/dart-ogurets/dart-openapi-maven
  dioAlt,
}

// TODO: Upon release of NextGen as default migrate to sdk 2.17 for enhanced enums
//  remove this work around.
/// Transforms the enums used with the [Openapi] annotation.
class EnumTransformer {
  static DioDateLibrary? dioDateLibrary(String? name) {
    switch (name) {
      case 'timemachine':
        return DioDateLibrary.timemachine;
      case 'core':
        return DioDateLibrary.core;
    }
    return null;
  }

  static String dioDateLibraryName(DioDateLibrary lib) {
    switch (lib) {
      case DioDateLibrary.timemachine:
        return 'timemachine';
      default:
        return 'core';
    }
  }

  static DioSerializationLibrary? dioSerializationLibrary(String? name) {
    switch (name) {
      case 'json_serializable':
      case 'jsonSerializable':
        return DioSerializationLibrary.jsonSerializable;
      case 'built_value':
      case 'builtValue':
        return DioSerializationLibrary.builtValue;
      case 'freezed':
        return DioSerializationLibrary.freezed;
    }
    return null;
  }

  static String dioSerializationLibraryName(DioSerializationLibrary lib) {
    switch (lib) {
      case DioSerializationLibrary.jsonSerializable:
        return 'json_serializable';
      case DioSerializationLibrary.freezed:
        return 'freezed';
      case DioSerializationLibrary.builtValue:
        return 'built_value';
    }
  }

  /// Accepts an enum name or the CLI name returned by [generatorName].
  ///
  /// Defaults to [Generator.dart];
  static Generator generator(String? name) {
    switch (name) {
      case 'dio':
      case 'dart-dio':
        return Generator.dio;
      case 'dioAlt':
      case 'dart2-api':
        return Generator.dioAlt;
      default:
        return Generator.dart;
    }
  }

  static String generatorName(Generator generator) {
    switch (generator) {
      case Generator.dio:
        return 'dart-dio';
      case Generator.dioAlt:
        return 'dart2-api';
      default:
        return 'dart';
    }
  }

  /// Converts the given [name] to the matching [Wrapper] name.
  ///
  /// Defaults to [Wrapper.none];
  static Wrapper wrapper(String? name) {
    switch (name) {
      case 'fvm':
        return Wrapper.fvm;
      case 'flutterw':
        return Wrapper.flutterw;
      default:
        return Wrapper.none;
    }
  }

  static String wrapperName(Wrapper wrapper) {
    switch (wrapper) {
      case Wrapper.flutterw:
        return 'flutterw';
      case Wrapper.fvm:
        return 'fvm';
      default:
        return 'none';
    }
  }
}

enum Wrapper { fvm, flutterw, none }
