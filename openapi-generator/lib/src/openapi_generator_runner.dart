import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:logging/logging.dart';
import 'package:openapi_generator/src/determine_flutter_project_status.dart';
import 'package:openapi_generator/src/gen_on_spec_changes.dart';
import 'package:openapi_generator/src/models/output_message.dart';
import 'package:openapi_generator/src/process_runner.dart';
import 'package:openapi_generator/src/utils.dart';
import 'package:openapi_generator/src/validate_serializer.dart';
import 'package:openapi_generator_annotations/openapi_generator_annotations.dart'
    as annots;
import 'package:openapi_generator_cli/generator_config.dart';
import 'package:path/path.dart' as path;
import 'package:source_gen/source_gen.dart';

import 'models/command.dart';
import 'models/generator_arguments.dart';

class OpenapiGenerator extends GeneratorForAnnotation<annots.Openapi> {
  final ProcessRunner _processRunner;

  OpenapiGenerator(this._processRunner);

  @override
  FutureOr<String> generateForAnnotatedElement(
      Element element, ConstantReader annotation, BuildStep buildStep) async {
    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message: [
          '\n',
          ':::::::::::::::::::::::::::::::::::::::::::',
          '::      Openapi generator for dart       ::',
          ':::::::::::::::::::::::::::::::::::::::::::',
        ].join('\n'),
      ),
    );

    try {
      if (element is! ClassElement) {
        final friendlyName = element.displayName;

        throw InvalidGenerationSourceError(
          'Generator cannot target `$friendlyName`.',
          todo: 'Remove the [Openapi] annotation from `$friendlyName`.',
        );
      } else {
        // Transform the annotations.
        final args = GeneratorArguments(annotations: annotation);
        validateSerializer(args.generator, args.additionalProperties,
            File(ConfigDefaults.configFileName));

        // Determine if the project has a dependency on the flutter sdk or not.
        final baseCommand = await checkPubspecAndWrapperForFlutterSupport(
                wrapper: args.wrapper, providedPubspecPath: args.pubspecPath)
            ? 'flutter'
            : 'dart';

        return await generatorV2(
            args: args, baseCommand: baseCommand, buildStep: buildStep);
      }
    } on InvalidGenerationSourceError {
      rethrow;
    } catch (e, st) {
      late OutputMessage communication;
      if (e is! OutputMessage) {
        communication = OutputMessage(
          message: '- There was an error generating the spec.',
          level: Level.SEVERE,
          additionalContext: e,
          stackTrace: st,
        );
      } else {
        communication = e;
      }

      logOutputMessage(log: log, communication: communication);
    }
    return '';
  }

  /// Runs the OpenAPI compiler with the given [args].
  Future<void> runOpenApiJar({required GeneratorArguments arguments}) async {
    final args = arguments.jarArgs;
    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message:
            'Running following command to generate openapi client - [ ${args.join(' ')} ]',
      ),
    );

    if (arguments.cleanSubOutputDirectory != null) {
      arguments.cleanSubOutputDirectory?.forEach((directory) {
        final childDirectory =
            Directory('${arguments.outputDirectory}/${directory.toString()}');
        if (childDirectory.existsSync() &&
            childDirectory.listSync().isNotEmpty) {
          try {
            final outputDirectory = Directory('${arguments.outputDirectory}')
                .resolveSymbolicLinksSync();
            // Make sure is sub directory, avoid ../../
            if (childDirectory
                .resolveSymbolicLinksSync()
                .startsWith(outputDirectory)) {
              childDirectory.delete(recursive: true);
            }
          } catch (e, st) {
            logOutputMessage(
              log: log,
              communication: OutputMessage(
                message: 'Output directory already empty',
                additionalContext: e,
                stackTrace: st,
                level: Level.WARNING,
              ),
            );
          }
        }
      });
    }

    // Ensure the output directory exists before invoking the JAR so the Java
    // process can write its output (fixes #164: No such file or directory when
    // outputDirectory does not yet exist).
    if (arguments.outputDirectory != null) {
      final outDir = Directory(arguments.outputDirectory!);
      // Clean the entire output directory when requested (#19)
      if (arguments.cleanOutputDirectory) {
        final projectDirectory = Directory.current.resolveSymbolicLinksSync();
        final outputDirectory = outDir.existsSync()
            ? outDir.resolveSymbolicLinksSync()
            : path.normalize(path.absolute(outDir.path));
        final isRootDirectory =
            path.equals(outputDirectory, path.rootPrefix(outputDirectory));
        final isProjectDirectory =
            path.equals(outputDirectory, projectDirectory);
        final isProjectParentDirectory =
            path.isWithin(outputDirectory, projectDirectory);
        if (isRootDirectory || isProjectDirectory || isProjectParentDirectory) {
          return Future.error(
            OutputMessage(
              message: [
                'Refusing to clean outputDirectory because it would delete the current project, a parent directory, or a filesystem root.',
                'Set outputDirectory to a dedicated generated output directory before using cleanOutputDirectory.',
              ].join('\n'),
              level: Level.SEVERE,
              additionalContext:
                  'outputDirectory: $outputDirectory\nprojectDirectory: $projectDirectory',
              stackTrace: StackTrace.current,
            ),
          );
        }
        if (outDir.existsSync()) {
          outDir.deleteSync(recursive: true);
        }
      }
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }
    }

    // Name of the package and path to the CLI script (typically just the package name if it's set up correctly)
    // runInShell: true on all platforms so that `dart` is resolved via PATH on
    // Linux/macOS even when the environment is not inherited (fixes #164).
    ProcessResult result;
    result = await _processRunner.run(
      'dart',
      [
        'run',
        'openapi_generator_cli:main',
        ...args,
      ],
      workingDirectory: Directory.current.path,
      runInShell: true,
    );
    var outputDir = path.isRelative(arguments.outputDirectory!)
        ? path.normalize(
            path.join(Directory.current.path, arguments.outputDirectory!))
        : path.normalize(arguments.outputDirectory!);
    var outputFolderExists = Directory(outputDir).existsSync();
    if (!outputFolderExists) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: [
            '\n\n::::::::::::::::::::::::\n::     Seems the code may not have been generated. If you do not find more info in the logs, set debugLogging to true on your annotation and try again.\n::::::::::::::::::::::::',
          ].join('\n'),
          level: Level.WARNING,
        ),
      );
    }
    if (result.exitCode != 0) {
      return Future.error(
        OutputMessage(
          message: 'Client SDK generation failed. Generator output:',
          level: Level.SEVERE,
          additionalContext: result.stderr,
          stackTrace: StackTrace.current,
        ),
      );
    } else {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: [
            if (arguments.isDebug) result.stdout,
            'Openapi generator completed successfully.',
          ].join('\n'),
        ),
      );
    }
  }

  /// Next-gen of the generation.
  ///
  /// Proposal for reworking how to generated the user's changes based on spec
  /// changes vs flags. This will allow for incremental changes to be generated
  /// in the specification instead of only running when the configuration file
  /// changes as it should be relatively stable.
  FutureOr<String> generatorV2(
      {required GeneratorArguments args,
      required String baseCommand,
      required BuildStep buildStep}) async {
    final annotatedPath = buildStep.inputId.path;
    if (args.isRemote) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message:
              'Using a remote specification. build_runner cannot track remote spec changes automatically, so rerun the generator when the remote spec changes.',
          level: Level.WARNING,
        ),
      );
    }
    try {
      // Notify build_runner of dependency on inputSpec
      var builderCanReadSpec = false;
      if (args.inputSpec is! annots.RemoteSpec &&
          !path.isAbsolute(args.inputSpec.path) &&
          !path.normalize(args.inputSpec.path).startsWith('..')) {
        final maybeAssetId =
            AssetId(buildStep.inputId.package, args.inputSpec.path);
        // Check if asset can be read.  If so, build_runner will mark the asset
        // as a dependency and re-run the builder when it is modified.
        builderCanReadSpec = await buildStep.canRead(maybeAssetId);
        if (!builderCanReadSpec) {
          logOutputMessage(
            log: log,
            communication: OutputMessage(
              message: [
                ':: Looks like you havent added the spec file [${args.inputSpec.path}] to your build.yaml.',
                ':: This is needed for this package to monitor changes to the spec file.',
                ':: Find out more here: https://github.com/gibahjoe/openapi-generator-dart/tree/master?tab=readme-ov-file#skipifspecisunchanged-is-deprecated',
                '\n',
              ].join('\n'),
              level: Level.WARNING,
            ),
          );
        }
      } else if (args.inputSpec is! annots.RemoteSpec &&
          path.normalize(args.inputSpec.path).startsWith('..')) {
        logOutputMessage(
          log: log,
          communication: OutputMessage(
            message: [
              ':: Spec file [${args.inputSpec.path}] is outside the package root.',
              ':: build_runner cannot track it as a dependency, so changes to the spec will not trigger automatic rebuilds.',
              ':: Consider using an absolute path or moving the spec inside your package.',
            ].join('\n'),
            level: Level.WARNING,
          ),
        );
      }

      // Skip spec check removed - deprecated functionality
      await runOpenApiJar(arguments: args);
      await fetchDependencies(baseCommand: baseCommand, args: args);
      await generateSources(baseCommand: baseCommand, args: args);
      await formatCode(args: args).then(
        (_) {},
        onError: (e, st) => logOutputMessage(
          log: log,
          communication: OutputMessage(
            message: 'Failed to format generated code.',
            additionalContext: e,
            stackTrace: st,
            level: Level.SEVERE,
          ),
        ),
      );
    } catch (e, st) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Failed to generate content.',
          additionalContext: e,
          stackTrace: st,
          level: Level.SEVERE,
        ),
      );
    } finally {
      if (args.forceAlwaysRun) {
        await updateAnnotatedFile(annotatedPath: annotatedPath).then(
          (_) => logOutputMessage(
            log: log,
            communication: OutputMessage(
              message: 'Successfully updated annotated file.',
              level: Level.CONFIG,
            ),
          ),
          onError: (e, st) => logOutputMessage(
            log: log,
            communication: OutputMessage(
              message: 'Failed to update annotated class file.',
              level: Level.WARNING,
              additionalContext: e,
              stackTrace: st,
            ),
          ),
        );
      } else {
        logOutputMessage(
          log: log,
          communication: OutputMessage(
            message:
                'Skipped updating annotated file step because [forceAlwaysRun] was set to [${args.forceAlwaysRun}].',
            level: Level.WARNING,
          ),
        );
      }
    }
    return '';
  }

  /// Load both specs into memory and verify if there is a diff between them.
  FutureOr<bool> hasDiff({required GeneratorArguments args}) async {
    try {
      final cachedSpec = await loadSpec(
          specConfig: annots.InputSpec(path: args.cachePath), isCached: true);
      final loadedSpec = await loadSpec(specConfig: args.inputSpec);

      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: [
            'Loaded cached and current spec files.',
            if (args.isDebug) ...[
              jsonEncode(cachedSpec),
              jsonEncode(loadedSpec)
            ],
          ].join('\n'),
        ),
      );

      return isSpecDirty(cachedSpec: cachedSpec, loadedSpec: loadedSpec);
    } catch (e, st) {
      return Future.error(
        OutputMessage(
          message: 'Failed to check diff status.',
          level: Level.SEVERE,
          additionalContext: e,
          stackTrace: st,
        ),
      );
    }
  }

  /// Conditionally generates the new sources based on the [args.runSourceGen] &
  /// [args.generator].
  FutureOr<void> generateSources(
      {required String baseCommand, required GeneratorArguments args}) async {
    if (!args.runSourceGen) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Skipping source gen step due to flag being set.',
          level: Level.WARNING,
        ),
      );
      return;
    }
    if (!args.shouldGenerateSources) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Skipping source gen because generator does not need it.',
        ),
      );
      return;
    }
    return await runSourceGen(baseCommand: baseCommand, args: args).then(
      (_) => logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Sources generated successfully.',
        ),
      ),
      onError: (e, st) => Future.error(
        OutputMessage(
          message: 'Could not complete source generation',
          additionalContext: e,
          stackTrace: st,
          level: Level.SEVERE,
        ),
      ),
    );
  }

  /// Runs build_runner on the newly generated library in [args.outputDirectory].
  Future<void> runSourceGen(
      {required String baseCommand, required GeneratorArguments args}) async {
    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message: 'Running source code generation.',
      ),
    );
    final command = Command(
        executable: baseCommand,
        arguments: 'pub run build_runner build --delete-conflicting-outputs'
            .split(' ')
            .toList(),
        wrapper: args.wrapper);

    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message: '${command.executable} ${command.arguments.join(' ')}',
      ),
    );

    ProcessResult results;
    results = await _processRunner.run(
      command.executable,
      command.arguments,
      runInShell: true,
      workingDirectory: args.outputDirectory,
    );

    if (results.exitCode != 0) {
      return Future.error(
        OutputMessage(
          message: 'Failed to generate source code. Build Command output:',
          level: Level.SEVERE,
          additionalContext: [
            results.stderr,
            'Generator arguments: ${args.jarArgs.join(' ')}',
          ].where((message) => message.toString().isNotEmpty).join('\n'),
          stackTrace: StackTrace.current,
        ),
      );
    } else {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Codegen completed successfully.',
        ),
      );
    }
  }

  /// Conditionally fetches the dependencies in the newly generate library.
  FutureOr<void> fetchDependencies(
      {required String baseCommand, required GeneratorArguments args}) async {
    if (!args.shouldFetchDependencies) {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Skipping install step because flag was set.',
          level: Level.WARNING,
        ),
      );
      return;
    }
    final command = Command(
        executable: baseCommand,
        arguments: ['pub', 'get'],
        wrapper: args.wrapper);

    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message:
            'Installing dependencies with generated source. [${command.executable} ${command.arguments.join(' ')}] in dir [${args.outputDirectory}]',
      ),
    );

    ProcessResult results;
    results = await _processRunner.run(
      command.executable,
      command.arguments,
      runInShell: true,
      workingDirectory: args.outputDirectory,
    );

    if (results.exitCode != 0) {
      return Future.error(
        OutputMessage(
          message: 'Install within generated sources failed.',
          level: Level.SEVERE,
          additionalContext: results.stderr,
          stackTrace: StackTrace.current,
        ),
      );
    }
    logOutputMessage(
      log: log,
      communication: OutputMessage(
        message: [
          if (args.isDebug) results.stdout,
          'Install completed successfully.',
        ].join('\n'),
      ),
    );
  }

  /// Update the currently cached spec with the [updatedSpec].
  Future<void> updateCachedSpec({
    required Map<String, dynamic> updatedSpec,
    required String cachedPath,
  }) async =>
      cacheSpec(spec: updatedSpec, outputLocation: cachedPath);

  Future<void> updateAnnotatedFile({required String annotatedPath}) async {
    // The should exist since that is what triggered the build to begin with so
    // there is no point in verifying it exists. It is also a relative file since
    // it exists within the project.
    final f = File(annotatedPath);
    var content = f.readAsLinesSync();
    final now = DateTime.now().toIso8601String();
    final generated = '$lastRunPlaceHolder: $now';
    if (content.first.contains(lastRunPlaceHolder)) {
      content = content.sublist(1);
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Found generated timestamp. Updating with $now',
        ),
      );
    } else {
      logOutputMessage(
        log: log,
        communication: OutputMessage(
          message: 'Creating generated timestamp with $now',
        ),
      );
    }
    try {
      content.insert(0, generated);
      f.writeAsStringSync(content.join('\n'), flush: true);
    } catch (e, st) {
      return Future.error(
        OutputMessage(
          message: 'Failed to update the annotated class file.',
          additionalContext: e,
          stackTrace: st,
          level: Level.SEVERE,
        ),
      );
    }
  }

  /// Format the generated code in the output directory.
  Future<void> formatCode({required GeneratorArguments args}) async {
    final command = Command(executable: 'dart', arguments: ['format', './']);
    ProcessResult result;

    result = await _processRunner.run(
      command.executable,
      command.arguments,
      workingDirectory: args.outputDirectory,
      runInShell: true,
    );

    if (result.exitCode != 0) {
      return Future.error(
        OutputMessage(
          message: 'Failed to format generated code.',
          additionalContext: result.stderr,
          stackTrace: StackTrace.current,
          level: Level.SEVERE,
        ),
      );
    } else {
      logOutputMessage(
          log: log,
          communication:
              OutputMessage(message: 'Successfully formatted code.'));
    }
  }
}
