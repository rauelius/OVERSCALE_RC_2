# Android test builds (Nov 16, 2026)

`.github/workflows/android.yml` makes the Android Demo APK, for testing on a
phone with a Bluetooth controller. It is started by hand.

## The signing key
Android only installs signed apps, and a new version installs over the old
one (keeping the save) only when both are signed with the same key.

- The key lives in two GitHub Actions secrets, added on GitHub by Rauel:
  `ANDROID_KEYSTORE_BASE64` (the keystore file, base64) and
  `ANDROID_KEYSTORE_PASSWORD`. The key's alias must be `overscalerc2`.
- Without them, the workflow makes a throwaway key for that run. The APK
  installs, but the previous test APK has to be uninstalled first (its save
  goes with it).
- Keys and passwords are never committed to the repo. Claude sessions
  cannot set Actions secrets (the proxy blocks that API).
- A Google Play upload key, if the game ever goes to Play, is a separate key.
