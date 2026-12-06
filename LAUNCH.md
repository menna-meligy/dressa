# Dressa: launch status

First written 12 November 2026, when the app was called Prête. The
newest update is at the bottom and replaces anything above it that it
contradicts.

## What is built

| Area | State |
|---|---|
| Welcome screen and saved name | Built, tested |
| Today: three-question check-in, resets each new day | Built, tested |
| Live weather and five temperature bands | Built, tested (weather call seen working in a browser) |
| Outfit engine: weather, occasion, mood, palette, colour harmony | Built, tested |
| Learning from "Wearing this" and "Show another" | Built, tested |
| Closet: photo to piece, rails, edit tags, remove | Built, tested |
| Background removal for photos on plain backgrounds | Built, tested on generated images only |
| Wishlist: what the closet is missing | Built, tested |
| Your style: inspiration photos, style tags | Built, tested |
| Cycle-aware styling, opt-in, on-device, erased when off | Built, tested |
| Mirror: try pieces on over camera, photo or plain backdrop; drag, pinch, swap | Built, tested in widget tests |
| Mirror: photograph a shop piece and try it on | Built, not run with a real camera |
| Mirror: pieces follow the body (ML Kit pose tracking) | Written, never run (see below) |
| English and Arabic, right to left, language switch | Built, tested; Arabic wording needs review |
| Fonts bundled, works offline except weather | Built |

100 automated tests pass. `flutter analyze` reports no issues. The web
build compiles.

## What has not been verified

Nothing has been run on a phone. This Mac has no Xcode and no Android
SDK, so there has been no iOS or Android build at all.

1. **Body tracking in the mirror** (`lib/mirror/pose_tracker.dart`). It
   uses the phone camera stream and ML Kit. The placement maths is
   tested; the camera plumbing is not. Expect to adjust image rotation
   and left/right mirroring on a real iPhone and a real Android phone.
2. **Camera and photo library on a phone.** Permission texts are in
   place for iOS; Android camera permission comes from the plugin.
3. **Background removal on real photos.** The method (flood fill from
   the photo's border) only works on plain backgrounds, and declines
   otherwise. It has not been tried on real clothing photos.
4. **Visual check of the later screens.** Mirror, Wishlist cards, the
   tag page, the welcome screen in Arabic and the profile page with
   photos were verified by widget tests, not by eye.
5. **Location permission flow** on a phone. In the browser it fell back
   to Cairo.

## Steps to get it on phones

1. Install Xcode from the Mac App Store, then run `sudo xcodebuild -license`.
2. Run `flutter doctor` and fix what it lists (CocoaPods is one).
3. Run `flutter build ios` once. It creates `ios/Podfile`. In that file
   set `platform :ios, '15.5'` (ML Kit needs it), then build again.
4. Plug in an iPhone and run `flutter run`. Test the Mirror first.
5. For TestFlight: enrol in the Apple Developer Program, set the bundle
   identifier and signing team in Xcode, then archive and upload.
6. For Android: install Android Studio (this needs you to accept the
   Android SDK licences), then `flutter build apk --release`.

## Known limits

- Layering is two levels (a top and an outer layer), not three.
- Rain does not choose closed shoes; shoes have no open or closed tag.
- The wishlist works from counts and tags, not from learned taste.
- Inspiration photos contribute colour only, not garment shapes.
- "Changed my mind" removes today's log entry but keeps what was learned.
- Weights for removed pieces are left behind (harmless).
- No cloud backup: a lost phone means a lost closet.
- No morning reminder notification.
- No app icon or launch screen yet; they wait on the final name.

## Questions for you

1. **Name.** Stay with Prête or switch to Talla? The research
   found Talla cleaner for an English and Arabic launch; Prête has no
   "p" in Arabic and reads as "priest" in Italian without the accent.
2. **Arabic wording.** Please read through `lib/l10n/strings_ar.dart`.
   I wrote it in plain modern Arabic addressed to a woman. Would you
   prefer Egyptian colloquial for some lines?
3. **Cycle line on Today.** It is visible to anyone looking at the
   screen. Keep it, or hide it and keep the leaning working silently?
4. **Android tools.** May I install the Android SDK? It requires
   accepting Google's licence terms on your behalf, so I did not.
5. **Commits.** Nothing is committed; the project is one untracked
   folder with git initialised. Do you want me to commit it?
6. **Apple Developer Program.** Have you enrolled? TestFlight needs it.
7. **Your phone.** iPhone or Android? I assumed iPhone first.
8. **Morning reminder.** Do you want a daily notification that asks the
   three questions? It needs a notification permission.
9. **Fallback city.** Weather falls back to Cairo when location is off.
   Is that the right default?
10. **A third layer.** Do you want a separate "mid layer" category
    (knits, cardigans) so cold days can show three layers?
11. **Backup.** Is losing the closet with the phone acceptable for
    launch, or should cloud backup come first?

## Update, 12 November (later): photo upload fixed and tested with real photos

**What was wrong.** Uploading a photo did nothing in the browser. The
photo code used an image call that Flutter does not support on the web,
so every upload failed there. The automated tests run outside a browser
and did not catch it.

**What changed.**

- Photo decoding and encoding now use calls that work on every platform.
- Cut-outs on the web now come from a segmentation model that runs in
  the browser (U2Net small, Apache-2.0, 4.6 MB, run with ONNX Runtime
  Web, MIT). Both are served from the app's own files under `web/ort`
  and `web/models`; photos are not sent anywhere. The older
  border-based method remains as the fallback.
- A photo holding several separate pieces can be added as separate
  items. Two alike (a pair of shoes) stay together.
- Pieces drape over their hangers and are sized by their real shape.
- Today lays an outfit out like a body: top over bottom, sides for the
  outer layer, bag and shoes.
- On a wide screen the app keeps a phone's width.
- The web preview no longer caches: the offline cache is off and the
  dev server sends no-store. **The preview moved to port 8130** because
  browsers had cached the old page at 8123.

**Checked in Chrome with real photos** (27 clothing photos from
Wikimedia Commons, kept in `test/photos`): upload, cut-out, tag, hang on
the rail for a dress, a pale blouse, cream trousers, a coat and a pair
of sneakers; then the check-in, an outfit built from those pieces, and
the same pieces layered in the Mirror.

**Measured.** Page load about 0.5 s locally. Cutting a piece out takes
about 3.4 s per photo in the browser. Outfit suggestions take 12 ms for
a 300-piece closet and 126 ms for 1,000.

**Still not verified or not done.**

- Splitting a multi-piece photo is covered by tests but was not seen on
  a real photo.
- The model runs only in the web build. On phones the app still uses
  the border-based fallback, which the real photos showed is fragile.
  Phones need their own segmenter (iOS Vision or the same model through
  a native runtime).
- Photos of a person wearing an outfit come out as the whole person; the
  app cannot separate the garments someone is wearing.
- Pieces saved before this update have no stored shape and draw in a
  default box.
- Nothing has run on a phone yet.

## Update, 19 November: live body tracking in the Mirror (browser)

- The Mirror now follows the body in the browser as well, using
  MediaPipe's Pose Landmarker (Apache-2.0; library and 5.8 MB model
  served from `web/mediapipe` and `web/models`, frames stay on the
  device). Phones keep the ML Kit tracker written earlier.
