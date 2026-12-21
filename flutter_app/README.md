# iRadio Corporation — Flutter client

Same design and features as the website: home, catalog with live playback, Live TV
(the i Radio 99.9 YouTube channel), about, contact and the admin area (sign in,
channel CRUD, contact inbox).

## Run it

```bash
flutter create .        # once: adds android/ ios/ web/ platform folders
flutter pub get

# Android emulator (10.0.2.2 is the host machine)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api

# iOS simulator / desktop / web
flutter run --dart-define=API_BASE_URL=http://localhost:4000/api

# real device or production
flutter run --dart-define=API_BASE_URL=https://your-server/api
```

`API_BASE_URL` must include the `/api` suffix. Start the API first:

```bash
cd ../server && npm install && npm run seed && npm start
```

## Structure

```
lib/
├── main.dart                  splash, shell, bottom navigation, mini player
├── api.dart                   REST client (public + admin endpoints, token storage)
├── models.dart                Channel, AdminUser, ContactMessage, genre labels
├── theme.dart                 brand colours and Material 3 theme
├── services/player_service.dart   just_audio wrapper shared by all screens
├── widgets/brand_widgets.dart logo, gradient button, feature card, stat tile
├── widgets/station_card.dart  station card with play / pause
├── widgets/mini_player.dart   sticky now-playing bar
└── screens/                   home, catalog, about, contact, admin
```

## Live TV

`lib/screens/live_tv_screen.dart` embeds the i Radio 99.9 channel with
`webview_flutter`:

- `Live stream` -> `https://www.youtube.com/embed/live_stream?channel=UCKkEbFWz52FVJZuJpU1l2OQ`
- `Latest uploads` -> the channel's uploads playlist (`videoseries?list=UU...`)

Open it from the Live TV icon in the app bar, the home page card, or the video
button on the player bar. On Flutter web (where `webview_flutter` has no
implementation) the screen shows a poster that opens the channel in the browser
via `url_launcher`.

## Android release

Add the internet permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Then `flutter build apk --release --dart-define=API_BASE_URL=https://your-server/api`.
