# kalendae for Android

Use Flutter 3.50.3 with a compatible Android toolchain. From this directory run flutter pub get, flutter analyze, flutter test and flutter build apk --debug. The Flutter CLI generates missing Gradle wrapper files. Provision the first user in the web client. Enter the HTTPS origin and local account credentials. HTTPS requires a trusted certificate. First login requires network access. For an isolated HTTP test server, follow the [LAN sign-in instructions](../README.md#local-android-testing).

This development build keeps one signed-in household account per installation. A local SQLite snapshot and a durable write queue remain on the device until sign-out. Credentials use secure storage. Android backups are disabled. Keep a device lock enabled. Inexact alarms may be delayed by Android. Notification permissions, reboot behavior and release signing require on-device checks before production.
