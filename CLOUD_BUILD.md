# Building for iPhone without a Mac (GitHub Actions)

The workflow in `.github/workflows/ios.yml` builds the game on a GitHub macOS machine.
**It has not been run yet**, so expect to fix something on the first try.

## Already prepared
- `export_presets.cfg`: iPhone only, portrait, iOS 16+, placeholder Team ID and Bundle ID.
- `assets/app_icon.png`: temporary 1024 px icon (Demet). Replace it with real artwork before release.
- `.gitignore`: keeps build output and Apple key files out of the repository.

## Step 1: test build, free of any Apple account
1. Create a GitHub account if you have none.
2. Install [GitHub Desktop](https://desktop.github.com/) (it includes Git).
3. In GitHub Desktop: File > Add local repository > this folder > create a repository, then **Publish** it.
   Keep **"Keep this code private"** ticked.
4. On github.com open the repository > **Actions** > **iOS build** > **Run workflow** > mode `check`.
5. A green tick means the game compiles for iPhone. Nothing can be installed from this build.

macOS minutes cost money beyond the free monthly allowance on private repositories.
Check your usage under Settings > Billing, and leave the spending limit at 0 if you do not want charges.

## Step 2: install on your iPhone (needs Apple Developer, 99 USD a year)
1. Join the [Apple Developer Program](https://developer.apple.com/programs/).
2. Register a Bundle ID (for example `com.yourname.ofkelikiz`) under Certificates, Identifiers & Profiles.
3. In [App Store Connect](https://appstoreconnect.apple.com/) create the app record with that Bundle ID.
4. In App Store Connect > Users and Access > Integrations, create an API key with **Admin** access.
   Download the `.p8` file (possible only once).
5. In the GitHub repository > Settings > Secrets and variables > Actions, add:

   | Kind | Name | Value |
   |---|---|---|
   | Secret | `APPLE_TEAM_ID` | your 10 character Team ID |
   | Secret | `ASC_KEY_ID` | the key's ID |
   | Secret | `ASC_ISSUER_ID` | the issuer ID shown above the key list |
   | Secret | `ASC_KEY_P8` | the whole text of the `.p8` file |
   | Variable | `BUNDLE_ID` | your Bundle ID |

   Enter these yourself. Never put them in a file in the project or send them in a chat.
6. Run the workflow with mode `testflight`.
7. After Apple finishes processing, install the **TestFlight** app on your iPhone and open the build.

## Likely first-run problems
- Signing errors in `testflight` mode: the signing part is the least certain piece. Copy the red lines from the log.
- Apple asks about encryption ("export compliance") for each build in App Store Connect.
- A newer Xcode or Godot may need changes in the workflow (`GODOT_VERSION`, `runs-on`).
