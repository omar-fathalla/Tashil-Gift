#!/bin/sh
# TAG-349: the iOS twin of the check in android/app/build.gradle.kts. The first
# build phase of Runner runs it, so a flavor built with the other APP_ENV stops
# here, not on the phone. The app itself checks too
# (lib/core/config/firebase_env_options.dart).
#
# Xcode gives CONFIGURATION ("Release-dev") and DART_DEFINES (base64, commas).
flavor="${CONFIGURATION##*-}"
app_env=prod
emulator=false

old_ifs="$IFS"
IFS=,
for item in $DART_DEFINES; do
  define="$(printf '%s' "$item" | base64 --decode)"
  case "$define" in
    APP_ENV=*) app_env="${define#APP_ENV=}" ;;
    FIREBASE_EMULATOR=*) emulator="${define#FIREBASE_EMULATOR=}" ;;
  esac
done
IFS="$old_ifs"

if [ "$emulator" = true ]; then
  case "$CONFIGURATION" in
    Debug*) exit 0 ;;
  esac
  echo "error: FIREBASE_EMULATOR=true needs a debug build: use --debug."
  exit 1
fi

if [ "$flavor" != "$app_env" ]; then
  echo "error: Flavor '$flavor' was built with APP_ENV=$app_env. Use --flavor dev --dart-define=APP_ENV=dev, or --flavor prod alone."
  exit 1
fi
