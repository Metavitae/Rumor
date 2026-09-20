/// Non-web platforms: no compass source wired yet, so the HUD holds
/// north-up. (The app ships as web/PWA first.)
Stream<double> headingStream() => const Stream<double>.empty();
