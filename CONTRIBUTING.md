# Contributing

Bug reports, questions and small fixes are welcome. For anything bigger, please open an issue first so we can agree on the approach.

## Before you open a pull request

Run the same checks as CI:

```sh
flutter analyze
flutter test
flutter build apk --debug
cd android && ./gradlew :app:testDebugUnitTest
```

`flutter analyze` and `flutter test` never compile the Kotlin engine, so please run the last two as well if you touched `android/`. The text shown in the app comes from the design file, so don't reword it in a code change.

Keep each pull request to one change, and say in the description how you tested it.
