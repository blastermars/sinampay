<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-dark.png">
  <img src="docs/hero-light.png" alt="Sinampay. Screenshots and clips, hung out to dry. A screenshot, a photo and a copied note hang from a line strung with fiesta banderitas, held by bright plastic clothespins.">
</picture>

<p align="center">
  Free and open source. For macOS 14 and later.
  <br>
  <a href="#build-from-source">Build from source&nbsp;&rsaquo;</a>
</p>

<br>

## Isampay mo na.

*Sinampay* is Filipino for the laundry hung out to dry: the line of clothes
on every terrace and window from Batanes to Jolo, held by bright plastic
*sipit*.

Every screenshot you take, and everything you copy, hangs on a line just
above your screen. Rest the pointer in the menu bar and it glides down.
Move away and it's gone.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/demo-dark.gif">
  <img src="docs/demo-light.gif" alt="The pointer rests against the top edge, the line slides down with three cards swinging gently, a click copies one, and the line tucks away when the pointer leaves.">
</picture>

<br>
<br>

## A gesture for everything.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/bento-dark.png">
  <img src="docs/bento-light.png" alt="Click to copy. Hold to mark up. Drag to share. Let it go.">
</picture>

<br>
<br>

| | |
|:--|:--|
| Click | Copy it back to the clipboard. |
| Press and hold | Edit a screenshot, or open a text clip in your text editor. |
| Double click | Open it. |
| <kbd>Space</kbd> with the pointer on it | See it large in Quick Look. <kbd>Space</kbd> again puts it away. |
| Right click | Copy, copy with background, copy the text in it, Quick Look, pin, open, edit, share, save or let it go. Clicking a card also brings it in front of any it overlaps. |
| Drag sideways | Slide it anywhere along the line. It stays where you drop it. |
| Pull down, then drag into an app | Send a copy. It stays on the line. |
| Drag a picture onto the line | Hang it. The line comes down when you reach the menu bar, and the file stays where it is. |
| Pull down, then drag into a folder | Keep it there. It leaves the line. |
| Pin, from the right-click menu | A paperclip holds it: it never falls off a full line and stays up through Take everything down. |
| Take down cards older than, in Settings | Off at first. After 1, 3 or 7 days, old cards come down by themselves, all in one step Undo brings back. Pinned cards stay. |
| Tidy up the line, in the menu bar | Snap every card back into even slots. |
| Drag to the Trash, or click the cross | Let it go. |
| Click Undo, or press <kbd>⌘</kbd>&thinsp;<kbd>Z</kbd> with the pointer on the line | Hang it back up where it was. The last ten things you let go can come back, including cards that fell off a full line. |
| Rest the pointer in the menu bar | Bring the line down on that screen. How quickly is up to you, in Settings. |
| Click anything in the menu bar | Put it away. |
| <kbd>⌃</kbd>&thinsp;<kbd>⌥</kbd>&thinsp;<kbd>S</kbd> | Show or hide the line. Change it in Settings. |
| <kbd>1</kbd> to <kbd>9</kbd>, after the shortcut | Copy that card and put the line away. The cards show their numbers; <kbd>Esc</kbd> puts the line away. |

<br>

## Screenshots and clipboard, on one line.

**Screenshots** hang the instant you take them. Hand Sinampay your
screenshots<sup>1</sup> and they skip the Desktop entirely: no floating
thumbnail, no five-second wait, and only what you drag out is kept.

Want to crop it or point something out first? Turn on **Edit before
hanging** in Settings, and each new screenshot opens in the editor before
it hangs: crop it, draw arrows, add text, and it hangs when you're done.
Cancel, and it hangs as it was. A screenshot taken to the clipboard works too,
and the clipboard gets the edited version.

Sharing one in a post or a slide? Right-click it and choose **Copy with
background**: it lands on your clipboard on a fiesta gradient in the colours of
its sipit, with room around it, rounded corners and a soft shadow.

