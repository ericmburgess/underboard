# Underboard

A small macOS menu bar app that turns off a MacBook's built-in keyboard while a
particular external keyboard is attached, so the external one can sit on top of it.

- The trackpad keeps working.
- The top row's brightness, media and volume functions keep working.
- Detach the external keyboard, or quit the app, and the built-in keyboard comes back.

It maps the built-in keyboard's keys to nothing, the way macOS's own `hidutil` does.
There is no driver and no root access. macOS does require the Input Monitoring
permission: without it, the mapping is accepted but silently has no effect. Underboard
does not read keystrokes.

## Install

Needs the Xcode command line tools (`xcode-select --install`).

1. Find your external keyboard's vendor and product IDs with `hidutil list`, and set
   `externalVendorID` and `externalProductID` at the top of `main.swift`.
2. Run `make install`, which builds the app and copies it to `~/Applications`.
3. Open it, and turn it on in System Settings > Privacy & Security > Input Monitoring.
   Quit and reopen it afterwards. A rebuilt app has to be allowed again.
4. To start it at login, add it in System Settings > General > Login Items.

"Hide Icon" removes the menu bar icon. Open the app again to bring it back.

## If the built-in keyboard stays off

If the app is killed while the keyboard is off, the keyboard stays off. Open the app
again or restart the Mac; either one restores it.

If it never turns off, check the Input Monitoring permission. Also, another program may be holding the keyboard. Karabiner-Elements
does this, and it bypasses the mapping.

Built for a MacBook Pro (M4 Pro) on macOS 26.7; not tried on anything else.

## License

MIT
