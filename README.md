# Caelestia Lock

Caelestia's lock screen on top of Omarchy's own lock.

It is a clone of `omarchy.lock`, so the password and fingerprint flows are Omarchy's.
Only the view changes: `LockView.qml` shows Caelestia's lock (`CaelestiaLockView.qml`),
and falls back to Omarchy's view (`OmarchyLockView.qml`) if Caelestia's fails to load.
`Service.qml` is Omarchy's, with two small changes: a short delay so the unlock animation
can finish, and a screen-capture warm-up so the blurred background is ready when it locks.

Tested on Omarchy 4.5.0.

## Install

```bash
omarchy plugin add https://github.com/shwetankg07/caelestia-lock --enable
```

While it is enabled it takes the place of Omarchy's lock. Lock with `Super + Ctrl + L`
(or `omarchy-system-lock`) to see it.

Only one clone of `omarchy.lock` can be in use at a time. Disable any other lock plugin first.

## Settings

By default the lock screen shows only how many notifications you have, never their contents,
and it makes no weather lookups. To change that, put the options you want in
`~/.config/omarchy/caelestia.json`. The lock reads the file again when you save it.

```json
{
  "lockNotificationPreviews": false,
  "weatherLocation": "Pune",
  "weatherAutoLocate": false
}
```

| Option | Default | What it does |
|---|---|---|
| `lockNotificationPreviews` | `false` | Show notification contents on the lock screen, before you unlock. |
| `weatherLocation` | `""` | A city name or `"lat,lon"`. Empty means no weather. |
| `weatherAutoLocate` | `false` | If `weatherLocation` is empty, find your location from your IP address. |

The Caelestia Dashboard plugin reads the same file, so one `weatherLocation` serves both.

## What goes over the network

The lock makes its own requests only after you set a weather option. They all use HTTPS,
stop after 10 seconds, and are cut off past 512 KiB.

| When | Service | What it gets |
|---|---|---|
| `weatherLocation` is a city name | [Open-Meteo geocoding](https://open-meteo.com) | the city name |
| `weatherLocation` is `"lat,lon"` | [Nominatim](https://nominatim.openstreetmap.org) (OpenStreetMap) | those coordinates, to name the city |
| `weatherAutoLocate` is on | [ipwho.is](https://ipwho.is) | your IP address |
| any weather option is set | [Open-Meteo forecast](https://open-meteo.com) | the coordinates |

The one exception is cover art. While music plays, the media player gives the lock an image
address for the track (for example a Spotify image), and the lock loads that image.

## Remove

```bash
omarchy plugin remove shwetankg07.caelestia-lock
```

Omarchy's own lock comes back. To keep the files and only turn it off:
`omarchy plugin disable shwetankg07.caelestia-lock`.

## Credits and license

- Lock view, components and services from [caelestia-dots/shell](https://github.com/caelestia-dots/shell)
  (commit `1e44367`), GPL-3.0.
- Lock service and fallback view from [Omarchy](https://github.com/basecamp/omarchy), MIT,
  see `LICENSE.omarchy`.
- Google Sans Flex is under the SIL Open Font License (`assets/google-sans-flex/LICENSE`).

The plugin as a whole is GPL-3.0 (`LICENSE`).
