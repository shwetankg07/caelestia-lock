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
