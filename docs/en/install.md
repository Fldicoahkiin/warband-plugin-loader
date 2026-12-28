# Install, remove and troubleshoot

[README](../../README.en.md) · **Install** · [Tutorial](tutorial.md) · [Write a plugin](writing-plugins.md) · [中文](../install.md)

You need Windows and [WSE2](https://www.wse2.com). The [tested versions table](engine.md#versions) shows how far each WSE2 version has been tested.

## Install

1. Download the archive from the [releases page](https://github.com/Fldicoahkiin/warband-plugin-loader/releases) and unpack it.
2. Quit the game and drag your Warband game folder (the one that holds `mb_warband_wse2_x64.exe`) onto `install.cmd`.
3. Type the folder name of the module that should use plugins. Press Enter for `Native`.
4. Start the game and press F10 on the map or in battle. If the plugin menu appears, the install worked.

To add another plugin, unpack it, put the whole folder in the game's `plugins` folder and restart the game. Run steps 2 and 3 once for every module that should use plugins. You only need one copy of the plugins themselves.

You can also install from the command line, for several modules at once or for the 32-bit program. Go to the unpacked folder first:

```powershell
.\install.cmd 'D:\Games\MountBlade Warband' 'Native,Pendor'
.\install.cmd 'D:\Games\MountBlade Warband' Native -Dll x86
```

You can unpack the archive anywhere except right in the game folder.

The install script changes the places below. Running it again only updates them and never adds anything twice.

| Location | What goes there |
|---|---|
| `plugins\` | The loader and the three included plugins |
| `winhttp.dll` | The entry point for DLL plugins. If another tool already has a file with this name in the game folder, it is not overwritten |
| `Modules\<module>\lua\main.lua` | One line at the very top. The module's own content stays as it is |
| `Modules\<module>\lua\msfiles\header_operations.py` | Created if missing. If it exists, only the missing operations are added at the end |

## Remove

```powershell
.\install.cmd 'D:\Games\MountBlade Warband' Native -Uninstall
```

This removes everything listed above. The loader stays while another module still uses it. Other plugins you installed and the plugin data of your saves are not deleted.

The saves themselves were never changed, so they load both before and after removal. Troops and items you imported with oh-my-openbrf belong to the module, and removing the loader does not remove them. Creatures with skeletons of their own make the game crash without the plugins here, so undo their import in oh-my-openbrf first. After that, saves made with the imported content do not load until the same content is back.

## Troubleshooting

First check the state of the plugin in the menu. The red line says why it did not load. Then read `lua\plugins.log` in the module folder.

| Symptom | Cause and fix |
|---|---|
| F10 does nothing | Check that you started WSE2 and not the original game, and that you typed the module name correctly. If `lua\plugins.log` does not exist, the loader did not run |
| A message says `winhttp.dll` is needed | The DLL part is not installed, or it was installed for the other architecture. Install again with `-Dll x64` or `-Dll x86` |
| A message says the matching `.pdb` is missing | The `mb_warband_wse2_x64.pdb` that comes with WSE2 was deleted, or it is from a different version than the program. Reinstall WSE2 |
| `undefined operation` | The module's operations file does not have this operation. Run the install script again |
| The game reports `Incorrect skeleton type for anim` and quits | An imported creature did not get its own actions. Check that the creatures plugin is on |
| Your antivirus flags `winhttp.dll` | It has the same name as a system file, so false alarms are common. The source is in [native/loader](../../native/loader) and you can build it yourself |
| Two plugins get in each other's way | A line in `plugins.log` that reads "… stopped the script …" or "… stopped the operation …" names both. Change the order in `plugins\plugins.txt` |

To report a problem, click "Export a report" in the F10 menu and attach `plugins_report.txt` from the module's `lua` folder to an [issue](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new/choose). The file holds versions, the plugin list, settings and logs. It has no saves and no personal information.
