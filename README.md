# Flutter-приложение с Firebase

Учебное приложение: авторизация (email/password + **GitHub / Google**),
чтение из Firestore через `FutureBuilder` (**gif при загрузке**), запись (add),
навигация через `Navigator`, профиль с выходом.

## Запуск локально

Ключи передаются через `--dart-define` (значения: Firebase console →
Project settings → Your apps → SDK setup and configuration):

```bash
flutter create .
flutter pub get
flutter run -d chrome \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=... \
  --dart-define=FIREBASE_AUTH_DOMAIN=... \
  --dart-define=FIREBASE_STORAGE_BUCKET=... \
  --dart-define=FIREBASE_SENDER_ID=...
```

Значения по умолчанию также заданы прямо в `lib/main.dart`.

## Что включить в консоли Firebase

- Authentication → Sign-in method: **Email/Password**, **GitHub**, **Google**.
- Firestore Database: создать базу, коллекция `users` (создастся при первой записи).

## Пуши (FCM)

- Приложение при старте просит разрешение, подписывается на топик `news` и
  показывает локальное уведомление при входящем сообщении (flutter_local_notifications).
- Для Android 13+ требуется разрешение в `android/app/src/main/AndroidManifest.xml`:
  `<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />`
- Отправка тестового пуша — см. `../push-node/` (Node.js + service account key).

## Сборка

- Web: `flutter build web --release`
- APK: `flutter build apk --release`

## CI (GitHub Actions)

- `web-pages.yml` — сборка web и деплой на GitHub Pages.
- `android-apk.yml` — analyze, сборка APK, загрузка в артефакты и в release.
- `ios-testflight.yml` — шаблон iOS → TestFlight (macos-latest). Включится
  после того, как в репозиторий лягут файлы подписи в папку `signing/`
  (Certificates.p12, Profile.mobileprovision, ExportOptions.plist, .p8-ключ),
  и в воркфлоу будут подставлены реальные значения вместо `ВАШ_*`.
