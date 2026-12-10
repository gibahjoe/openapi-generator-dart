[![pub package](https://img.shields.io/pub/v/openapi_generator_cli.svg)](https://pub.dev/packages/openapi_generator_cli)

CLI generator wrapper for dart/flutter implementation of openapi client code generation.

OpenAPI Generator allows generation of API client libraries (SDK generation), server stubs, 
documentation and configuration automatically given an OpenAPI Spec. 
Please see [OpenAPITools/openapi-generator](https://github.com/OpenAPITools/openapi-generator) for more information

[license](https://github.com/gibahjoe/openapi-generator-dart/blob/master/openapi-generator-annotations/LICENSE).

## Usage

### CLI
Run

```cmd
dart pub global activate openapi_generator_cli
```

Then you can run the generator using the command below.
```cmd
openapi-generator generate -i http://127.0.0.1:8111/v3/api-docs -g dart
```
See [OpenAPITools/openapi-generator](https://github.com/OpenAPITools/openapi-generator) for more commands

Note:
Pub installs executables into `{flutter sdk dir}/.pub-cache/bin`, which has to be in your `PATH` for the above command to work.

### Dart/Flutter

You can use this package also using the openapi-generator dart plugin that helps you configure the appropriate commands. You can find it [here](https://pub.dev/packages/openapi_generator) 

### Select a Java executable

To select Java for this project without changing your system `PATH`, add
`javaExecutable` to `openapi_generator_config.json` in the directory where you run
the generator (or `build_runner`). For example, to use Android Studio's JDK on Windows:

```json
{
  "javaExecutable": "C:/Program Files/Android/Android Studio/jbr/bin/java.exe"
}
```

Use the absolute path to the **executable**, not the JDK directory. On macOS or
Linux, use the path to `bin/java`. Omit the setting or use `null` to keep
using `java` from `PATH`. When an override is set, the CLI prints
`Using configured Java executable: <path>` before launching Java. To see CLI
output on a successful `build_runner` run, set `debugLogging: true` on
`@Openapi` and run `dart run build_runner build --verbose`.


## Known Issues
### Dependency issues/conflicts
This is not an issue with this library but with flutter/dart in general. If you are having issues with dependencies, what
you can do is make use of dependency overrides. This is added to the pubspec.yaml of the generated package and then the pubspec
must be added to the .openapi-generator-ignore of the generated package.
For example, let's assume you want to override the analyzer package for the generated source

in generatedsource/pubspec.yaml add the following
```yaml
dependency_overrides:
    analyzer: 1.0.0
```
Then in generatedsources/.openapi-generator-ignore, add the below so that the pubspec is not overwritten next time you run source gen
```
pubspec.yaml
```

The above steps are usefull when you have issues with dependency conflicts, clashes. You can even use it to upgrade the
library packages in the generated source.

## Known Issues

Check out the known issues article here [Known Issues](../openapi-generator-annotations/README.md#known-issues)

## Contributing

Please read our [Contributing guidelines](../CONTRIBUTING.md) before submitting a Pull Request.

## Features and bugs

Please file feature requests and bugs at the [issue tracker][tracker].

[tracker]: https://github.com/gibahjoe/openapi-generator-dart/issues

<a href="https://www.buymeacoffee.com/gibahjoe" target="_blank"><img src="https://bmc-cdn.nyc3.digitaloceanspaces.com/BMC-button-images/custom_images/orange_img.png" alt="Buy Me A Coffee" style="height: auto !important;width: auto !important;" ></a>
