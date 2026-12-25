# flutter-clean-arch

A starter for Flutter apps that sign in to an API: Clean Architecture with
BLoC/Cubit, repositories and GetIt. It has three features (sign-in, profile,
remote config), and the layers are not a promise but a test: a wrong import
fails it.

## Start

You need Flutter 3.47 or newer. The API is in the repository too, as a small
server that keeps everything in memory:

```bash
flutter pub get
dart run tool/mock_api.dart
```

And in a second terminal:

```bash
flutter run -d chrome
```

Sign in as `demo@example.com` with `demo password`. The access token lives 15
seconds (`--access-seconds` changes that), so a few reloads are enough to see
`401`, `POST /api/v1/auth/refresh` and the repeated request in the log of the
server. Stop the server and reload the app to see the saved copy.

For another server add `--dart-define=API_URL=https://api.example.com`. Plain
`http` is refused unless the server is on your own machine. An Android emulator
reaches that one as `http://10.0.2.2:8080`.

## Layers

```
lib/features/<feature>/
  domain/         entities, use cases, repository interfaces   plain Dart
  data/           repositories, JSON, tokens                   Dio, storage
  presentation/   cubits and pages                             Flutter, BLoC
lib/core/         results, network errors, cache
lib/app/          puts it all together: GetIt and Go Router live only here
```

`test/layers_test.dart` reads the imports of every file in `lib` and compares
them with a list. The domain cannot import Flutter, a page cannot import a
repository implementation, and no feature can import another one. What two
features share goes through `lib/app`, like the maintenance banner that the
router hands to the profile page.

To add a feature, create the three folders and register its classes in
`lib/app/dependencies.dart` and its pages in `lib/app/router.dart`. Use cases
exist only where there is a rule to keep; a cubit may call a repository
directly.

## What is already solved

**Session** (`features/auth/data/session.dart`). Requests that are rejected
together wait for one renewal and are then sent once more. This matters because
servers that rotate refresh tokens end the login when one is used twice. Being
offline signs nobody out. A sign-out during a renewal is final, and a request
of the user who left is never repeated as the next one. The token is sent to
the host of the API only.

**Cache** (`core/ttl_cache.dart`). Entries expire but can still be read, marked
as old. The profile asks the server first and falls back to a copy of up to
seven days, with its date on the screen. The config is used from the cache for
ten minutes and otherwise fetched. An answer that comes in after signing out is
not stored.

**Navigation** (`app/router.dart`). A link to a page inside waits for the
sign-in and is opened afterwards. Addresses outside the app are ignored.

**Errors** (`core/result.dart`). Expected failures are values of a sealed
`Result`. Their texts are in the ARB files, in English and Thai.

## API

| Method | Endpoint | Request | Answer |
|--------|----------|---------|--------|
| POST | `/api/v1/auth/login` | `email`, `password` | `access_token`, `refresh_token` |
| POST | `/api/v1/auth/refresh` | `refresh_token` | a new pair |
| GET | `/api/v1/users/me` | | `id`, `email`, `display_name` |
| PUT | `/api/v1/users/me` | `display_name` | the same |
| GET | `/api/v1/config` | | `profile_editing`, `maintenance_message` |

A `401` from `/auth/refresh` ends the session. No other answer does.

## Android build

```bash
flutter build apk --debug
flutter build apk --release
```

Built with JDK 17 and, from the Android SDK, platform 36, build tools 36.0.0 and
NDK 28.2.13676358. The files are in `build/app/outputs/flutter-apk/`.

## Tests

```bash
flutter analyze
flutter test
```

The tests run the real app and the real Dio against the server of
`tool/mock_api.dart`, connected without a socket, with a clock that they move
themselves.

One more test signs in on a device, with its real key store, disk and network:

```bash
dart run tool/mock_api.dart --access-seconds 3
flutter test integration_test -d <device>
```

After changing a class with `@JsonSerializable`, run
`dart run build_runner build`. After changing a text, run `flutter gen-l10n`.

## Limits

- Checked so far in Chrome and on an iOS 26.2 simulator. The Android app was
  built, as debug and as release APK, but never run on a phone or an emulator,
  so the Keystore is covered only by the mock of the plugin.
- Tokens are in the Keychain or behind the Android Keystore. In a browser they
  can only be as safe as the page itself; for a web app prefer cookies that
  scripts cannot read.
- In a browser, use one tab. Tabs do not tell each other about a renewal, so the
  second one sends a refresh token that was used already. The mock server ends
  the session of both then.
- The profile copy (name and email) is in a Hive box that is not encrypted. It
  is deleted when the user signs out.
- Signing out happens on the device. The API above has no endpoint that tells
  the server.
- The iOS Keychain survives deleting the app, so a new installation can start
  signed in.
- Changes need a connection; there is no queue for later.
- `profile_editing` hides the button. A server that means it must refuse the
  request too.
- Android release builds are signed with the debug key of the template, and app
  id and icons are placeholders.
