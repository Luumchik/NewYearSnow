# New Year Snow ❄️🚜

A full-screen New Year snowfall for macOS, plus a tractor that clears the snowdrifts.

## Installation
You need a Mac with macOS 13 or later and Xcode 14 or later (free in the App Store).

1. On the GitHub page, click **Code → Download ZIP** and unzip the file (or run `git clone https://github.com/Luumchik/NewYearSnow.git`).
2. Open `NewYearSnow.xcodeproj` in Xcode.
3. Select the **NewYearSnow** target → **Signing & Capabilities** and choose your Team, or keep "Sign to Run Locally".
4. Choose **Product → Scheme → Edit Scheme → Run** and set **Build Configuration** to **Release**.
5. Press **Cmd+B** to build.
6. Choose **Product → Show Build Folder in Finder** and open `Products/Release`.
7. Drag `NewYearSnow.app` to your **Applications** folder and open it.

To start it automatically, turn on "Open at login" in the app's settings.

To uninstall, turn off "Open at login", quit the app and move it from Applications to the Trash.

## Run from Xcode
1. Open `NewYearSnow.xcodeproj` in Xcode 14+ (macOS 13+).
2. Target → Signing & Capabilities → choose your Team (or "Sign to Run Locally").
3. Press Cmd+R.

A control window opens: snow density and flake size, wind, snowdrifts, tractor speed and size,
clearing the drifts, and resetting settings. To get back to it, use the snowflake icon in the menu bar or the Dock icon.
Clicks pass through the snow.

## Energy use
- The frame rate is capped (30 fps by default instead of 60/120 at the display's refresh rate). You can change it in the settings window.
- In Low Power Mode the frame rate drops to 20 fps, and to 10 fps when both snow and tractor are off.
- Turning off "Show on screen" (there or in the ❄️ menu) removes the overlay completely and stops the animation.
- Snowflakes are drawn in batches (a few fills instead of ~1000 separate ones), static geometry is cached, the shadow blur filter is replaced with a gradient, and the tractor isn't drawn while it is off screen.
- The Debug configuration builds with `-O` optimization, so Cmd+R is much easier on the CPU. For everyday use, build Release (Product → Scheme → Edit Scheme → Run → Build Configuration → Release) or use Product → Archive, then move the app to Applications.

## Languages
General tab → Language: "System" or one of 10 widely spoken languages: English, Chinese, Hindi, Spanish, Arabic, French, Bengali, Portuguese, Russian and Indonesian. Everything is translated (settings window, menus, hints and skin names), and the language changes instantly without a restart. For Arabic the settings window is mirrored right to left. All strings are in `Localization.swift`.

## Vehicle skins
Tractor tab → Vehicle skin. Skins differ in more than color: each vehicle type has its own artwork.
- **Tractor**: Classic, Christmas tree, Ice, Gold, Candy, Gingerbread, Reindeer, Snowman, Night.
- **Sleigh**: two variants with runners, a sack of presents and a garland along the side.
- **Snowmobile**: including a Neon variant, with a track, ski, windshield and snow spray behind.
- **Train**: locomotive and express, with a boiler, smoking chimney and a rod that turns with the wheels.
- **Snowcat**: including an Arctic variant, with moving tracks, a cab with a flashing light and a tiller behind.

All of them have the same snow blade in front, so clearing drifts works the same way.

## Snowflakes
There are three depth layers: distant flakes are dots, middle ones are six-pointed crystals (three shapes) that spin and tumble, and the closest are soft out-of-focus blobs. Each has its own size, with gusty wind and an uneven sway as it falls. The "Flake size" slider controls the crystal size.

## Design
The settings window follows the new iOS style: a large title, heavily rounded cards, capsule switches and a floating tab bar (Snow / Tractor / General) at the bottom. There are light and dark themes.

Real Liquid Glass appears on the tab bar when you build with Xcode 26+ and run on macOS 26+. Older versions use a translucent material instead.

## Icon
The icon is in `NewYearSnow/Assets.xcassets` (all sizes from 16 to 1024 px). The menu bar icon is a template SF Symbol. `IconSource` holds the source SVG and separate layers (background, snowflake, snowdrifts, tractor) that you can assemble into a layered icon in Icon Composer.

## Snow on windows and on all desktops
- **Snow on windows** (Snow tab): flakes settle on the top edges of windows that aren't maximized. The snow doesn't stick: move a window and the snow stays in the air by inertia, then falls, slightly carried by the motion. It can't hold on rounded corners, so the excess slides off and the drift thins out toward the edges. Areas covered by another window stay clean. No screen recording permission is needed.
- **On all desktops and in full-screen apps** (General tab): snow shows on every Space and over full-screen apps. When off, it stays on the current desktop only.

## Fixes after review
- Snowdrifts and snowmen no longer disappear after the Mac sleeps or when the Dock moves: the overlay is recreated only for a display that actually changed.
- The settings window now counts as covering other windows, so snow isn't drawn over it from window edges hidden behind it.
- When a window gets narrower, the last column of snow is no longer duplicated (both staying and falling).
- "Open at login" now shows an explanation and an "Open Login Items" button instead of only beeping.
- Windows are polled 5 times a second on a background thread, and only while snow is falling or lying on windows. Window ledges are rebuilt only when windows actually move.
- "Reset" takes its values from the same dictionary as the first launch.

## Fixed in the previous version
- **Crash** when a window sat right at the edge of the screen (invalid edge segment range).
- Snow no longer settles on maximized windows on Macs with a notch or tall menu bar (the threshold uses the real menu bar height), or on full-screen windows.
- Snowflakes no longer fall through a window edge when frames drop.
- The settings window rises above the snow only while the app is active, instead of floating over all apps. Its content scrolls without clipping, and its height is resizable.
- Menu bar menu: state checkmarks and quick "Snowfall" and "Tractor" toggles; a Dock menu; a Window menu (Cmd+W / Cmd+M) and Hide (Cmd+H).
- The overlay is rebuilt after the Mac wakes, and the overlay window size no longer depends on its content.
- Windows are polled 10 times a second (down from 12.5) to reduce load.
- New setting: "Open at login".
