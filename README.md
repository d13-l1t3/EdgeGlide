# EdgeGlide

Never run out of trackpad while dragging on a Mac.

Press the trackpad, drag, and stop your finger near the edge: the cursor keeps moving in the same direction until you let go. EdgeGlide is a small app that lives in the menu bar.

## When it works

| You do this | What happens |
| --- | --- |
| Press, drag to an edge, and hold your finger there | The cursor keeps going |
| Release the press, lift your finger, or move it more than 1.5 mm | The cursor stops gliding |
| Move the cursor without pressing | Nothing, the trackpad behaves as usual |
| Press right at the edge without dragging | Nothing |

It is useful for moving files and windows, selecting text, and drawing selection boxes.

## Install

There is no ready-made download yet, so you build the app yourself. You need macOS 13 or later and Xcode or its command line tools (`xcode-select --install`).

1. Get the code and build it:

   ```bash
   git clone https://github.com/d13-l1t3/EdgeGlide.git
   cd EdgeGlide
   ./build.sh
   ```

2. Open the app. A cursor icon appears in the menu bar.

   ```bash
   open EdgeGlide.app
   ```

3. Let it move the cursor. Open **System Settings → Privacy & Security**, then:

   - **macOS 27.3:** open **System & App Protection Override**, add EdgeGlide, and allow **Control Your Entire Mac and All Apps**.
   - **Earlier versions:** open **Accessibility** and turn on EdgeGlide.

To try it, press on an empty spot of the desktop, drag to the edge of the trackpad, and hold.

EdgeGlide has only been tried on macOS 27.3 with the built-in trackpad of an Apple silicon Mac.

## Settings

Click the menu bar icon. The menu is currently in Russian:

| Menu item | Meaning |
| --- | --- |
| Доводить при нажатии у края | Turn gliding on or off |
| Скорость | Speed: slow, medium, or fast |
| Полоса у края | Width of the edge zone: 4, 7, or 11 mm |
| Запускать при входе | Launch at login |
| Переподключить тачпад | Reconnect the trackpad |
| Выйти | Quit |

## Privacy

The permission EdgeGlide needs is very broad: macOS lets apps that have it see your screen and control your Mac. EdgeGlide uses it only to move the cursor. It reads finger positions from the trackpad, does not read your screen or keyboard, and makes no network requests.

## Troubleshooting

- **The cursor does not glide.** Check the permission from step 3. After a rebuild, macOS may ignore the old one: remove EdgeGlide from the list and add it again.
- **It stopped working after connecting another trackpad.** Choose "Переподключить тачпад" in the menu.
- **It stopped working after a macOS update.** EdgeGlide reads touches through `MultitouchSupport`, a private Apple framework that can change without notice. Please open an issue.

## Development

| File | Purpose |
| --- | --- |
| `Tracker.swift` | Decides when to glide and in which direction |
| `Trackpad.swift` | Reads touches from the trackpad |
| `main.swift` | Moves the cursor and shows the menu |
| `tests/main.swift` | Tests the gliding logic on simulated movements |

Run the tests:

```bash
./test.sh
```

Print live touches for 8 seconds without moving the cursor:

```bash
./EdgeGlide.app/Contents/MacOS/EdgeGlide --probe
```

## License

[MIT](LICENSE)
