<div align="center">

# ⛏️ Underfall

**An endless digging game for Android: a drill ship, glowing rock that breaks into gold, and upgrades that keep going.**

![Platform](https://img.shields.io/badge/platform-Android%2010%2B-3DDC84?logo=android&logoColor=white)
![Built with](https://img.shields.io/badge/built%20with-HTML%20canvas%20%2B%20Java-f0824a)
![Version](https://img.shields.io/badge/game-0.16.0-blue)

</div>

---

## ✨ What it does

| | Feature | What you get |
|---|---|---|
| 🪨 | **Endless digging** | The ship digs by itself; tap to fire harder, drag to aim |
| ⚡ | **Four weapons** | Lance, arc lightning, mortars and drones |
| 🎴 | **Perks** | Collect XP and pick one of three, for this dive |
| 🌳 | **Skill tree** | A point every 50 m, kept for good |
| 🛡️ | **Gear** | Drill, hull, core and engine pieces, levelled with bolts |
| 🏆 | **Achievements** | Endless tiers that pay bolts or skill points |
| 🌙 | **Away rewards** | Gold, bolts and XP while the game is closed |
| 🔄 | **Updates itself** | New game and app versions arrive inside the app, signature checked |
| 💾 | **Saves** | On the phone, backed up before each update; a code moves it to another device |

No ads, no accounts, no analytics. The app uses the internet to check GitHub for updates and to load two fonts from Google Fonts.

## 📲 Install

1. Download [**underfall-1.6.apk**](../../raw/main/underfall-1.6.apk) on your phone
2. Open it and allow installs from your browser if Android asks
3. Later versions are offered inside the app. Don't uninstall, or the save goes with it

## 🔒 Permissions

| Permission | Why |
|---|---|
| Internet | Update checks and fonts |
| Vibrate | Buzz on taps and upgrades |
| Notifications | "Updated" notice and the optional storage-full reminder |
| Install other apps | Installing its own updates |

## 🗂️ What's in here

| Path | What it is |
|---|---|
| `concept/drill.html` | The whole game, one file |
| `android/` | The Java app around it |
| `android/release.mjs` | Signs a release and writes the update files |
| `godot/` | The game rebuilt in Godot 4.8. App name "Underfall 2", installs beside the older Underfall app. Built with `node godot/release.mjs . --app` |
| `godot.json`, `godot-*.pck`, `underfall-godot-*.apk` | Signed updates and installer for the Godot test app |
| `latest.json`, `game-*.html`, `underfall-*.apk` | Update files the app reads. Keep them at the root |

## 🔧 Build

Needs Android SDK 36, JDK 17 or newer and Gradle 9.3.1.

```
cd android
gradle assembleDebug
```

A release build also needs signing keys in `~/.underfall-keys`. They are not in this repository.
