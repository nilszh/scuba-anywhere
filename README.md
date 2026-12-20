# Scuba Anywhere – the scuba gear, wherever you are

A VISE Luau script for VODKA. Press one key and you wear the game's own scuba gear, on land, on any boat or on
the beach. Press it again and your clothes are back.

![Scuba Anywhere](scuba-anywhere-cover.png)

<p align="center">
  <a href="https://github.com/nilszh/scuba-anywhere/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/nilszh/scuba-anywhere?style=flat-square&color=2b3240&label=release"></a>
  <img alt="GTA VI 1.0.2.1" src="https://img.shields.io/badge/GTA%20VI-1.0.2.1-E81B2C?style=flat-square">
  <a href="https://github.com/letilav0/VISE"><img alt="Built for VISE" src="https://img.shields.io/badge/built%20for-VISE-2160F0?style=flat-square"></a>
  <img alt="One Luau script" src="https://img.shields.io/badge/Luau-one%20script-2b3240?style=flat-square">
  <img alt="Keyboard: K key" src="https://img.shields.io/badge/keyboard-K%20key-2b3240?style=flat-square">
  <a href="https://github.com/nilszh/scuba-anywhere/blob/main/LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/nilszh/scuba-anywhere?style=flat-square&color=2b3240&label=license"></a>
</p>

**Download:** [latest release](https://github.com/nilszh/scuba-anywhere/releases/latest) (`Scuba-Anywhere-v1.0.1.zip`)

**Found a bug?** [Open an issue](https://github.com/nilszh/scuba-anywhere/issues/new/choose).

## Features

- **Real scuba gear.** It is the outfit from the game's dive boats, with the tank: 30 minutes of air instead of about one.
- **Your clothes come back.** The script remembers every piece you wore and puts exactly those back on. It does not
  overwrite your saved outfits.
- **The gear stays on** until you take it off or change clothes. If the game takes it off by itself, the script puts it
  back on.
- **Unlimited Air.** A switch in the VISE Menu: the air never runs out while you wear the gear. Off by default.
- **Dive bag.** Hold the key to put the dive bag from the boats in front of you, hold it again to pack it away.
- **Small message** at the top of the screen when you put the gear on or take it off.
- **English and German.** The script follows the game language and uses English for all others. More languages can be
  added in the script.

## Requirements

- [VODKA](https://github.com/skuza-oss/vodka).
- [VISE](https://github.com/letilav0/VISE/releases/latest), installed into the VODKA folder.
- Optional: the **VISE Menu**, for Unlimited Air and to change the key there.
- Luau scripts enabled. By default `vise.ini` has `enable_luau_watch = true`.
- Tested on game build 1.0.2.1 with VISE 0.9.0.

## Installation

1. Install VISE if you do not have it yet (see Requirements).
2. Extract the ZIP into your VODKA folder (the one with `vodka.exe`), so the script ends up at
   `vodka-win64\scripts\scuba-anywhere.luau`. Or copy `scripts\scuba-anywhere.luau` there by hand.
3. Start the game through VODKA as usual. If it is already running, VISE loads the script by itself.
4. Check that it loaded. `vodka-win64\vise.log` should contain the line `scuba-anywhere: loaded 1.0.1, key K`.

## Usage

| Key | What it does |
| --- | --- |
| Tap **K** | Puts the scuba gear on, or takes it off again |
| Hold **K** | Puts the dive bag in front of you, or packs it away |

In the **VISE Menu** the script has its own page under **Lua mods > Scuba Anywhere**:

| Entry | What it does |
| --- | --- |
| **Scuba gear on/off** | Like tapping the key |
| **Place/pack dive bag** | Like holding the key |
| **Unlimited Air** | The air never runs out while you wear the gear. Kept across restarts. |
| **Key** | Click it, then press the new key (A-Z, 0-9, F1-F12). `Esc` cancels. Kept across restarts. |

## Settings

All settings are in the `CONFIG` table at the top of `scuba-anywhere.luau`. Save the file and VISE reloads it.

| Setting | Default | What it does |
| --- | --- | --- |
| `key` | `"K"` | Tap for the gear, hold for the bag. Changing it here replaces a key chosen in the menu. |
| `hold_s` | `0.6` | How many seconds to hold the key for the bag |
| `keep_on` | `true` | Puts the gear back on when the game takes it off by itself |
| `unlimited_air` | `false` | Unlimited air while you wear the gear. Changing it here replaces the choice in the menu. |
| `language` | `"auto"` | `"auto"` follows the game, `"en"` or `"de"` fixes it |
| `notice_x` / `notice_y` | `0.5` / `0.09` | Where the message appears, as a share of the screen |
| `notice_size` | `26` | Text size of the message on a 1080-line screen. It grows with your resolution. |

## Known limitations

- Does nothing in missions, in cutscenes and while you switch characters.
- The dive bag is new: whether the game offers its own prompt at a placed bag has not been confirmed yet. The key
  always works without it.
- Tested with Lucia. Jason, getting into vehicles and changing clothes in a shop while wearing the gear have not been
  tested specifically.
- Another mod that changes your clothes at the same time can conflict with this one.

## Uninstall

Take the gear off with `K`, then delete `scripts\scuba-anywhere.luau` from your VODKA folder.
`Scuba-Anywhere-README.md`, `Scuba-Anywhere-cover.png` and `Scuba-Anywhere-LICENSE.txt` can be deleted too.

## Troubleshooting

- **Nothing happens when you press K:** look in `vise.log` for lines starting with `scuba-anywhere:`. If there are none,
  the script is in the wrong folder or Luau scripts are disabled.
- **"Not available right now":** you are in a mission or cutscene, or the last change is still finishing. Try again after
  a moment.
- **A line with `scuba-anywhere: off, ...`:** the script stopped because of an error, often a VISE that is too old.
  Update VISE, and report the line if it stays.

## License

MIT, see [LICENSE](LICENSE).

## Credits

Built on [VISE](https://github.com/letilav0/VISE) (scripting engine, SDK and outfit loading) and
[VODKA](https://github.com/skuza-oss/vodka).
