# Android build

`export_presets.cfg` has an "Android" preset (configuration only). No APK has been built or tested yet.
Nothing below is done automatically; each step is for the person who builds.

1. Install the Godot 4.7.2 export templates (Editor > Manage Export Templates) if `android_release.apk` is missing.
2. Install OpenJDK 17 and the Android SDK (platform-tools, build-tools and platform versions listed in the Godot
   "Exporting for Android" manual). Set both paths in Editor Settings > Export > Android.
3. Turn on Project Settings > Rendering > Textures > VRAM Compression > Import ETC2 ASTC (Godot requires it for Android),
   then let the editor reimport.
4. Debug build: Godot uses its debug keystore. Release build: create your own keystore with `keytool`, keep it and its
   passwords outside the repository, and enter them in the preset (Godot stores them in `.godot/export_credentials.cfg`,
   which is not committed). Losing the keystore means you cannot update a published app.
5. Export: `godot --headless --path . --export-debug "Android" build/android/SuViet.apk`
6. Test on a real phone or tablet: touch controls, back button, landscape, text size, save and delete all data.

Notes: the preset requests no internet permission, so the optional AI tutor proxy does not work on Android.
Package id `io.github.vdat18.suviet` must be final before any store release. Publishing on a store also needs an
`.aab` (Gradle build) and the store's own rules for children's apps.
