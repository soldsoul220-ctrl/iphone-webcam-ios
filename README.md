# iPhone Webcam: iPhone как веб-камера для Windows

```
iPhone (приложение, камера) --WebRTC видео--> ПК (сервер + страница просмотра) --> OBS --> "OBS Virtual Camera" --> Zoom / Discord / ...
          \__ сигнализация через Cloudflare Tunnel (работает из любой сети) __/
```

Идти по порядку:

1. `docs/01-INSTALL-IPHONE-APP.md`: собрать приложение на GitHub и поставить через AltStore (без Mac, бесплатный Apple ID).
2. `docs/02-USE-AND-OBS.md`: запуск `iphone-webcam-web\Start-Webcam.bat`, подключение по QR, OBS.
3. `docs/03-TROUBLESHOOTING.md`: проблемы, TURN для мобильного интернета, ограничения.

Папки:
- `iphone-webcam-web/`: сервер и страницы (Node.js, Socket.IO). Продолжение вашего `iphone-webcam-web`.
- `iphone-webcam-ios/`: исходники приложения (Swift) и сборка на GitHub Actions. Загружается в GitHub.
- `legacy/`: ваши прежние файлы без изменений (старая веб-версия, Expo-приложение, документы).
  Expo-приложение не используется: оно только показывало превью камеры, а сборка iOS из него требует Mac или платный Apple Developer.

Экран телефона можно гасить во время работы: см. «Экран телефона во время работы» в `docs/02-USE-AND-OBS.md`.