- **Photo of yourself:** the body is found in the photo and pieces land
  on it without dragging. Checked in Chrome on a real photo of a person.
- **Live camera:** the tracker reads the camera preview about 12 times a
  second and pieces follow. The tracking loop was checked against a
  simulated moving video feed (48 of 48 frames found the body). It was
  **not** checked through a real webcam inside the app, so left/right
  mirroring and the fit of the preview still need a look with a camera on.
- Drag and pinch still work on top of tracking, for fine adjustment.
- Adding a piece no longer depends on the file picker: a photo can be
  dragged onto the window, pasted, or picked from sample photos when
  previewing on this computer.
- Still a flat overlay: pieces are pinned and scaled to the body. They
  do not wrap, bend with the arms, or hide behind them.
- Still nothing has run on a phone; Xcode is not installed.

## Update, 20 November: Talla, trips, shop check, morning message, live mirror

**Name and look.** The app is now **Talla**. The name is in one
file, `lib/brand.dart`. New palette (paper, ink, fired-clay red), rounder
cards, a wordmark in both scripts, a large weather card on Today, five
tabs (Today, Closet, Mirror, Trips, Shop) and new icons. Phone display
names and bundle identifiers are `Talla` and `app.talla.talla`. The
project folder is still `~/Downloads/prete`.

**New: Trips.** Say where, when, what for and which bag; the suitcase is
packed from her own closet.

- Weather for each day comes from Open-Meteo. Past the 15-day forecast
  it uses the same dates last year and says so.
- Each day's look comes from the daily engine, leaning toward pieces
  already packed, so the bag stays small. Tops are worn twice at most
  in a week (once on hot trips), bottoms three times. A cabin bag takes
  at most two pairs of shoes, one bag and one outer layer.
- Dinners and parties add an evening look on some days.
- Dress customs by country (`lib/trips/culture.dart`): four levels, plus
  headscarf, shoes-off and swimwear notes. Where covering up is the
  norm, pieces tagged "shows shoulders or knees" are left out. The tag
  is new, on each piece's sheet in the Closet.
- Also packed: underwear, socks, sleepwear, umbrella, swimwear, sun and
  cold accessories, a scarf or cover-up where customs call for one.
- The page shows the suitcase with a fill bar, a tick for every item,
  what the closet lacks for the trip, and the outfit for each day.

