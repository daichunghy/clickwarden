# ClickWarden

Computer-use agents can click for you. ClickWarden blocks their clicks on buttons that delete, send or pay, and lets your own mouse and trackpad through.

This is an early prototype.

## How it works

A macOS event tap sees every left click. A click posted by software carries the sender process id, a click from your hand does not. For software clicks, ClickWarden reads the button label under the pointer through the Accessibility API and drops the click if the label contains a risky word (English and Vietnamese). To go ahead, click the button yourself.

## Use

Needs macOS with the Swift compiler (Xcode or the Command Line Tools). Tested on macOS 27, Apple M3. Give your terminal Accessibility permission.

    ./build.sh
    ./clickwarden          # block
    ./clickwarden --dry    # only log what would be blocked

To try it, leave ClickWarden running and start `./testapp` in a second terminal. It opens a small window, clicks its own Delete-all button from software and prints how many times the button was pressed. Expect 0.

## Limits

ClickWarden is a safety net against mistakes. It is not a security boundary.

- Clicks made through Accessibility actions (AXPress) or sent straight to an app process are not seen.
- Keyboard shortcuts and the Return key are not covered.
- Buttons without a text label, or with a label such as OK, pass.
- If an app answers too slowly, the click passes.
- Remote desktop and mouse remapping tools also post software clicks, so ClickWarden blocks theirs too.
- A program running as you can quit ClickWarden.

## Planned

- Cover keyboard confirmation.
- Use the on-device Apple Intelligence model to judge OK and Continue buttons from the dialog text.

## License

MIT
