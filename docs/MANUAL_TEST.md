# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real fingers. Run this list on real hardware
before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the home screen.
- [ ] Nothing important sits under the notch, status bar or home indicator.
- [ ] Hand the phone to five people who have never seen the game. Note whether they follow the guided first postcard (write, choose, send) and understand what changed.

## Core feel

- [ ] The two postcards are easy to tell apart and easy to tap.
- [ ] The "Could change" line is understood as a hint, not as a spoiler.
- [ ] The years going by is a pleasure to watch, and a tap skips it straight away.
- [ ] The change is easy to spot in the before and after pictures.
- [ ] Dragging the date dial feels natural, and the arrows work for people who don't drag.
- [ ] A "what if?" is understood as separate, and coming back to your own timeline is easy.

## Readability (the blueprint's T06)

- [ ] The postcards' handwriting is comfortable to read at arm's length.
- [ ] With Larger text on, nothing is cut off on the writer, the outcome, the scrapbook or the ending.
- [ ] The amount of reading per chapter feels right on a small phone.

## Interruptions

- [ ] Phone call or notification shade while choosing: the postcard is still picked on return.
- [ ] Swipe the app away during the years going by and reopen: the postcard was sent, and its outcome is waiting.
- [ ] Rotate the phone: the game stays in portrait.
- [ ] Android back button: during the years going by it skips them; in the village it pauses; elsewhere it goes back.

## Sound and settings

- [ ] Music and sound volumes work separately; mute is silent.
- [ ] Reduce motion makes the years go by instantly and stops the street's small movements.
- [ ] Vibration can be turned off.

## Performance

- [ ] The street morphs smoothly on a low-end Android phone.
- [ ] Battery and heat are reasonable over 15 minutes of play.

## Store build

- [ ] A release-signed build installs and runs (see `docs/EXPORT.md`).
- [ ] The release manifest has no unexpected permissions.