**New: Shop check.** On the Shop tab (the old Wishlist), photograph a
piece in a shop and get "Worth buying", "Think about it" or "Leave it",
with what it goes with and what she already owns that is like it. It
can be tried on in the Mirror or added to the closet from there.

**New: morning message.** A notification at a chosen time with the
weather, one outfit named in words, and a line when it rains or the
temperature has jumped. The next seven mornings are written whenever
the app is opened, each from that day's forecast, and no two in a row
suggest the same top. Which days are workdays is a setting, and is
then learned from what she logs. The same pick shows at the top of
Today, where one tap logs it. Settings are on the profile page.

**Mirror.** Pieces now lean with the shoulders and hips, tops stretch
to the length of the torso and trousers to the ankles, and jitter is
filtered. New buttons: freeze the look as a still, and switch camera.
A chip says "Following you" or how to stand to be found. "See it on me"
on Today sends an outfit to the Mirror.

**Checked in Chrome on this Mac** (headless, driven by script, with 11
real clothing photos): welcome, Today with live weather and the morning
pick, a trip to Marrakesh planned from live place search and forecast
through to the packed suitcase, the shop verdict on a sample photo, and
the live Mirror against a simulated camera feed of a moving, leaning
person: the body was found and a top stayed on the shoulders and leaned
with it. 190 automated tests pass.

**Not verified.**

- Nothing has run on a phone. Flutter was reinstalled on this Mac
  (3.50.1, by Homebrew) but there is still no Xcode or Android SDK.
- The notification scheduling (`lib/notify/morning_scheduler.dart`) and
  its Android and iOS setup compile but have never run. Browsers cannot
  schedule notifications, so in the web preview only the Today card
  shows.
- The live Mirror was checked with a simulated feed, not a real webcam.
- Pieces are still a flat overlay: they do not wrap, bend with the arms
  or hide behind them.
- The dress customs are broad general guidance written from general
  knowledge, not checked against a source country by country. They need
  a review before launch.
- The new Arabic wording needs the same review as the rest.
- The name was checked with one web search for a clashing wardrobe app
  (none found). No trademark or app-store name check was done.

**Known limits.**

- Auto-tagging misreads some photos (a blouse read as a bottom), and
  the packing and shop check are only as good as those tags.
- Workdays default to Monday to Friday until changed or learned.
- Flutter 3.50 marks `package:flutter/material.dart` as deprecated in
  favour of a separate package; `flutter analyze` lists 25 such notes
  and nothing else. The move has not been made.
- Questions 2 to 5 above are still open. Question 1 (the name) is
  answered.

## Update, 22 November: renamed to Dressa

The app is now **Dressa**. Menna chose it after several rounds: she
wanted a name that is global, easy to say, and has a hanger in the logo.

- Name is set in `lib/brand.dart`. Package, bundle id and Android id are
  `dressa` and `app.dressa.dressa`.
- Logo: a one-line hanger drawn in code (`lib/widgets/hanger_mark.dart`),
  shown before the name in the wordmark.
- Icons for web, iOS and Android come from `python3 tool/make_icons.py`.
- The design (clay red on paper) is unchanged.

Name check: Apple's App Store search (US and UAE, top 50 results) showed
no app called Dressa on 21 November. This is not a trademark check, and
the name is not reserved in App Store Connect.

Rejected because an app already uses them: Fitcheck, Lookcheck, Wearwise,
Fitwise, Stylit, Styla, Looki, Lookit.

190 tests pass. Web preview rebuilt and opened in Chrome. Still nothing
run on a phone.

## Update, 6 December: outfit photos are unpacked piece by piece, with an Accessory category

- New category **Accessory** (ties, scarves and wraps, necklaces, sunglasses, hats). It shows in the Closet
  under "Shoes, bags and accessories", is drawn at the collar in the Mirror, and is packed in Trips.
  Saved closets are unaffected (categories are stored by name).
- A photo with several pieces is split into islands; **small islands are now kept** (a tie is far smaller than
  the shirt next to it) and judged one by one. A small piece is kept only if recognised as an accessory, bag or
  shoe, or if it is long and thin or flat like a tie or scarf. A roundish unknown blob is treated as a shadow.
- The classifier (ImageNet) has no trousers, blouse or scarf labels, so for a multi-piece photo the pieces are
  settled together: among unrecognised big pieces the narrowest becomes the bottom and the others tops; a
  small unrecognised piece becomes an accessory. Recognised pieces keep their category. Bags stay bags.
- **Not handled:** pieces that touch or overlap (an outfit worn on a body, or laid out overlapping) are still one
  blob, so they stay one piece. Separating those needs body landmarks and is not built.
- Tests: `test/outfit_unpack_test.dart`. The rules were checked on synthetic shapes and the existing real-photo
  tests, not on photos of ties and scarves.
