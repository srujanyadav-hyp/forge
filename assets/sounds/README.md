# Wake-up sounds

Drop royalty-free MP3 files here. They must be **bundled assets** (declared
in `pubspec.yaml` under `flutter: assets:`) so the alarm package can play
them while the app is in the background.

## Required filenames

The alarm editor expects these exact files. Until you add them the alarm
will fail silently. Suggested sources (all free, no signup):

| File                       | Description                  | Where to grab                                                                |
| -------------------------- | ---------------------------- | ---------------------------------------------------------------------------- |
| `birdsong.mp3`             | Forest birds at dawn         | https://pixabay.com/sound-effects/search/birds-morning/                      |
| `tibetan_bowl.mp3`         | Slow singing bowl swells     | https://pixabay.com/sound-effects/search/tibetan-bowl/                       |
| `soft_piano.mp3`           | Gentle piano melody          | https://pixabay.com/sound-effects/search/calm-piano/                         |
| `ocean.mp3`                | Ocean waves on shore         | https://pixabay.com/sound-effects/search/ocean-waves/                        |
| `forest_morning.mp3`       | Forest ambience + birds      | https://pixabay.com/sound-effects/search/forest-morning/                     |
| `gentle_chimes.mp3`        | Wind chimes                  | https://pixabay.com/sound-effects/search/wind-chimes/                        |

## How to add a sound

1. Download an MP3 (Pixabay → "Free Download" → MP3).
2. Rename it to one of the filenames above and copy here.
3. The alarm fades in over 60 seconds by default, so pick sounds that
   sound natural under a slow ramp-up.
4. Aim for ≥ 30 seconds long — the alarm loops, but short loops are jarring.
5. No restart needed for assets unless you add a brand-new filename, in
   which case run `flutter pub get`.

## Licensing

Pixabay Sound Effects are free for commercial and personal use without
attribution. If you grab sounds elsewhere, check the licence before
shipping.
