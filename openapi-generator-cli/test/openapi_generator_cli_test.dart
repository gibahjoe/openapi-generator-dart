import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openapi_generator_cli/openapi_generator_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../bin/main.dart';
import '../bin/main.dart' as cli show main;

void main() {
  late Directory tempDir;
  late String configFilePath;
  late String jarFilePath;
  late String customJarFilePath;

  setUp(() async {
    // Set up a temporary directory for testing
    tempDir = await Directory.systemTemp.createTemp('openapi_generator_test');
    configFilePath = p.join(tempDir.path, 'openapi_generator_config.json');
    jarFilePath = p.join(tempDir.path, 'openapi-generator-cli-test.jar');
    customJarFilePath =
        p.join(tempDir.path, 'custom-openapi-dart-generator.jar');
  });

  tearDown(() async {
    // Clean up any files or directories created during tests
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
      'loadOrCreateConfig creates a config file with default values if not found',
      () async {
    final config = await loadOrCreateConfig(configFilePath);

    // Check that the file was created with default values
    expect(config[ConfigKeys.openapiGeneratorVersion],
        ConfigDefaults.openapiGeneratorVersion);
    expect(config[ConfigKeys.additionalCommands],
        ConfigDefaults.additionalCommands);
    expect(config, containsPair(ConfigKeys.javaExecutable, null));
    expect(config[ConfigKeys.downloadUrlOverride],
        ConfigDefaults.downloadUrlOverride);
    expect(config[ConfigKeys.jarCachePath], ConfigDefaults.jarCacheDir);

    // Ensure the file exists and contains the correct JSON structure
    final configFile = File(configFilePath);
    expect(await configFile.exists(), isTrue);
    final contents = await configFile.readAsString();
    expect(contents, contains(ConfigDefaults.openapiGeneratorVersion));
  });

  test('downloadJar downloads a JAR file when it does not exist', () async {
    final bytes = List.generate(1024, (i) => i % 256);
    final client = MockClient((_) async => http.Response.bytes(bytes, 200));
    final messages = <String>[];
    final jarFile = File(jarFilePath);
    expect(jarFile.existsSync(), isFalse);
    await downloadJar(constructJarUrl('test'), jarFilePath,
        client: client, log: messages.add);

    expect(messages.last, contains('Downloaded to $jarFilePath'));
    expect(jarFile.readAsBytesSync(), orderedEquals(bytes));
  });

  test('downloadJar does not cache an HTTP error response', () async {
    final client = MockClient((_) async => http.Response('Not found', 404));
    await expectLater(
        downloadJar(constructJarUrl('test'), jarFilePath, client: client),
        throwsA(isA<Exception>().having(
            (e) => e.toString(), 'message', contains('Status code: 404'))));
    expect(File(jarFilePath).existsSync(), isFalse);
  });

  test('downloadJar does not download if file already exists', () async {
    // Create an empty file at the target path
    final file = await File(jarFilePath).create();
    await file.writeAsString('existing file content');
    final mockClient = MockClient((request) async {
      fail('HTTP client should not be called when file exists');
    });
    http.Client client = mockClient;
    await downloadJar(constructJarUrl('test'), jarFilePath, client: client);
    // Verify that the file content was not overwritten
    final content = await file.readAsString();
    expect(content, equals('existing file content'));
    file.deleteSync();
  });

  test('executeWithClasspath runs the process with all JARs in the classpath',
      () async {
    final jarPaths = [jarFilePath, customJarFilePath];
    final args = <String>[];
    final javaOpts = Platform.environment['JAVA_OPTS'] ?? '';
    final classpath = jarPaths.join(Platform.isWindows ? ';' : ':');
    var commands = [
      '-cp',
      classpath,
      'org.openapitools.codegen.OpenAPIGenerator',
      ...args,
    ];
    if (javaOpts.isNotEmpty) {
      commands.insert(0, javaOpts);
    }
    // Run the process with the JARs in the classpath
    await executeWithClasspath(jarPaths, args, process: TestProcessRunner(
      runDelegate: (executable, arguments,
          {environment, runInShell, workingDirectory}) async {
        expect(executable, 'java');
        expect(arguments, commands);
        expect(runInShell, Platform.isWindows);
        return ProcessResult(1, 0, null, null);
      },
    ));
  });

  test('javaExecutable with spaces is launched directly without a shell',
      () async {
    const java = r'C:\Program Files\Android\Android Studio\jbr\bin\java.exe';
    String? launched;
    await executeWithClasspath([jarFilePath], ['version'], javaExecutable: java,
        process: TestProcessRunner(runDelegate: (executable, arguments,
            {environment, runInShell, workingDirectory}) async {
      launched = executable;
      expect(runInShell, isFalse);
      expect(arguments, contains(jarFilePath));
      return ProcessResult(1, 0, '', '');
    }));
    expect(launched, java);
  });

  test('constructJarUrl constructs the correct URL', () {
    final version = '7.9.0';
    final expectedUrl =
        'https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/7.9.0/openapi-generator-cli-7.9.0.jar';
    expect(constructJarUrl(version), equals(expectedUrl));
  });

  test('rejects invalid javaExecutable before downloading or launching',
      () async {
    final savedExitCode = exitCode;
    addTearDown(() => exitCode = savedExitCode);
    for (final invalid in ['', 'relative/bin/java', 17]) {
      final errors = <String>[];
      var attemptedGeneration = false;
      await runMain(
        arguments: ['version'],
        loadConfig: (_) async => {ConfigKeys.javaExecutable: invalid},
        downloadJar: (_, __) async {
          attemptedGeneration = true;
        },
        executeWithClasspath: (_, __, {String? javaExecutable}) async {
          attemptedGeneration = true;
        },
        log: (_) {},
        logError: errors.add,
      );
      expect(exitCode, 1);
      expect(errors.single, contains('javaExecutable'));
      expect(attemptedGeneration, isFalse);
    }
  });

  test(
      'loads the executable from the selected config and logs it before launch',
      () async {
    final java = p.join(tempDir.path, 'Test JDK', 'bin', 'java');
    await File(configFilePath).writeAsString(jsonEncode({
      ConfigKeys.javaExecutable: java,
      ConfigKeys.jarCachePath: tempDir.path,
      ConfigKeys.customGeneratorUrls: [],
    }));
    final events = <String>[];
    String? launched;
    await runMain(
      arguments: ['--config', configFilePath, 'version'],
      loadConfig: loadOrCreateConfig,
      downloadJar: (_, __) async {},
      executeWithClasspath: (_, args, {String? javaExecutable}) async {
        expect(args, ['version']);
        launched = javaExecutable;
        events.add('launch');
      },
      log: events.add,
    );
    expect(launched, java);
    expect(
        events,
        containsAllInOrder(
            ['Using configured Java executable: $java', 'launch']));
  });

  test('CLI entry point returns a failure for an invalid executable setting',
      () async {
    final savedExitCode = exitCode;
    addTearDown(() => exitCode = savedExitCode);
    await File(configFilePath).writeAsString('{"javaExecutable": false}');
    await cli.main(['--config', configFilePath, 'version']);
    expect(exitCode, 1);
  });

  test('runMain successfully loads config and calls required methods',
      () async {
    final logBuffer = StringBuffer();
    final mockConfigPath = 'mock_config.json';
    final mockVersion = '1.0.0';
    final mockCacheDir = '.dart_tool/openapi_generator_cache';
    final mockArguments = ['--config', mockConfigPath, 'generate'];

    // Mock functions
    Future<Map<String, dynamic>> mockLoadConfig(String path) async {
      expect(path, mockConfigPath);
      return {
        ConfigKeys.openapiGeneratorVersion: mockVersion,
        ConfigKeys.jarCachePath: mockCacheDir,
        ConfigKeys.customGeneratorUrls: [],
      };
    }

    Future<void> mockDownloadJar(String url, String outputPath) async {
      expect(url, contains(mockVersion)); // Ensure URL is correctly constructed
      expect(outputPath, contains(mockCacheDir)); // Check output path location
    }

    Future<void> mockExecuteWithClasspath(
        List<String> jarPaths, List<String> args,
        {String? javaExecutable}) async {
      expect(jarPaths, isNotEmpty); // JARs should be included in classpath
      expect(args, contains('generate')); // Check arguments passed correctly
    }

    void mockLog(String message) {
      logBuffer.writeln(message); // Capture log messages
    }

    // Run the test
    await runMain(
      arguments: mockArguments,
      loadConfig: mockLoadConfig,
      downloadJar: mockDownloadJar,
      executeWithClasspath: mockExecuteWithClasspath,
      log: mockLog,
    );

    // Verify log output
    expect(
        logBuffer.toString(), contains('Using config file: $mockConfigPath'));
    expect(logBuffer.toString(),
        isNot(contains('Using configured Java executable:')));
  });

  test('runMain handles errors gracefully and sets exitCode to 1', () async {
    final logBuffer = StringBuffer();
    final mockArguments = ['--config', 'nonexistent_config.json'];

    // Mock functions
    Future<Map<String, dynamic>> mockLoadConfig(String path) async {
      throw FileSystemException('File not found', path);
    }

    Future<void> mockDownloadJar(String url, String outputPath) async {
      fail('downloadJar should not be called on error');
    }

    Future<void> mockExecuteWithClasspath(
        List<String> jarPaths, List<String> args,
        {String? javaExecutable}) async {
      fail('executeWithClasspath should not be called on error');
    }

    void mockLog(String message) {
      logBuffer.writeln(message);
    }

    // Run the test with error
    await runMain(
      arguments: mockArguments,
      loadConfig: mockLoadConfig,
      downloadJar: mockDownloadJar,
      executeWithClasspath: mockExecuteWithClasspath,
      log: mockLog,
    );

    // Verify the exit code and log output
    expect(exitCode, equals(1));
    expect(logBuffer.toString(), contains('Error: FileSystemException'));
  });

  // New Test: Check execution of additional commands from config
  test(
      'additional commands in config are appended to end of generation command.',
      () async {
    final mockCommands = 'validate generate';
    final configData = {
      ConfigKeys.openapiGeneratorVersion: '5.0.0',
      ConfigKeys.additionalCommands: mockCommands,
      ConfigKeys.jarCachePath: '.dart_tool/openapi_generator_cache',
    };

    var executedCommands = <String>[];
    Future<void> mockExecuteWithClasspath(
        List<String> jarPaths, List<String> args,
        {String? javaExecutable}) async {
      executedCommands.addAll(args);
    }

    await runMain(
      arguments: ['gen'],
      loadConfig: (p0) async => configData,
      downloadJar: (p0, p1) async {},
      executeWithClasspath: mockExecuteWithClasspath,
      log: (p0) => print(p0),
    );

    // Verify commands executed from config
    expect(executedCommands, equals(['gen', 'validate generate']));
  });

  test('ProcessRunner run method executes and prints out dart version',
      () async {
    // Define the expected input arguments
    const executable = 'dart';
    final arguments = ['--version'];

    // Create an instance of ProcessRunner
    final processRunner = ProcessRunner();

    // Execute the run method and verify the result
    final result = await processRunner.run(executable, arguments);
    expect(result.stdout, contains('Dart SDK version'));
    expect(result.exitCode, equals(0));
  });
}

class TestProcessRunner extends ProcessRunner {
  Future<ProcessResult> Function(String executable, List<String> arguments,
      {Map<String, String>? environment,
      String? workingDirectory,
      bool? runInShell}) runDelegate;

  TestProcessRunner({required this.runDelegate});

  @override
  Future<ProcessResult> run(String executable, List<String> arguments,
      {Map<String, String>? environment,
      String? workingDirectory,
      bool runInShell = false}) {
    return runDelegate.call(executable, arguments,
        environment: environment,
        workingDirectory: workingDirectory,
        runInShell: runInShell);
  }
}
