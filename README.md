# Underboard

A small macOS menu bar app that turns off a MacBook's built-in keyboard while a
particular external keyboard is attached, so the external one can sit on top of it.

- The trackpad keeps working.
- The top row's brightness, media and volume functions keep working.
- Detach the external keyboard, or quit the app, and the built-in keyboard comes back.

It uses macOS's own `hidutil` to map the built-in keyboard's keys to nothing. There
is no driver, no root access, and no permission to grant.

## Install

Needs the Xcode command line tools (`xcode-select --install`).

1. Find your external keyboard's vendor and product IDs with `hidutil list`, and set
   `externalVendorID` and `externalProductID` at the top of `main.swift`.
2. Run `make install`, which builds the app and copies it to `~/Applications`.
3. Open it. To start it at login, add it in System Settings > General > Login Items.

"Hide Icon" removes the menu bar icon. Open the app again to bring it back.

## If the built-in keyboard stays off

If the app is killed while the keyboard is off, the keyboard stays off. Open the app
again or restart the Mac; either one restores it.

If it never turns off, another program may be holding the keyboard. Karabiner-Elements
does this, and it bypasses `hidutil`.

Built for a MacBook Pro (M4 Pro) on macOS 26.7; not tried on anything else.

## License

MIT
