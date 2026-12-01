# Postcards to Tomorrow

**[Play it in your browser](https://harry0052.github.io/postcards-to-tomorrow/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original interactive storybook for phones, built with **Godot 4.7** and GDScript.

It is 1950 in the village of Thornbury, and the old postbox by the green
sends letters to tomorrow. Each chapter, something in the village is about to
change. Choose one of two postcards to send, then watch the same street move
forward through the years: an oak grows on the green or a mill yard spreads
over it, a bridge is mended or rebuilt for the bus, a bakery passes to Nell or
to a chain. Nell, the postmaster's niece, grows up along the way.

There are five linked chapters, from 1950 to 2005, and three futures for
2025. Every postcard you send adds its own line to the ending. Ask "what
if?" of any chapter to try the other postcard, without changing your own
timeline.

Portrait only, and fully offline. There are no accounts, ads, analytics or purchases.

| A village in 1950 | Two postcards, one choice | Watch the years go by | Before and after | Drag through the years | A new problem each chapter | A future of your making | Ask "what if?" |
|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_a_village_in_1950.png) | ![](store/screenshots/02_two_postcards_one_choice.png) | ![](store/screenshots/03_watch_the_years_go_by.png) | ![](store/screenshots/04_before_and_after.png) | ![](store/screenshots/05_drag_through_the_years.png) | ![](store/screenshots/06_every_chapter_a_new_problem.png) | ![](store/screenshots/07_a_future_of_your_making.png) | ![](store/screenshots/08_ask_what_if.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the story's rules:
    - each postcard says truthfully what it could change, in the same words on both postcards, and never gives the outcome away;
    - a picked or sent postcard persists;
    - revisiting never doubles a postcard or a future;
    - a "what if?" is kept apart from your own timeline;
    - every postcard visibly changes the street;
    - all 32 paths reach an ending that reflects them;
    - save repair;
    - random play across both timelines.
  - A story report covering every chapter and every path.
  - An automated play-through with real touch input, at four screen sizes, with larger text, and on a simulated notched phone. It covers:
    - the first postcard;
    - the years going by;
    - before and after, compared pixel by pixel where the landmark is;
    - the date dial;
    - the app sent to the background with a postcard picked;
    - all five chapters and the ending;
    - a "what if?" played twice.

    On every screen it checks that no text is smaller than 13 px, that all text has enough contrast, and that no text is cut off.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play on a physical phone.
  - Whether the story moves people.
  - Whether there is too much reading on a small screen.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **The village.** Thornbury's street in the year you have reached, and the chapter's problem.
- **Write a postcard.** Two postcards, each to the person who decides. Both say in the same words which part of the village they could change, but not how. Tap one to choose it, then send it.
- **The years go by.** The street moves forward to the next chapter's year: trees grow, cars replace carts, lamps change, and the landmark your postcard touched becomes what you made it. Tap to skip.
- **Before and after.** The street as it was and as it became, side by side, with what happened.
- **The date dial.** Drag it (or tap the arrows) to see the village in any year up to 2025. Landmarks not decided yet are listed as such.
- **The future.** After five postcards, Thornbury reaches 2025.
  - The ending depends on how many of your postcards kept the old ways.
  - Every postcard adds its own line.
- **The scrapbook.** A page for every chapter, with:
  - your postcard;
  - the landmark it restored;
  - the other postcard, once you have sent it in a "what if?";
  - the futures you have reached.
- **What if?** Starts a separate timeline from just before any chapter you have lived through. Your own timeline is never changed by it.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/postcards-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, village, writer, outcome, preview, scrapbook, history
scripts/core/           boot, palette, content loading, the save model
scripts/game/           the timeline's rules
scripts/ui/             screens, the street, the postcard and the date dial, the ending
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   story.json (chapters, postcards, landmarks, endings), tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, story report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

The rules never touch nodes. In `scripts/game/timeline.gd`, a timeline is
the postcards sent, one per chapter in order. The street at any year is worked
out from those postcards, so a timeline restored from the save file shows
exactly the same village.

## Writing the story

- The story is in `data/story.json`. Each chapter has:
  - a year, a landmark, a recipient and a scene;
  - two postcards, each with its message, the state it gives the landmark, whether it keeps the old ways, an outcome and an epilogue line.
- Endings are chosen by how many old-ways postcards were sent.
- After changing the story, check it:

```bash
godot --headless --path . --script res://tools/story_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, story, code, art and audio in this repository are original to
this project. See [LICENSE.md](LICENSE.md) for terms and third-party notices:
the Godot Engine, and the Nunito, Lora and Patrick Hand fonts under the SIL
Open Font License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
