# BentoClip

Choose **Start Recording** in the window or the clipboard menu. Each launch starts with recording off and an empty history. Starting or resuming skips whatever is already on the clipboard. Closing the window leaves BentoClip running in the menu bar. Choose **Pause** before copying private information, or **Quit BentoClip** to release the history.

- Press **⌘F** to search, click a row to read it in full, or select **Pinned** to filter the list.
- Choose **Copy** or a recent or pinned menu item to put plain text on this Mac’s clipboard. Paste in your destination with **⌘V**. BentoClip never types into other apps.
- Use the trash icon to remove one entry. **Clear All…** removes every entry, including pins, after confirmation. Neither action clears the system clipboard.
- Select **Exclude Apps…** to add apps, or use the minus button to remove an exclusion. Changes apply to future copies. Remove existing clips separately.

## Privacy and limits

History lives in memory. BentoClip saves only its limit, retention and excluded app identifiers in preferences. The defaults are 50 clips and one hour. The oldest unpinned clips make room for new copies. If every slot is pinned, unpin a clip or increase the limit. Pins still expire, including while paused. Shortening retention or reducing the limit locally can remove entries immediately. **Until quit** disables time-based expiry for this session and future sessions, but history still clears on quit.

BentoClip checks for changes roughly every 0.6 seconds. Rapid copies can be missed. It keeps nonblank plain text up to 64 KiB per copy. Identical text moves to the top and keeps its pin. Items marked concealed, temporary or automatically generated are skipped. BentoClip checks the frontmost app and a source identifier when supplied. App switching, background copies and missing or inaccurate markers make exclusions imperfect. **Unmarked secrets can still be recorded.** Anyone who can open the window or menu can see saved text.

On macOS 15.4 and later, select the pasteboard status in the footer to review the system setting. macOS may ask about access when a new copy arrives. System Settings may list BentoClip only after the first prompt. Denying access stops capture. After changing the setting, start or resume in BentoClip.

## Optional local MCP

Use **MCP off · Set Up…** to find the bundled executable and enable this session. Any process running as your Mac user can call the tools while enabled. Choose **Turn Off** or quit to disconnect.

| Tool | Available operations |
| --- | --- |
| `bentoclip_status` | Read capture state, pasteboard access, limit and retention. |
| `bentoclip_pause` | Pause recording. |
| `bentoclip_settings` | Set `limit` to 10, 25, 50, 100 or 200, or `minutes` to 15, 60, 240, 1440 or 0 for until quit. Changes that immediately discard entries are rejected. |

The tools cannot return clip text, search history, copy items, change app exclusions, grant permission or start or resume recording.
