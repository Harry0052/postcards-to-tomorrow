# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never run on a physical phone. | Dragging the date dial and reading long postcards on a small screen depend on real hands and eyes. Everything was tested with scripted touches. | Run `docs/MANUAL_TEST.md` on real devices. |
| 2 | Whether the story lands is untested with people. | The story report proves every postcard is honest about what it could change and every path reaches a future. It cannot prove the choices feel meaningful rather than fake (a blueprint risk), or that there isn't too much reading. | Watch five players read the first two chapters. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.postcardstotomorrow`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | The blueprint asks to "replay chapter branches from clean checkpoint". | A replay is a "what if?": a separate timeline from just before the chapter, with your earlier postcards. It never changes your own timeline. There is no way to rewrite your own past; that is deliberate. |
| 7 | 32 paths lead to three futures. | Endings come from how many postcards kept the old ways, plus one line per postcard, so every path reads differently. This avoids the blueprint's "branch explosion" risk. |
| 8 | Landmarks are "restored" by living through their chapter. | Either postcard restores the landmark into its new form; the scrapbook records which. |
| 9 | Shop signs and the year on stamps are drawn text, not labels. | They are decoration. Every landmark is also named in words in the writer, the preview and the scrapbook. |
| 10 | The street is a 4:3 picture, so on tall phones there is space around it in the village. | The chapter text sits under it. |
| 11 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 12 | English only. | All text is in data. |
| 13 | The debug APK manifest lists `android.permission.DUMP` (from Godot's debug template). | Confirm it is absent from the release build's manifest. |
| 14 | Safe-area insets were only exercised with simulated values. | Check on a notched device. |
