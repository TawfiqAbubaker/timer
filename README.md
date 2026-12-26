# Timer
<img width="387" height="214" alt="SCR-20261226-hthd" src="https://github.com/user-attachments/assets/aa3f6e6d-ab9e-492c-acf3-6d7818b1064c" />

A tiny Liquid Glass timer for macOS. Open it, type a time, hit Return. It chimes when it's done.

## What you can type

| Input | Time |
| --- | --- |
| `3`, `3 min`, `3 minutes` | 3:00 |
| `3:05`, `3;05`, `3m5`, `3 minutes 5 seconds` | 3:05 |
| `90s` | 1:30 |
| `1.5h` | 1:30:00 |
| `1:02:03` | 1:02:03 |

A bare number means minutes. A preview on the right shows how your input was read.

## Controls

- **Return**: start
- **Space** or click the ring: pause / resume
- **Esc**: cancel
- **Drag** the pill to move it
- **⌘Q**: quit

## Build

Requires macOS 26 or later and a Swift toolchain with the macOS 26 SDK or later (Xcode or the Command Line Tools).

```sh
./build.sh
open build/Timer.app
```

The script runs the parser tests, then builds the app. To install it, copy `build/Timer.app` to `/Applications`.

Built with SwiftUI and AppKit, with no dependencies.
