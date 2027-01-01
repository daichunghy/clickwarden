# ClickWarden

Computer-use agents can click for you. ClickWarden blocks their clicks and key presses on buttons that delete, send or pay, and lets your own mouse, trackpad and keyboard through.

![A program clicks Delete all: it goes through without ClickWarden and is blocked with it](docs/demo.gif)

This is an early version.

## Install

1. Download the zip from [Releases](https://github.com/daichunghy/clickwarden/releases/latest) and unzip it.
2. Move ClickWarden.app to Applications and open it. It is not notarized, so macOS blocks the first start: allow it under System Settings, Privacy & Security, Open Anyway.
3. Give it Accessibility permission when asked.

A shield appears in the menu bar. From there you can pause or quit.

## How it works

A macOS event tap sees every left click and key press. An event posted by software carries the sender's process id, one from your hand does not. For a software click, ClickWarden reads the label of the button under the pointer through the Accessibility API. For a software Return or Enter, it reads the focused button, or the default button of the window. Space counts only on a focused button.

The press is dropped if:

- the label has a risky word, in English or Vietnamese, or
- the label says only OK, Yes, Continue or Confirm, and the dialog around it has a risky word.

To go ahead, press the button yourself.

## Apple Intelligence (experimental)

Some dialogs ask "OK?" without using any of those words. ClickWarden can hold such a press, ask Apple's on-device model what the button would do, and press it again only if the answer is SAFE. Nothing leaves your Mac.

It is off by default. Turn it on in the menu, or start with `--ai`. It needs macOS 26 or later with Apple Intelligence.

The hold-and-press-again code is tested with a stand-in model. **It has not been tested with the real model yet.**

## Build from source

Needs the Swift compiler (Xcode or the Command Line Tools). Give your terminal Accessibility permission.

    ./build.sh
    ./clickwarden          # block
    ./clickwarden --dry    # only log what would be blocked

To try it, leave ClickWarden running and start `./testapp` in a second terminal. It opens a small window, clicks its own Delete-all button from software and prints how many times the button was pressed. Expect 0. `./testapp key` does the same with the Return key.

## Tested on

Every change runs real clicks and Return presses on macOS 26 (GitHub's Apple silicon runners), with ClickWarden off, observing in dry-run mode, and blocking. Dry-run checks require risky actions to proceed and produce observation logs. The first prototype was also run on macOS 27, Apple M3. The app is built for macOS 13 and later and includes an Intel slice; neither has been tried.

## Limits

ClickWarden is a safety net against mistakes. It is not a security boundary.

- Clicks made through Accessibility actions (AXPress) or sent straight to an app process are not seen.
- Command+Delete outside text inputs and plain Return inside a multi-line text box are checked against the window's default button; other shortcuts and chat apps without an Accessibility default button still pass.
- Buttons without a text label pass.
- If an app answers too slowly, the click or key passes.
- Remote desktop tools, remappers and some input methods resend your input from software, so ClickWarden blocks theirs too.
- A program running as you can quit ClickWarden.

## License

MIT
