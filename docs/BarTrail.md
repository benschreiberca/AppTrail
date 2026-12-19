# BarTrail

BarTrail runs independently. Closing its window leaves the menu control available. Quit BarTrail to remove its menu items and end its MCP session.

## Organize existing menu icons

1. Open BarTrail. Hold **Command** and drag the **│** divider so the icons you want to hide sit on its left. Keep the BarTrail control on the right of the divider.
2. Click the divider or choose **Hide Icons**. BarTrail widens its own menu item to push icons on the left out of view. It does not read, move individually, or operate another app’s menu items.
3. Choose **Show Hidden Icons** in the BarTrail menu or window. With BarTrail active, **Shift-Command-H** also toggles the divider.
4. Set **Hide again** to a delay from 1 to 120 seconds for automatic hiding after a reveal. Set it to **Manually** to keep the icons shown. A new session starts expanded.

If you lose sight of the control, reopen BarTrail from the Dock, Finder or Trail and use **Show Hidden Icons** or **Disable BarTrail**. Disabling removes the divider and separate group menus while keeping the control available. Quitting also releases the space.

macOS controls placement and available space. Some system icons stay fixed. A notch, a crowded menu, or a macOS release that limits status item width may affect the result. You can Command-drag separate group menus to the right of the divider to keep them visible.

## Group app shortcuts

Create a group, choose an icon, and select **Add Apps**. Search by name or bundle ID. BarTrail checks Applications, System Applications, and your home Applications folder, including one level of subfolders. It also checks for the four expected Trail apps beside BarTrail using their names, bundle IDs and executable locations. **Refresh** updates the catalog.

Use the sidebar arrows to reorder groups and the row arrows to reorder shortcuts. The eye toggles a shortcut. The **Visible** switch toggles the whole group. Hidden groups remain editable in the sidebar. Removing a shortcut or group leaves the app installed.

- **One menu** puts visible groups inside the BarTrail control.
- **Names**, **Icons**, and **Both** add separate menus for visible groups. The main control keeps a copy of each visible group so you can reach it on a crowded display.

A shortcut opens an app when you choose it. It cannot reproduce the controls of that app’s original menu icon. BarTrail stores its settings, group names and ordered shortcut IDs in local preferences.

## Optional MCP access

Use **MCP off · Set Up…** in the footer to copy the local bridge path and enable access for this session. Agents with access can read the installed app catalog and edit groups and settings. They cannot open an application, rearrange macOS icons, or enable their own access. Disabling BarTrail’s divider is separate from turning off MCP.

| Tool | Inputs and result |
| --- | --- |
| `bartrail_status` | Read all settings, allowed symbols, group IDs, shortcuts and visibility. |
| `bartrail_apps` | Optional `search` returns matching names and bundle IDs. |
| `bartrail_settings` | Set any of `enabled`, `collapsed`, `delay` (0–120 seconds), `style` (`compact`, `names`, `icons`, `both`). |
| `bartrail_create_group` | Supply a unique `name` of 1–24 characters. Returns `groupID`. Up to 24 groups. |
| `bartrail_edit_group` | Supply `groupID` and change `name`, `symbol`, `visible` or `position`. |
| `bartrail_delete_group` | Supply `groupID` to remove the group and its shortcuts. |
| `bartrail_add_app` | Supply `groupID` and an installed `bundleID`. |
| `bartrail_edit_app` | Supply `groupID`, `bundleID` and a new `position` or `visible` value. |
| `bartrail_remove_app` | Supply `groupID` and `bundleID` to remove the shortcut. |

Positions start at 1 and include hidden entries. Invalid edits leave the previous settings intact.