**Screen recordings** hang too, with their first frame and a play mark.
Space plays one in Quick Look, and a long press opens it in QuickTime.

**Clips** hang too. Copy some text or an image and it joins the line
quietly, without pulling it down over your work. Text hangs as a little note
on warm paper. Click it to copy it again. Anything your password manager
marks as private is never kept, nor anything copied in Terminal, iTerm,
Ghostty, Keychain Access or Passwords. Change that list, or turn clipboard
history off, in Settings.

<br>

## Para sa Pinoy.

- Plastic sipit in blue, red, yellow, green and pink, one per card.
- A few small fiesta banderitas in the gaps of the line. They can be turned off.
- A sunset over Manila Bay for the icon.
- The app speaks Filipino, English and Spanish, following your Mac's language.

<br>

## Private by design.

No account. No network. No analytics. Sinampay runs entirely on your Mac.
Screenshots and clips never leave it. Clips are kept in
`~/Library/Application Support/Sinampay/Clipboard` while they hang. A clip
you let go waits in the `Undo` folder beside it, so Undo can bring it back,
even after quitting, for ten minutes. Only you can open those folders, Time
Machine leaves them out of backups, and the line is hidden from screen
sharing and recordings.

<br>

## Tech Specs

| | |
|:--|:--|
| **Compatibility** | macOS 14 Sonoma or later, on Apple silicon and Intel |
| **Languages** | Filipino, English, Spanish |
| **Built with** | Swift, AppKit and SwiftUI |
| **Network access** | None |
| **Price** | Free |
| **License** | MIT |

<br>

## Build from source

```sh
git clone https://github.com/blastermars/sinampay.git
cd sinampay
scripts/build-app.sh
open build/Sinampay.app
```

Requires the Swift toolchain. Xcode is optional. `scripts/test.sh` runs the
tests. The bundle identifier is
`io.github.blastermars.Sinampay`; forks should set `BUNDLE_ID` to a
reverse-DNS name they control. Local builds are signed ad hoc, so macOS asks
again for access to the Desktop, and to paste from other apps, after each
rebuild.

<details>
<summary>Inside the app</summary>
<br>

| File | Role |
|:--|:--|
| `AppDelegate.swift` | Menu bar, shortcut, revealing and tucking away the line |
| `LinePanel.swift` | The transparent strip along the top of the screen |
| `LineView.swift` | The line, the banderitas and where each card hangs |
| `PeggedView.swift` | One card: glass frame, sipit, swing and breeze |
| `Palette.swift` | The fiesta colours |
| `GrabArea.swift` | Click, long press, drag and drop, VoiceOver |
| `ScreenshotWatcher.swift` | Notices new screenshots |
| `Clipboard.swift` | Clipboard history and text notes |
| `Inbox.swift` | Takes over screenshot settings and always puts them back |
| `Markup.swift` | Opens the system Markup editor and saves the result |
| `FullScreen.swift` | Knows when to stay hidden |
| `HotKey.swift` | The global shortcut |
| `Line.swift` | What is hanging, and what you can do with it |

Every image here, the icon included, is drawn in code by
`scripts/make-icon.swift` and `scripts/make-readme-art.swift`.
`scripts/make-dmg.sh` builds the disk image for releases.

</details>

<br>

## Credits

Sinampay is a fork of [Tendedero](https://github.com/alejandrobujan/tendedero)
by [Alejandro Buján](https://alejandrobujan.com), whose code is MIT
licensed. The Tendedero name and icon belong to its author and are not used
here.

---

<sub>
1. On first launch, Sinampay offers to handle your screenshots. If you accept, it turns off the floating thumbnail and saves new screenshots to its own folder, two settings also found under Options in Cmd+Shift+5. Your previous settings are saved and restored when Sinampay quits, when the option is turned off in Settings, and on the next launch if the app ever crashes. If you pick another save location in Cmd+Shift+5, Sinampay follows your choice. Sinampay hides automatically while an app is in full screen.
</sub>
