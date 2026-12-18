# Silencer Forever

[![CurseForge](https://img.shields.io/badge/CurseForge-Silencer_Forever-orange)](https://www.curseforge.com/wow/addons/silencer-forever)
[![License: All Rights Reserved](https://img.shields.io/badge/License-All_Rights_Reserved-red.svg)](LICENSE)
[![PayPal](https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&logoColor=white)](https://www.paypal.com/donate/?hosted_button_id=FG4KES3HNPLVG)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_A_Coffee-FFDD00?logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/kaldown)

If you find this useful, consider supporting development via [PayPal](https://www.paypal.com/donate/?hosted_button_id=FG4KES3HNPLVG) or [Buy Me a Coffee](https://buymeacoffee.com/kaldown).

Other addons:
- [Silencer](https://www.curseforge.com/wow/addons/silencer-whispers) - Whisper gatekeeper (Classic)
- [LazyProf](https://www.curseforge.com/wow/addons/lazyprof) - Profession leveling optimizer
- [VendorSniper](https://addons.wago.io/addons/vendorsniper) - Vendor restock sniper
- [CraftLib](https://www.curseforge.com/wow/addons/craftlib) - Recipe database
- [PickMe](https://www.curseforge.com/wow/addons/pickme) - LFG listing browser
- [EyesOnMe](https://www.curseforge.com/wow/addons/eyesonme) - PvP targeting awareness

Whisper gatekeeper for World of Warcraft Forever. Set a match word, turn the filter on, and Silencer takes every incoming whisper out of your chat: whispers with the match word wait in a list with an **Invite** button, everything else is kept in a second list to read later.

Built for group building: broadcast "whisper me **inv** for invite", then let Silencer collect the answers while the rest of the noise stays out of your chat.

## Features

- **Match word** - whispers containing it (default `inv`) go to the **Matched** list, with Invite and dismiss buttons
- **Silenced list** - every other whisper is kept, so nothing is lost
- **Blocked words** - whispers containing a word you block go to their own **Blocked** list; optionally a blocked word wins even when the match word is there too
- **Block classes** - a whisper with the match word from a class you block goes to Silenced instead of Matched
- **On-screen badge** - while the filter is on, a small badge shows its state and how many whispers wait (matched / silenced), so the filter is never left on by mistake. Left click opens the window, right click turns the filter off, drag to move
- **Boss fights** - during a boss encounter the game does not let addons see whispers. Silencer pauses on its own (the badge says PAUSED), whispers show in chat as usual, and filtering resumes after the fight
- **Minimap addon menu** - left click opens the window, right click turns the filter on or off
- **Combat safe** - the window closes when combat starts and comes back after it
- **Diagnostics** - `/sil diag` opens a copyable report for bug reports

## Usage

1. `/sil on` - turn the filter on
2. Set your match word in the window or with `/sil match <word>` (default: `inv`)
3. Broadcast in chat: *"Whisper me inv for invite"*
4. Matching whispers appear in the **Matched** tab - click **Invite**, or **x** to dismiss
5. Read the rest in the **Silenced** and **Blocked** tabs; set blocked words and classes in **Options**
6. `/sil off` - turn the filter off; whispers flow normally again

Tip: if new whispers open in their own chat tab (Options > Social > New Whispers), set it to **In-line** while the filter is on, or every silenced whisper opens an empty tab.

Each list keeps the newest 50 whispers.

## Installation

1. Download from [CurseForge](https://www.curseforge.com/wow/addons/silencer-forever)
2. Extract to your `Interface/AddOns/` folder
3. Type `/sil` in-game to open

## Slash Commands

| Command | Description |
|---------|-------------|
| `/sil` | Toggle window |
| `/sil on` | Enable filter |
| `/sil off` | Disable filter |
| `/sil match <word>` | Set match word (`/sil keyword <word>` also works) |
| `/sil words add <word>` | Add a blocked word |
| `/sil words remove <word>` | Remove a blocked word |
| `/sil words list` | Show blocked words |
| `/sil words clear` | Clear blocked words |
| `/sil block` | Show blocked classes |
| `/sil status` | Show status |
| `/sil clear` | Clear all lists |
| `/sil diag` | Show diagnostics |

## Compatibility

World of Warcraft Forever only. For Classic Era, TBC Classic and Anniversary use [Silencer](https://www.curseforge.com/wow/addons/silencer-whispers).

## License

All Rights Reserved - See [LICENSE](LICENSE) for details.
