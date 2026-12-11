@Timeout(Duration(minutes: 5))
library github_issues_test;

import 'dart:convert';
import 'dart:io';

import 'package:mockito/mockito.dart' show Fake;
import 'package:source_gen/source_gen.dart' show InvalidGenerationSourceError;
import 'package:openapi_generator/src/validate_serializer.dart';
import 'package:openapi_generator/src/models/generator_arguments.dart';
import 'package:openapi_generator/src/process_runner.dart';
import 'package:openapi_generator_annotations/openapi_generator_annotations.dart';
import 'package:path/path.dart' as path;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/expect.dart';
import 'package:test/scaffolding.dart';
import 'package:yaml/yaml.dart';

import 'utils.dart';

// A permissions-based test would still read the file when run as root.
class _UnreadableConfig extends Fake implements File {
  @override
  final String path;
  _UnreadableConfig(this.path);

  @override
  bool existsSync() => true;

  @override
  String readAsStringSync({Encoding encoding = utf8}) =>
      throw FileSystemException('Permission denied', path);
}

/// We test the build runner by mocking the specs and then checking the output
/// content for the expected generate command.
///
/// we do not use mock process runner for github issues because we want to test
/// that generated code compiles.
/// If you do not want to generate the actual code, then you can initialise [MockProcessRunner] in the test
void main() {
  var processRunner = ProcessRunner();
  group('Github Issues #148', () {
    test(
        'CLI uses the configured javaExecutable instead of falling back to PATH',
        () async {
      final dir = await Directory.systemTemp.createTemp('java path ');
      addTearDown(() => dir.delete(recursive: true));
      final javaExecutable =
          path.join(dir.path, 'missing JDK', 'bin', 'java.exe');
      final config = File(path.join(dir.path, 'config.json'));
      await config.writeAsString(jsonEncode({
        'javaExecutable': javaExecutable,
        'jarCacheDir': dir.path,
        'openapiGeneratorVersion': 'test',
        'customGeneratorUrls': [],
      }));
      // An empty cached JAR avoids downloads; the launcher must fail first.
      await File(path.join(dir.path, 'openapi-generator-cli-test.jar'))
          .create();
      final result = await Process.run(Platform.resolvedExecutable, [
        'run',
        'openapi_generator_cli:main',
        '--config',
        config.path,
        'version',
      ]);
      expect(result.exitCode, isNot(0));
      expect(result.stdout,
          contains('Using configured Java executable: $javaExecutable'));
      expect(result.stderr, contains(javaExecutable));
    });
  });
  group('Github Issues #194', () {
    group('Freezed preflight', () {
      late File config;
      const freezed = DioProperties(
        serializationLibrary: DioSerializationLibrary.freezed,
      );
      setUp(() {
        final dir = Directory.systemTemp.createTempSync('freezed-config-');
        addTearDown(() => dir.deleteSync(recursive: true));
        config = File(path.join(dir.path, 'openapi_generator_config.json'));
      });
      void validate([Generator generator = Generator.dio]) =>
          validateSerializer(generator, freezed, config);

      test('no config: reports both choices without writing a config', () {
        expect(validate, throwsA(predicate((e) {
          final message = e.toString();
          return message.contains('7.17.0') &&
              message.contains('"openapiGeneratorVersion": "7.27.0"') &&
              message.contains('DioSerializationLibrary.builtValue') &&
              message.contains(
                  'README.md#optional-generate-freezed-models-with-dio');
        })));
        expect(config.existsSync(), isFalse);
      });
      for (final version in ['7.26.1', '7.27.0-beta.1', 'not-a-version']) {
        test('rejects $version before generation', () {
          config.writeAsStringSync(
              jsonEncode({'openapiGeneratorVersion': version}));
          expect(validate,
              throwsA(predicate((e) => e.toString().contains(version))));
        });
      }
      for (final entry in {'truncated JSON': '{', 'JSON array': '[]'}.entries) {
        test('reports the config path and remedy for ${entry.key}', () {
          config.writeAsStringSync(entry.value);
          expect(
              validate,
              throwsA(isA<InvalidGenerationSourceError>().having(
                (e) => e.message,
                'message',
                allOf(contains('Invalid ${config.path}:'),
                    contains('"openapiGeneratorVersion": "7.27.0"')),
              )));
        });
      }
      test('reports the filesystem error separately from invalid JSON', () {
        expect(
          () => validateSerializer(
              Generator.dio, freezed, _UnreadableConfig(config.path)),
          throwsA(isA<InvalidGenerationSourceError>().having(
            (e) => e.message,
            'message',
            contains('Cannot read ${config.path}: Permission denied'),
          )),
        );
      });
      for (final version in ['7.27.0', '7.100.0', '8.0.0']) {
        test('accepts $version', () {
          config.writeAsStringSync(
              jsonEncode({'openapiGeneratorVersion': version}));
          validate();
        });
      }
      test('explains which generator to select', () {
        for (final generator in [Generator.dart, Generator.dioAlt]) {
          expect(
              () => validate(generator),
              throwsA(
                  predicate((e) => e.toString().contains('Generator.dio'))));
        }
      });
      test('other serializers do not require a version check', () {
        config.writeAsStringSync('invalid json');
        validateSerializer(Generator.dio, const DioProperties(), config);
        validateSerializer(
            Generator.dio,
            const DioProperties(
              serializationLibrary: DioSerializationLibrary.jsonSerializable,
            ),
            config);
      });
    });
    test('passes the Freezed serializer to dart-dio', () async {
      final args = await getArguments(const Openapi(
        inputSpec: InputSpec(path: 'openapi.yaml'),
        generatorName: Generator.dio,
        additionalProperties: DioProperties(
          serializationLibrary: DioSerializationLibrary.freezed,
        ),
      ));
      expect(args.jarArgs, contains('-g=dart-dio'));
      final properties = args.jarArgs
          .singleWhere((arg) => arg.startsWith('--additional-properties='));
      expect(properties.substring('--additional-properties='.length).split(','),
          contains('serializationLibrary=freezed'));
    });
  });
  group('Github Issues #201', () {
    test('the package constraint admits analyzer 10 and 14.7', () {
      final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync());
      final constraint = VersionConstraint.parse(
          pubspec['dependencies']['analyzer'] as String);
      expect(constraint.allows(Version(10, 0, 0)), isTrue);
      expect(constraint.allows(Version(14, 7, 0)), isTrue);
    });
  });
  group('Github Issues', () {
    // setUpAll(() {
    //   if (!f.existsSync()) {
    //     f.createSync(recursive: true);
    //   }
    //   f.writeAsStringSync('{}');
    // });
    // tearDown(() {
    //   if (f.existsSync()) {
    //     f.deleteSync();
    //   }
    // });

    group('#91', () {
      var issueNumber = '91';
      var parentFolder = path.join(testSpecPath, 'issue', issueNumber);
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test(
          '[dart] Test that broken code is not generated for OPENAPI tictactoe example',
          () async {
        var inputSpecFile =
            File('$parentFolder/github_issue_#$issueNumber.json');
        var outputDir = Directory('./test/specs/issue/$issueNumber/output');
        await generateFromAnnotation(
          Openapi(
              additionalProperties: AdditionalProperties(
                  pubName: 'tictactoe_api',
                  pubAuthor: 'Jon Doe',
                  pubAuthorEmail: 'me@example.com'),
              inputSpec: InputSpec(path: inputSpecFile.path),
              generatorName: Generator.dart,
              cleanSubOutputDirectory: [
                './test/specs/issue/$issueNumber/output'
              ],
              cachePath: './test/specs/issue/$issueNumber/output/cache.json',
              outputDirectory: outputDir.path,
              forceAlwaysRun: true),
          process: processRunner,
        );

        expectSourceGenSkipped(outputDir);

        expectCodeFormattedSuccessfully(outputDir);

        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        printOnFailure(
            'Analysis result: ${analyzeResult.stdout}\n\n${analyzeResult.stderr}');
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');

        cleanup(workingDirectory);
      });
    });

    group('#114', () {
      var issueNumber = '114';
      var parentFolder = path.join(testSpecPath, 'issue', issueNumber);
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test(
          '[dart] Test that trailing underscore does not get removed while parsing',
          () async {
        var annotatedFile = File(
            '$parentFolder/github_issue_${issueNumber}_dart_test_config.dart');
        // var annotatedFileContents = annotatedFile.readAsStringSync();
        var inputSpecFile =
            File('$parentFolder/github_issue_#$issueNumber.json');

        await generateFromPath(
          annotatedFile.path,
          openapiSpecFilePath: inputSpecFile.path,
          process: processRunner,
          preProcessor: (annotatedFileContent) =>
              annotatedFileContent.replaceAll('{{issueNumber}}', issueNumber),
        );
        var annotation = await getConstantReaderForPath(file: annotatedFile);
        var outputDir = Directory(GeneratorArguments(annotations: annotation)
            .outputDirectory!
            .replaceAll('{{issueNumber}}', issueNumber));
        expectSourceGenSkipped(outputDir);
        expectCodeFormattedSuccessfully(outputDir);

        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');
        cleanup(workingDirectory);
      });

      test(
        '[dio] Test that trailing underscore does not get removed while parsing',
        () async {
          var annotatedFile = File(
              '$parentFolder/github_issue_${issueNumber}_dio_test_config.dart');
          // var annotatedFileContents = annotatedFile.readAsStringSync();
          var inputSpecFile =
              File('$parentFolder/github_issue_#$issueNumber.json');

          await generateFromPath(
            annotatedFile.path,
            process: processRunner,
            openapiSpecFilePath: inputSpecFile.path,
            preProcessor: (annotatedFileContent) =>
                annotatedFileContent.replaceAll('{{issueNumber}}', issueNumber),
          );

          var annotation = await getConstantReaderForPath(file: annotatedFile);
          var outputDir = Directory(GeneratorArguments(annotations: annotation)
              .outputDirectory!
              .replaceAll('{{issueNumber}}', issueNumber));

          expectSourceGenRun(outputDir);
          expectCodeFormattedSuccessfully(outputDir);
          var workingDirectory = path.join(parentFolder, 'output');
          var analyzeResult = await Process.run(
            'dart',
            ['analyze', '--no-fatal-warnings'],
            workingDirectory: workingDirectory,
          );
          expect(analyzeResult.exitCode, 0,
              reason: '${analyzeResult.stdout}\n\n ${analyzeResult.stderr}');
          cleanup(workingDirectory);
        },
      );
    });

    group('#115', () {
      var issueNumber = '115';
      var parentFolder = path.join(testSpecPath, 'issue', issueNumber);
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test(
          '[dart] test that json parsing does not return wrong Set when uniqueItems is enabled',
          () async {
        var annotatedFile = File(
            '$parentFolder/github_issue_${issueNumber}_dart_test_config.dart');
        // var annotatedFileContents = annotatedFile.readAsStringSync();
        var inputSpecFile =
            File('$parentFolder/github_issue_#$issueNumber.json');

        await generateFromPath(
          annotatedFile.path,
          process: processRunner,
          openapiSpecFilePath: inputSpecFile.path,
          preProcessor: (annotatedFileContent) =>
              annotatedFileContent.replaceAll('{{issueNumber}}', issueNumber),
        );

        var outputDir = Directory(workingDirectory);
        expectSourceGenSkipped(outputDir);
        expectCodeFormattedSuccessfully(outputDir);
        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');
        cleanup(workingDirectory);
      });

      test(
        '[dio] test that json parsing does not return wrong Set when uniqueItems is enabled',
        () async {
          var annotatedFile = File(
              '$parentFolder/github_issue_${issueNumber}_dio_test_config.dart');
          // var annotatedFileContents = annotatedFile.readAsStringSync();
          var inputSpecFile =
              File('$parentFolder/github_issue_#$issueNumber.json');

          await generateFromPath(
            annotatedFile.path,
            process: processRunner,
            openapiSpecFilePath: inputSpecFile.path,
            preProcessor: (annotatedFileContent) =>
                annotatedFileContent.replaceAll('{{issueNumber}}', issueNumber),
          );

          var annotation = await getConstantReaderForPath(file: annotatedFile);
          var outputDir = Directory(GeneratorArguments(annotations: annotation)
              .outputDirectory!
              .replaceAll('{{issueNumber}}', issueNumber));

          expectSourceGenRun(outputDir);
          expectCodeFormattedSuccessfully(outputDir);
          var workingDirectory = path.join(parentFolder, 'output');
          await Process.run(
            'dart',
            ['fix', '--apply'],
            workingDirectory: workingDirectory,
          );
          var analyzeResult = await Process.run(
            'dart',
            ['analyze', '--no-fatal-warnings'],
            workingDirectory: workingDirectory,
          );
          expect(analyzeResult.exitCode, 0,
              reason: '${analyzeResult.stdout}\n\n ${analyzeResult.stderr}');
          cleanup(workingDirectory);
        },
      );
    });

    group('#135', () {
      var parentFolder = path.join(testSpecPath, 'issue', '135');
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test(
          '[dart] Test that code generation succeeds on OpenAPI 3.1.0 API definition',
          () async {
        var annotatedFile =
            File('$parentFolder/github_issue_135_dart_test_config.dart');
        // var annotatedFileContents = annotatedFile.readAsStringSync();
        var inputSpecFile = File('$parentFolder/github_issue_#135.json');

        await generateFromPath(annotatedFile.path,
            process: processRunner, openapiSpecFilePath: inputSpecFile.path);

        var annotation = await getConstantReaderForPath(file: annotatedFile);

        var outputDir = Directory(
            GeneratorArguments(annotations: annotation).outputDirectory!);

        expectSourceGenSkipped(outputDir);
        expectCodeFormattedSuccessfully(outputDir);
        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');
        cleanup(workingDirectory);
      }, skip: true);
      test(
        '[dio] Test that code generation succeeds on OpenAPI 3.1.0 API definition',
        () async {
          var annotatedFile =
              File('$parentFolder/github_issue_135_dio_test_config.dart');
          // var annotatedFileContents = annotatedFile.readAsStringSync();
          var inputSpecFile = File('$parentFolder/github_issue_#135.json');

          await generateFromPath(annotatedFile.path,
              process: processRunner, openapiSpecFilePath: inputSpecFile.path);

          var annotation = await getConstantReaderForPath(file: annotatedFile);
          var outputDir = Directory(
              GeneratorArguments(annotations: annotation).outputDirectory!);

          expectSourceGenRun(outputDir);
          expectCodeFormattedSuccessfully(outputDir);
          var workingDirectory = path.join(parentFolder, 'output');
          var analyzeResult = await Process.run(
            'dart',
            ['analyze', '--no-fatal-warnings'],
            workingDirectory: workingDirectory,
          );
          expect(analyzeResult.exitCode, 0,
              reason: '${analyzeResult.stdout}\n\n ${analyzeResult.stderr}');
          cleanup(workingDirectory);
        },
      );
    });

    group('#137', () {
      var parentFolder = path.join(testSpecPath, 'issue', '137');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test('Test that valid model generated via List in additional properties',
          () async {
        var annotatedFile =
            File('$parentFolder/github_issue_137_test_config.dart');
        // var annotatedFileContents = annotatedFile.readAsStringSync();
        var inputSpecFile = File('$parentFolder/github_issue_#137.yaml');
        // final annotations = (await resolveSource(
        //     annotatedFileContents,
        // (resolver) async =>
        // (await resolver.findLibraryByName('test_lib'))!))
        //     .getClass('TestClassConfig')!
        //     .metadata
        //     .map((e) => ConstantReader(e.computeConstantValue()!))
        //     .first;
        // final args = GeneratorArguments(annotations: annotations);
        await generateFromPath(annotatedFile.path,
            process: processRunner, openapiSpecFilePath: inputSpecFile.path);

        var workingDirectory = path.join(parentFolder, 'output');
        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0, reason: '${analyzeResult.stdout}');
        cleanup(workingDirectory);
      }, skip: true);
    });

    group('#164', () {
      var issueNumber = '164';
      var parentFolder = path.join(testSpecPath, 'issue', issueNumber);
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test('[dio] Test that generation does not fail', () async {
        var outputDir = Directory('./test/specs/issue/$issueNumber/output');
        await generateFromAnnotation(
          Openapi(
              additionalProperties: DioProperties(
                  pubName: 'petstore_api', pubAuthor: 'Johnny_dep'),
              inputSpec: RemoteSpec(
                  path: 'https://petstore3.swagger.io/api/v3/openapi.json'),
              typeMappings: {'Pet': 'ExamplePet'},
              generatorName: Generator.dio,
              runSourceGenOnOutput: true,
              cleanSubOutputDirectory: [
                './test/specs/issue/$issueNumber/output'
              ],
              outputDirectory: outputDir.path),
          process: processRunner,
        );

        expectSourceGenRun(outputDir);
        expectCodeFormattedSuccessfully(outputDir);
        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');
        cleanup(workingDirectory);
      });
    });

    group('#167', () {
      var issueNumber = '167';
      var parentFolder = path.join(testSpecPath, 'issue', issueNumber);
      var workingDirectory = path.join(parentFolder, 'output');
      setUpAll(
        () {
          var workingDirectory = path.join(parentFolder, 'output');
          cleanup(workingDirectory);
        },
      );
      test('[dio] Test that generation does not fail', () async {
        var outputDir = Directory('./test/specs/issue/$issueNumber/output');
        await generateFromAnnotation(
          Openapi(
              additionalProperties: DioAltProperties(
                pubName: 'issue_api',
              ),
              inputSpec: InputSpec(
                  path:
                      './test/specs/issue/$issueNumber/github_issue_#167.yaml'),
              generatorName: Generator.dio,
              runSourceGenOnOutput: true,
              typeMappings: {'Pet': 'ExamplePet', 'Test': 'ExampleTest'},
              cleanSubOutputDirectory: [
                './test/specs/issue/$issueNumber/output'
              ],
              outputDirectory: outputDir.path),
          process: processRunner,
        );

        expectSourceGenRun(outputDir);
        expectCodeFormattedSuccessfully(outputDir);
        // check the output directory/lib/src/model for the generated files (.g.dart files)

        var analyzeResult = await Process.run(
          'dart',
          ['analyze', '--no-fatal-warnings'],
          workingDirectory: workingDirectory,
        );
        expect(analyzeResult.exitCode, 0,
            reason: '${analyzeResult.stdout}\n\n${analyzeResult.stderr}');

        cleanup(workingDirectory);
      });
    });

    group('#198', () {
      // Regression test: spec paths using `..` traversal (outside the package
      // root) must not throw `ArgumentError: Asset paths may not reach outside
      // the package.` from build's AssetId constructor.
      test('spec path with .. traversal does not throw AssetId ArgumentError',
          () async {
        final output = await generateFromSource(
          '''
@Openapi(
  inputSpec: InputSpec(path: '../../spec/openapi/myyaml.yml'),
  generatorName: Generator.dio,
  outputDirectory: 'api/',
  additionalProperties: DioProperties(pubName: 'myName', pubAuthor: 'myAuthor'),
  runSourceGenOnOutput: true,
)
''',
          // Supply a real spec file for the in-memory builder; the annotation
          // path is what matters for the AssetId check.
          openapiSpecFilePath: path.join(testSpecPath, 'openapi.test.yaml'),
        );

        expect(
          output,
          isNot(
              contains('Asset paths must be within the specified the package')),
          reason:
              'ArgumentError from AssetId should not be thrown for outside-package spec paths',
        );
        expect(
          output,
          contains('outside the package root'),
          reason:
              'A warning about outside-package spec should be logged instead',
        );
      });
    });
  });
}
