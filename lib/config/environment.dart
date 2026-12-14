/// ─────────────────────────────────────────────────────────────────────────
///  Which API the app talks to.
///
///  Change [defaultEnvironment] below, or switch on the sign-in screen:
///  in debug builds, tap the "Server" box under "Welcome back".
///  The switch is remembered on the phone until you change it again.
///
///  Release builds (flutter build apk/appbundle) always use production.
/// ─────────────────────────────────────────────────────────────────────────
library;

enum AppEnvironment { development, production }

/// Used until you pick another one on the sign-in screen.
const AppEnvironment defaultEnvironment = AppEnvironment.development;

/// Production (live) API.
const String productionUrl = 'https://lqadmin.com';

/// Development API: luqman-app.Server run from Visual Studio / `dotnet run`
/// (https profile, port 7179). Leave empty to pick the address automatically:
///   Android emulator  -> https://10.0.2.2:7179  (the emulator's name for your PC)
///   iOS simulator/web -> https://localhost:7179
/// On a real phone use your PC's Wi-Fi address instead, e.g. https://192.168.1.20:7179
/// (you can also type it on the sign-in screen).
const String developmentUrl = '';

const int developmentPort = 7179;
