# Inkpath

Inkpath draws your day. It follows your pointer from the menu bar and turns each day into one print: thin lines where you moved fast, darker ones where you slowed down, a red dot for every click and a blot of ink where you stopped to think. And because your pointer gets around, it brings back stamps.

**[Download Inkpath](https://github.com/neokumar1/Inkpath/releases/latest)** for Macs with Apple silicon and macOS 26 or later. It's free and open source. macOS will warn you the first time you open it: [here's why, and what to do](#install).

<img src="docs/pictures/replay.gif" width="900" alt="A sheet of paper slowly fills with thin blue-black lines, red dots and a few round blots. The caption says 360 ft and 773 clicks.">

The pictures on this page are made-up days, because a real one would show you mine.

## What it does

- **One print a day**, by itself. There's nothing to start or save.
- **Replay** draws the whole day again in 12 seconds. Drag the slider to see where you were at 3 in the afternoon.
- **The gallery** keeps every day, month by month, with what each month adds up to.
- **Export** a PNG that's sharp at 12 inches wide, a PDF, or an SVG that a pen plotter can draw. Or press ⇧⌘C and paste the picture anywhere.
- **The numbers** are in the caption: how far your pointer travelled, measured with the real size of your display, and how often you clicked.
- **Light or dark paper**, the same as your Mac or always the one you like.

There are three styles, and you can switch any day between them.

| Ink on paper | Night lights | Contour map |
|---|---|---|
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/ink-dark.jpg"><img src="docs/pictures/ink.jpg" alt="Thin lines and red dots on a sheet of paper."></picture> | <img src="docs/pictures/night.jpg" alt="Glowing lines on a dark blue night, gold in the morning, blue at noon and rose in the evening."> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/contour-dark.jpg"><img src="docs/pictures/contour.jpg" alt="A hiking map. The places the pointer visited most are the hills."></picture> |
| Slow is dark, fast is thin | The colour follows the time of day | The places you visit most become hills |

<img src="docs/pictures/window-gallery.jpg" width="900" alt="The gallery in dark mode: nine days in Night lights, three in a row.">

## Stamps

<img src="docs/pictures/stamp.gif" width="420" align="right" alt="Fine lines engrave the Eiffel Tower on a blank stamp. It gets its colour, tears off along the perforations and is postmarked.">

There are 47 to earn, and each one engraves itself when you open Inkpath.

- **Climb.** However far your pointer moves, that's how high you are. A giraffe takes minutes, the Eiffel Tower a couple of days, the edge of space a year or two.
- **Dive.** However far you scroll, that's how deep you are, from a diving pool to the Challenger Deep.
- **Walk.** What if every click were a step of 0.7 m? A thousand clicks take you 700 m down the road. The first stamp is a football pitch, the last one the way to Santiago de Compostela.
- **Displays, great days and holidays.** One for each kind of display, one for a day with a thousand clicks and one for a day with hardly any.

The heights and distances are real ones, and most stamps link to their source.

<br clear="right">

<img src="docs/pictures/window-stamps.jpg" width="900" alt="The album: three rows of engraved stamps called Climb, Dive and Walk, and empty places for the ones still to come.">

**Send one as a postcard**, in landscape or in the tall shape for Stories. It shows the stamp and how far you got, never where your pointer went. You choose whether it says which Mac it's from.

<img src="docs/pictures/postcard.jpg" width="600" alt="A postcard. Greetings from 330 m above my desk. The tip of the Eiffel Tower, and I never left my chair. From MacBook Pro and Studio Display.">

## Install

1. **Download** [Inkpath.dmg](https://github.com/neokumar1/Inkpath/releases/latest) and open it.
2. **Drag Inkpath onto the Applications folder.**
3. **Open Inkpath from your Applications folder.** macOS says it can't check it. Click **Done**.
4. **Tell macOS it's fine.** Open **System Settings > Privacy & Security**, scroll down to Security, click **Open Anyway** next to Inkpath, and enter your password. You do this once for each version.

macOS warns you because Inkpath isn't signed with a paid Apple developer account, so Apple can't say who made it or whether it's safe. Only continue if you trust this page. You can also build it yourself, which avoids the warning.

<details>
<summary>Build it yourself</summary>

You don't need Xcode, only Apple's free command line tools. If you don't have them, run `xcode-select --install` first.

```
git clone https://github.com/neokumar1/Inkpath
cd Inkpath
make install
```
</details>

<details>
<summary>Check your download</summary>

GitHub builds every release from the source here and signs a statement about it. With [GitHub's command line tool](https://cli.github.com), this checks yours:

```
gh attestation verify Inkpath.dmg --repo neokumar1/Inkpath
```
</details>

## Privacy

Inkpath writes down where your pointer went, when it clicked and how far you scrolled. It can't see your keys or your screen, and macOS doesn't ask you for any permission because Inkpath doesn't need one.

A pointer's path can still give something away. If you type a password on an on-screen keyboard, the clicks are in that day's file, and someone with the file could work out what you typed. So:

- Your days stay on your Mac, in `~/Library/Application Support/Inkpath`. Other user accounts can't open them, but they aren't encrypted, so an app you run could read them.
- **Pause** is one click away in the menu bar.
- Turn off **Keep drawings** in Settings, and Inkpath writes down the distance, clicks and scrolling, never the places.
- You can delete one day or all of them. Stamps you earned on a deleted day stay, unless you delete everything.

There's no account and no tracking. Inkpath goes online only when you click **Check for Updates**, to ask GitHub for the newest version number.

## What it costs your Mac

Measured on an M1 Max with the window closed: 0% of the CPU while the pointer rests, about 2% of one core while it moves and about 5% while you scroll fast. Nearly all of that is macOS handing over the events. It takes about 70 MB of memory, and a busy day takes about 1 MB of disk space.

## Good to know

- With several displays, each one gets its own print. Inkpath shows the one you used most, and you can pick another below it.
- Distances are as good as the size your display reports. Macs, Apple's displays and most monitors get it right. If a TV doesn't, Inkpath asks you once, and you can correct any size in Settings. I've only tried it on a MacBook Pro and with made-up displays, so [tell me](https://github.com/neokumar1/Inkpath/issues) if yours is wrong.
- To remove Inkpath, choose **Delete All…** in its settings if you don't want to keep your days, then drag the app to the Trash.
- Something wrong, or an idea? [Open an issue](https://github.com/neokumar1/Inkpath/issues).

## Others who did this

[IOGraph](https://github.com/anatolyzenkov/IOGraph) by Anatoly Zenkov turned mouse movements into art long before Inkpath. Start it, work for a while, and save the picture. If you'd rather have an odometer with badges and a leaderboard, look at Deskathon on Setapp, which gave me the idea.

## Contributing

Inkpath is written in Swift and has no dependencies. [CONTRIBUTING.md](CONTRIBUTING.md) shows how to try it with made-up days and how to add a style.

It's available under the [MIT licence](LICENSE).
