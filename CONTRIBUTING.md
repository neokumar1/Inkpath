# Contributing

You need a Mac with Apple silicon, macOS 26 or later and Apple's command line tools (`xcode-select --install`). Xcode isn't necessary.

```
make try      # opens a separate copy with 14 made-up days
make test     # builds and runs every test
make looks    # draws quiet, normal and busy days in every style to build/looks
```

The copy from `make try` has its own settings and keeps its days in `build/days`, away from yours. It does follow your real pointer, so look at a picture of today before you share it. Check your change in light and dark: **Settings > Appearance**.

## Where things are

| Folder | What it does |
|---|---|
| `Sources/InkpathCore` | Turns moves, clicks and scrolling into entries, and keeps one file per day |
| `Sources/InkpathPrint` | Turns a day into marks (lines, areas and dots), and marks into a picture, PDF or SVG |
| `Sources/Inkpath` | The app: menu bar, window, gallery and settings |
| `Sources/InkpathRender` | Draws made-up days and the icon, for developers |

A day's file only ever grows. If the Mac loses power halfway through an entry, Inkpath cuts off that entry and keeps the rest.

Everything is drawn behind one lock (`Print.turn`). On macOS 27.2, Core Graphics draws smooth curves slightly differently when two threads draw at once, even into separate pictures, and the same day should always give the same print.

## Adding a style

1. Add a case to `Style` with its paper, caption colour and name, and a symbol for it to the toolbar in `MainView.swift`.
2. Write a file like `ContourMarks.swift` that turns a day into marks.
3. Run `make looks` and look at the quiet and the busy day. The busy one is the hard one.

Replay, the gallery and all three exports use the marks, so they work without changes.

## Releasing

Change the version in `Support/Info.plist` and describe it in `CHANGELOG.md`. Pushing a tag such as `v1.0.1` makes a draft release on GitHub.
