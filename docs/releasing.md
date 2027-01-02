# Releasing

`.github/workflows/release.yml` builds one signed APK for each processor type: `arm64-v8a` (nearly every phone), `armeabi-v7a` (older phones) and `x86_64` (emulators). A release is only drafted, and a person publishes it. In a public repository, though, anyone signed in to GitHub can download a run's signed APKs from its page for a week.

## Before the first signed release

Two things can't be changed once people have installed it, because Android would treat the update as a different app:

- **The application id**, `applicationId` in `android/app/build.gradle.kts`. It is still `com.mono.container`.
- **The signing key.** If it is lost, nobody can be sent an update again.

## Set up signing once

1. On your own computer, make the key. `keytool` asks for a password:

   ```sh
   keytool -genkeypair -storetype PKCS12 -keystore spacon-release.p12 \
     -alias spacon -keyalg RSA -keysize 4096 -validity 10000
   ```

   The name it asks for is public: it is in every APK.
2. Keep the file and its password in two separate safe places. Never commit it.
3. Under **Settings > Environments**, make an environment called `release`. Under **Deployment branches and tags**, choose **Selected branches and tags** and add the branch `main` and the tag `v*`, so a build of another branch can't use the key. Then add three environment secrets there:

   | Secret | Value |
   |---|---|
   | `SPACON_KEYSTORE_BASE64` | the file as one line of text: `base64 -w0 spacon-release.p12` (macOS: `base64 -i spacon-release.p12`) |
   | `SPACON_KEYSTORE_PASSWORD` | the password |
   | `SPACON_KEY_ALIAS` | `spacon` |

Only the workflow's `Sign` step sees them. The build, which runs every dependency's code, does not.

## Make a release

1. Raise `version` in `pubspec.yaml`: both the number and the part after `+`, which Android uses to tell a newer build. Merge that.
2. To try it first, run **Release** by hand from the Actions tab. The signed APKs are at the bottom of the run's page.
3. Tag the commit on `main` with the same version, for example `v0.1.0`, and push the tag.
4. The workflow drafts a pre-release with the APKs and `SHA256SUMS`. Install the APK on a phone, edit the notes, then press **Publish release**.

The `Sign` step prints the certificate's SHA-256. It must be the same in every release.
