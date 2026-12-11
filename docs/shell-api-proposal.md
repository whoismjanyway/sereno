# Proposal: a Shell API for KOReader

*A draft for the KOReader project (roadmap issue #13). It comes from what Sereno needed to replace KOReader's everyday interface without patching it, and from what other interface plugins (SimpleUI, ZenOS, Project: Title) patch today.*

## The problem

Several plugins give KOReader a different everyday interface: a home screen, a tab bar, quick controls, a different reader toolbar. KOReader has no extension points for these, so each plugin either:

- **patches KOReader's code** (CoverBrowser's `FileManager`/`Menu` methods, `ReaderMenu`, `TouchMenu`), which breaks on KOReader updates and makes two such plugins impossible to install together, or
- **covers KOReader's windows** with its own full-screen window (what Sereno does), which works but fights KOReader's assumptions. For example, KOReader quits when its window stack is empty, so a plugin window left open after *Exit* keeps it alive.

Every one of these plugins re-solves the same few problems. Small, documented hooks would let them stop patching and coexist.

## What Sereno had to do, and how

| Need | What Sereno does today (no patches) | Fragile because |
|---|---|---|
| A home screen instead of the file browser | Shows a full-screen widget over the `FileManager` in `onShow`; closes it in `onCloseWidget` so *Exit* still empties the stack | Order of `Show` and first paint; another plugin doing the same wins or loses at random |
| Home after closing a book | Sets a flag in `onCloseDocument`, shows the home screen in the next `FileManager`'s `onShow` | No event says "the reader closed and the file manager is back" |
| Its own reader toolbar | `registerTouchZones` with `overrides` on `readermenu_tap`, `readerconfigmenu_tap`… | Zone ids are internal names; two plugins overriding the same zones conflict silently |
| Quick controls | A swipe zone at the top edge, then KOReader's own events (`ToggleWifi`, `ToggleNightMode`, `IterateRotation`) | Fine: events are the right tool |
| Physical Home key | `onHome` in the plugin, which `FileManager` passes to its modules before handling it | Relies on plugin order among `FileManager`'s children |
| A page number / running head | `ReaderView:registerViewModule` and turning the footer off with `applyFooterMode` | Fine, but the footer state is global |
| Settings in their own tab | A `TouchMenu` with the plugin's tab first, then `ui.menu.tab_item_table` | Reads an internal table |

## Proposed hooks

Each is small, opt-in, and does nothing until a plugin uses it.

### 1. `UIManager:registerHomeProvider(provider)`

```lua
UIManager:registerHomeProvider{
    name = "sereno",
    show = function(reason) ... end,  -- "start", "after_reader", "home_key", "gesture"
    close = function() ... end,
}
```

- The file manager calls `show` instead of painting its own list at start, after a book closes, and on *Home*. If no provider is registered, behaviour is as today.
- One provider is active at a time, chosen in *Settings → Home screen*, so several interface plugins can be installed at once and the user picks one.
- *Exit* calls `close` before tearing down, so a provider never keeps KOReader alive.

### 2. `ReaderUI:registerToolbar(toolbar)`

```lua
ui:registerToolbar{
    name = "sereno",
    top = function(ges) ... end,     -- a tap in the top band
    bottom = function(ges) ... end,  -- a tap in the bottom band
}
```

- KOReader's menu and config bars become the default toolbar. A plugin replaces them without knowing internal zone ids.
- The user picks the toolbar, like the home provider. KOReader's own menus stay reachable from any toolbar through a documented `ShowReaderMenu` / `ShowConfigMenu` event.

### 3. `registerQuickControl(control)`

```lua
QuickControls:register{ id = "wifi", label = _("Wi-Fi"), icon = "wifi",
    state = function() return NetworkMgr:isWifiOn() end, toggle = function() ... end }
```

A list of controls that any interface's quick panel can show. KOReader would register its own (Wi-Fi, night mode, frontlight, rotation, sleep), and plugins add theirs. An interface plugin draws the list in its own style, so a new control appears in every interface at once.

### 4. Events that exist implicitly today

- `ReaderClosed(file)` after the reader is gone and the file manager is showing.
- `HomeRequested(reason)`, sent by the Home key, the title bar's home icon and the gesture, before the file manager handles it.

## Compatibility

- Nothing changes for users who don't install an interface plugin.
- Plugins that patch today keep working. The hooks give them a supported path to move to, one release at a time.
- The hooks fit KOReader's existing patterns (`registerModule`, `registerTouchZones`, `registerViewModule`, the dispatcher).

## Next steps

1. Open a discussion on KOReader's GitHub with this text and ask the maintainers whether they would accept such hooks, and in which shape.
2. If yes: implement `HomeRequested` and `ReaderClosed` first (smallest, most useful), then the home provider, then the toolbar.
3. Sereno moves to each hook as soon as it ships in a KOReader release, keeping today's approach for older releases.
