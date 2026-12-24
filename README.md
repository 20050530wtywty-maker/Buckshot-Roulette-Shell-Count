# Buckshot Roulette Shell Count

**[Download for Windows · English](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-en.zip)** · [Installation](#installation) · [Report a bug](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/issues) · [简体中文](README.zh-CN.md)

Shell Count keeps the remaining **live** and **blank** shells in the top-right corner of Buckshot Roulette. When you use the Burner Phone, your clues appear below the counts, one line per call.

## In-game preview

*English screenshot coming soon.* [See the Chinese HUD in a match](README.zh-CN.md#游戏截图)

<!-- Replace the line above with the following after uploading shell-count-en.png
![Live and blank counts in the top-right corner of Buckshot Roulette](shell-count-en.png)
-->

## Reading the HUD

| In the game | On the display |
| --- | --- |
| A new load starts | Red **Live** and blue **Blank** counts appear. Previous clues clear. |
| Someone fires or ejects a shell with Beer | The counts update. If the shell had a note, that line disappears. |
| You use the Burner Phone | Each clue appears once the phone finishes speaking. Other players’ calls stay private. |
| Someone uses an Inverter | The counts stay put until the shell is fired or ejected, so the change cannot give away the current shell. |

**Why count from the end?** With six shells left, the phone says the fifth is live. The HUD reads `2nd to last · Live`. After three shots, that shell is still second to last. You never have to renumber the clue.

## Installation

1. Close the game. Download the [English ZIP](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-en.zip) or the [简体中文 ZIP](https://github.com/20050530wtywty-maker/Buckshot-Roulette-Shell-Count/releases/latest/download/Buckshot-Roulette-Shell-Count-Windows-zh-CN.zip).
2. Select **Extract All** outside the game folder. Open the extracted folder and double-click `Setup.cmd`.
3. Enter **1** to install or update. Check the Steam folder shown and press **Enter** to accept it.
4. Launch the game from Steam. The HUD appears when the first shells are loaded.

If the installer cannot find the game, right-click **Buckshot Roulette** in Steam, then select **Manage → Browse local files**. Open `Buckshot Roulette_windows` and paste the path of the folder containing `Buckshot Roulette.exe` into the installer.

### Change language or uninstall

- **Switch languages** by closing the game and installing the other ZIP. You can also edit `ShellCount\language.txt` beside the game executable. Use `en` or `zh-CN`. This setting affects only Shell Count.
- **Uninstall** by closing the game, running `Setup.cmd` again and choosing **2**. The installer removes Shell Count’s files and its entry in `override.cfg`, preserving other mods’ entries.
- **Moved the game?** Run option **1** again to update the path in `override.cfg`.

## Compatibility

Built for the **Windows Steam version of Buckshot Roulette**. Tested on v2.2.0.6 in single-player and with locally simulated multiplayer host and guest events. Live online matches are unverified.

The [AI Advisor](https://github.com/20050530wtywty-maker/Buckshot-Roulette-AI-Advisor) in the upper-left of the Chinese screenshot is a separate, optional mod. Shell Count works on its own. The game is required and is sold separately.
