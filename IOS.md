# Getting the game onto iPhone (14 and newer)

Researched 29 November 2026. Apple changes these rules often, so check the linked pages before submitting.

## Already set up in the project
- Portrait only, 1080×1920 design size, `expand` stretch.
- iPhone 14 and newer screens are taller than 16:9 (about 19.5:9, from 1170×2532 to 1320×2868). The extra height shows more of the scene; nothing is stretched.
- Interface stays clear of the notch / Dynamic Island and the home indicator (`scripts/safe_area.gd`).
- UI scale 2.4, so the screen is about 450 interface units wide and buttons are finger sized.
- ETC2/ASTC texture import is on.
- On the computer the game window has an iPhone shape and fakes the notch and home indicator.

**No Mac?** Follow [CLOUD_BUILD.md](CLOUD_BUILD.md) instead of the steps below.

## What you need
1. **A Mac with Xcode.** iOS export does not work from Windows. Since 28 April 2026 uploads must be built with Xcode 26 or later and the iOS 26 SDK.
2. **Apple Developer Program**, 99 USD per year.
3. On the Mac: Godot 4.7 and its export templates (Editor > Manage Export Templates).

## Export steps (on the Mac)
1. Copy the project folder to the Mac and open it in Godot.
2. Project > Export > Add > iOS.
3. Fill in **App Store Team ID** (10 characters) and a unique **Bundle Identifier** such as `com.yourname.ofkelikiz`. Add icons and anything else the dialog marks as missing.
4. Set the targeted device to **iPhone only**. If iPad is included, iPad screenshots are also required.
5. Set the minimum iOS version to 16.0 or later.
6. Export Project into an empty folder (no spaces in the project name), open the `.xcodeproj` in Xcode.
7. Connect your iPhone, choose your team under Signing & Capabilities, press Run.
8. For the store: Product > Archive, then upload to App Store Connect (TestFlight first).

## "iPhone 14 and above" only
The App Store has no setting that limits an app to certain iPhone models. You can only set a minimum iOS version, and older phones that run that version can still install it. You can say in the description that it is designed for iPhone 14 and newer.

## Store screenshots
- Required: at least one for the medium Dynamic Island size: **1179×2556** or **1206×2622**.
- Large size, optional: 1260×2736, 1290×2796 or 1320×2868.
- From April 2027, apps built with the iOS 27.1 SDK or later also need iPhone Duo screenshots.

## Still to check on a real phone
- Frame rate: the painted screen filter and the city are the likely costs.
- Heat and battery over a 50 minute play.
- Startup time (about 2 seconds on the development PC).
- Touch: joystick while pressing other buttons.
- Real safe areas (only simulated so far).

## Sources
- [Godot: Exporting for iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)
- [Godot: DisplayServer.get_display_safe_area](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#class-displayserver-method-get-display-safe-area)
- [Apple: SDK minimum requirements](https://developer.apple.com/news/upcoming-requirements/?id=04282026a)
- [Apple: Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [iPhone 17 screen sizes](https://useyourloaf.com/blog/iphone-17-screen-sizes/)
