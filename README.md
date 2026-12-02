# KiwiText

Прототип приложения для Android и Windows: заметки, тексты и напоминания.
Крупная птица киви со срезом плода, маленькая **T** — за её правым боком.

## Стек

- Flutter 3.50 / Dart 3.14
- `material_ui`, `flutter_quill`, `shared_preferences`
- `audioplayers`, `file_picker`, `home_widget`
- Windows: Electron-обёртка над Flutter Web
- Android: подписанный release APK / AAB, home-screen виджеты

## Возможности

- Заметки-мозаика 1/2/3 в ряд, цвета, шрифты, поиск, корзина.
- Rich-редактор текстов с полной панелью инструментов и шаблонами.
- Напоминания: режимы «Уведомление»/«Будильник», 4 встроенных звука и свой файл.
- Android-виджеты с настройкой стиля, цвета, картинки и количества.
- 5 стилей, включая жидкое стекло.

## Стили

- Стандартный
- **Жидкое стекло** — новый стиль: матовое размытие, стеклянные панели,
  плавающая нижняя панель, блики и глубина.
- Минималистичный
- Подробный
- Реалистичный (пробковая доска)

## Сборка

```powershell
flutter pub get
flutter build web --release --base-href=/
flutter build apk --release
flutter build appbundle --release

cd desktop
npm install
npm run dist
```

Готовые файлы и инструкция по RuStore: `release/README.md`.

## Готовые ярлыки

На рабочем столе созданы:

- **KiwiText - Windows** — запускает `release/KiwiText.exe`.
- **KiwiText - Android (APK)** — открывает папку релиза с выделенным APK,
  чтобы быстро отправить его на телефон.

Артефакты лежат в `release/`.
