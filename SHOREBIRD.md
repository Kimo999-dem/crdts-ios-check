# Shorebird: instant updates for the CRDTS app

Shorebird lets us send Dart-code fixes straight to phones (a "patch") without a new Play / App Store build.

What a patch can change: Dart code (screens, logic, texts in code) and asset files (translations, images).
What still needs a new build: a new package in `pubspec.yaml`, native code (Android/iOS folders), permissions,
app icon / splash, `.env` changes that a package reads at native level.

## One-time setup (on this PC)

1. Install the Shorebird tool (PowerShell):

   ```powershell
   Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
   iwr -UseBasicParsing 'https://raw.githubusercontent.com/shorebirdtech/install/main/install.ps1' | iex
   ```

   Close and reopen the terminal, then check: `shorebird --version` and `shorebird doctor`.

2. Sign in with your own Shorebird account (opens the browser):

   ```powershell
   shorebird login
   ```

3. Connect the app (run inside `D:\karim_projects\crdts--main\crdts`):

   ```powershell
   shorebird init
   ```

   This creates `shorebird.yaml` (the app id) and adds it to `assets:` in `pubspec.yaml`. Commit both.

## Every store release (replaces `flutter build appbundle`)

```powershell
shorebird release android
```

Upload the `.aab` it prints to Google Play as usual. Only phones that install THIS release (or a later one) get
patches; phones still on an older build made with plain `flutter build` do not.

iOS (on a Mac): `shorebird release ios`, then upload to App Store Connect.

If Shorebird says the Flutter version is not supported, list the ones it has with `shorebird flutter versions list`
and add `--flutter-version=<version>` to the release command.

## Sending a fix (no new build)

```powershell
shorebird patch android
```

(`shorebird patch ios` on the Mac.) The patch is downloaded the next time the app opens and applies on the
following start. Keep the `version:` in `pubspec.yaml` the same as the release you are patching.
