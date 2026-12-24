# ClickWarden

Computer-use agents can click for you. ClickWarden blocks their clicks and key presses on buttons that delete, send or pay, and lets your own mouse, trackpad and keyboard through.

This is an early prototype.

## How it works

A macOS event tap sees every left click and key press. An event posted by software carries the sender process id, one from your hand does not. For a software click, ClickWarden reads the label of the button under the pointer through the Accessibility API. For a software Return or Enter, it reads the focused button, or the default button of the window. Space counts only on a focused button. If the label contains a risky word (English and Vietnamese), the event is dropped. To go ahead, press the button yourself.

## Use

Needs macOS with the Swift compiler (Xcode or the Command Line Tools). Tested on macOS 27, Apple M3. Give your terminal Accessibility permission.

    ./build.sh
    ./clickwarden          # block
    ./clickwarden --dry    # only log what would be blocked

To try it, leave ClickWarden running and start `./testapp` in a second terminal. It opens a small window, clicks its own Delete-all button from software and prints how many times the button was pressed. Expect 0. `./testapp key` does the same with the Return key.

## Limits

ClickWarden is a safety net against mistakes. It is not a security boundary.

- Clicks made through Accessibility actions (AXPress) or sent straight to an app process are not seen.
- Shortcuts such as Command+Delete pass. So does Return inside a multi-line text box, including chat apps that send on Return.
- Buttons without a text label, or with a label such as OK, pass.
- If an app answers too slowly, the click or key passes.
- Remote desktop tools, remappers and some input methods resend your input from software, so ClickWarden blocks theirs too.
- A program running as you can quit ClickWarden.

## Planned

- Use the on-device Apple Intelligence model to judge OK and Continue buttons from the dialog text.

## License

MIT
