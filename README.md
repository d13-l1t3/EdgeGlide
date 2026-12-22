# EdgeGlide

A small macOS menu bar utility. When you press the trackpad, drag, and stop your finger at the edge, the cursor keeps moving in the same direction.

[По-русски](#по-русски)

## How it works

- Works only while the trackpad is pressed: dragging files, selecting text, drawing a selection box.
- Starts when the finger travelled towards an edge and stopped near it. Pressing right at the edge does nothing.
- Stops when you release the press, lift the finger, or move it more than 1.5 mm.
- Speed and edge width are set from the menu bar icon. The menu is in Russian.

## Build and run

Requires Xcode or its command line tools. Tried on macOS 27.3, Apple silicon, with a built-in trackpad.

```bash
./build.sh
open EdgeGlide.app
```

Then allow it in System Settings → Privacy & Security:

- macOS 27.3: **System & App Protection Override**, "Control Your Entire Mac and All Apps"
- earlier versions: **Accessibility**

This is a very broad permission. EdgeGlide uses it only to move the cursor. It does not read the screen or keyboard and makes no network requests.

The app is signed ad hoc, so macOS may ask for the permission again after a rebuild.

## Development

- `Tracker.swift`: decides when to glide and where
- `Trackpad.swift`: reads touches
- `main.swift`: moves the cursor, menu
- `./test.sh`: logic tests on simulated movements
- `EdgeGlide.app/Contents/MacOS/EdgeGlide --probe`: prints touches for 8 seconds without moving the cursor

Touches are read through Apple's private `MultitouchSupport` framework, so a macOS update may break the app.

## По-русски

Утилита для строки меню macOS. Если нажать на тачпад, повести палец и остановить его у края, курсор продолжит ехать в ту же сторону. Без нажатия она ничего не делает.

Соберите её командой `./build.sh`, откройте `EdgeGlide.app` и дайте доступ в «Системные настройки → Конфиденциальность и безопасность»:

- macOS 27.3: **«Обход защиты системы и приложений»**, «Управление Mac и всеми приложениями»
- более ранние версии: **«Универсальный доступ»**

Это очень широкое разрешение. EdgeGlide использует его только для перемещения курсора: экран и клавиатуру не читает, в сеть не ходит.

Скорость и ширина полосы у края настраиваются в меню значка.
