[Liquid Glass UI](../README.md) · [한국어](ko/api.md) · [Icon names](icons.md) · [Full example](../examples/Example.luau)

# API guide

Start with **one** [import line](../README.md#load-the-library). Run the blocks below in order to build a settings window. The last section, [Attach a lens](#attach-a-lens), is a separate script for an existing UI.

[Window](#window) · [Controls](#controls) · [Shortcuts](#favorites-and-shortcuts) · [Dialogs](#notifications-and-dialogs) · [Themes](#color-and-themes) · [Profiles](#profiles) · [Rendering](#rendering)

## Window

```luau
local window = Glass.new({
    Title = "Camp", Name = "CampMenu", KeyCode = Enum.KeyCode.RightShift,
    SearchPlaceholder = "Search", SearchTitle = "Results", EmptySearch = "No results",
    Power = 0.39, Blur = 0.90, Tint = 0.61,
})
local display = window:Tab("Display", "Sun", "Settings")
local audio = window:Tab("Sound", "Audio", "Settings")
local styles = window:Tab("Themes", "Palette", "Settings")
local profiles = window:Tab("Profiles", "Person", "Settings")
```

`Glass.new` requires a client with a local player. It creates a ScreenGui in PlayerGui. The first tab opens automatically. `window:Channel({Title="Display", Icon="Sun", Group="Settings"})` is the table form of `Tab`.

| Options | Defaults and behavior |
| --- | --- |
| `Title`, `Name`, `Icon` | Window caption, ScreenGui name, and header logo. The default logo is `"Mark"`. [Icon reference](icons.md) |
| `Width`, `Height`, `Radius` | 720 × 500, radius 36. The window shrinks to fit the viewport. |
| `Layout`, `SidebarWidth`, `Collapsed` | `"Sidebar"` uses a 196 px sidebar. Set `Collapsed=true` for icons only. `"Compact"` uses horizontal tabs without the sidebar, search or favorites view. Widths under 580 select Compact unless you explicitly set Sidebar. |
| `Position`, `DisplayOrder` | Center point as a UDim2, initially `UDim2.fromScale(0.5, 0.5)`. Screen order starts at 30. |
| `KeyCode`, `Launcher`, `Favorites` | No window key by default. The restore logo and favorites button are enabled. Leave a way to reopen a hidden window. |
| `Color`, `Accent`, `SliderColor` | Color3 values for the panel, active switches and slider tracks. |
| `Power`, `Blur`, `Tint` | Refraction, background blur and tint opacity from 0 to 1. Defaults are 0.39, 0.90 and 0.61. Compact starts at 0.49 tint. |
| `Sounds`, `Volume`, `ReducedMotion` | Sounds on, volume 0.6, reduced motion off. `KeepMotion=true` on a toggle preserves that switch's spring motion. |

- `window:SelectTab(audio)` or `window:SelectTab(2)` selects a tab. `audio:SetIcon("Bell")` changes its icon.
- `window:SetOpen(false)` hides the window. `window:SetCollapsed(true)` folds its sidebar. Read `:IsOpen()` and `:IsCollapsed()` separately.
- `window:SetTitle(text)`, `:SetPosition(udim2)` and `:SetReducedMotion(bool)` apply immediately.
- `display:Section({Title="Advanced", Collapsed=true})` groups later controls until the next section or `display:EndSection()`. A section has `:SetCollapsed(bool)`, `:IsCollapsed()` and `:SetVisible(bool)`.
- `window:Search("sound volume")` matches all words across group, tab, section, title, description and keywords. `window:Reveal(control)` opens the tab, expands its section and scrolls without triggering it.
- Call `window:Destroy()` when finished. It releases the GUI, lenses, input listeners, overlays and render bindings.

## Controls

```luau
local volume = audio:Slider({
    Title = "Volume", Flag = "sound.volume", Min = 0, Max = 100,
    Default = 60, Suffix = "%", Keywords = "loudness",
    Callback = function(n) window:SetVolume(n / 100) end,
})

local enabled = audio:Toggle({
    Title = "Interface sounds", Flag = "sound.enabled", Default = true,
    Favorite = true, Keybind = Enum.KeyCode.F,
    Description = "Play sounds when you use this menu.",
    Callback = function(on)
        window:SetSounds(on)
        volume:SetEnabled(on, "Turn on interface sounds first.")
    end,
})
```

All controls belong to a tab. Titles are for people. A unique `Flag` gives your code and profiles a stable key. `window:GetControl("sound.volume")` and `window.Flags["sound.volume"]` both return the slider.

| Method | Important fields | Value |
| --- | --- | --- |
| `:Toggle` | `Default`, `Color`, `Divider`, `KeepMotion` | boolean |
| `:Slider` | `Min`, `Max`, `Step`, `Suffix`, `Format`, `Compact`, `OnRelease` | number |
| `:Dropdown` | `Options`, `Default` | string |
| `:MultiDropdown` | `Options`, `Default`, `SearchPlaceholder`, `EmptySearch` | string array |
| `:Choices` | `Options`, `Columns`, `Height`, `Draw(button, index, name)` | string |
| `:Input` | `Placeholder`, `Live`, `OnSubmit` | string |
| `:Button` | `Icon`, `Primary`, `Color`, `Callback(control)` | call `:Press()` |
| `:Label` | `Text`, `Size`, `Height`, `Bold` | string |
| `:ColorPicker` | `Default`, `Transparency`, `TransparencyTitle`, `OnRelease` | `{Color, Transparency}` |
| `:Keybind` | `Default`, `Callback(key, control)` | Enum.KeyCode or nil |

**Value changes.** `control:Get()` returns the value. `control:Set(value)` calls `Callback(value, control)` when the value changes. A default doesn't run the callback. `control:Set(value, true)` updates silently, without triggering a callback or scheduling an autosave. `OnRelease` runs when you finish dragging a slider or color picker. An Input commits on focus loss by default. `Live=true` updates during typing, and Enter also calls `OnSubmit`.

**Availability.** Use `:SetDescription(text)` for a note, `:SetVisible(false)` to hide the row, and `:Lock(reason)` or `:SetEnabled(false, reason)` to block user interaction. `:Unlock()` restores the note. Code can still set a locked value. A lock is a UI hint. The server must check game permissions separately.

### Searchable multi-select

```luau
local function filterSounds(items)
    local function has(name) return table.find(items, name) ~= nil end
    window:SetSoundFilter({
        Tap = has("Buttons"), Tick = has("Sliders"),
        On = has("Toggles"), Off = has("Toggles"),
    })
end

local events = audio:Dropdown({
    Title = "Play sounds for", Flag = "sound.events", Multi = true,
    Options = {"Buttons", "Sliders", "Toggles"}, Default = {"Buttons", "Toggles"},
    SearchPlaceholder = "Search events", Placeholder = "None",
    Callback = filterSounds,
})
filterSounds(events:Get())
```

`Multi=true` is shorthand for `:MultiDropdown`. Use distinct option strings. The returned list follows option order and has no duplicates. `events:SetOptions(list)` retains valid selections. `events:SetExpanded(true)` opens the search field. A single-select dropdown also supports `:SetOptions(list)`.

`window:SetSoundFilter(nil)` restores all sound events. Supported names are `Tab`, `Tap`, `On`, `Off`, `Tick`, `Open` and `Close`. Test with `window:PlaySound("Tap")`. The filter, `:SetSounds(bool)` and `:SetVolume(0..1)` only affect this window.

## Favorites and shortcuts

![Pinned controls with their tab paths and editable shortcuts](media/favorites.png)

Select the star in the header, then **편집** (Edit). Select a star to pin or unpin a result. Select its key, then press a replacement. **Esc** cancels capture. **Backspace** clears the binding. A conflict leaves the old key in place.

```luau
display:Keybind({
    Title = "Toggle favorites", Flag = "keys.favorites", Default = Enum.KeyCode.K,
    Callback = function()
        window:SetOpen(true)
        window:ShowFavorites(not window:IsShowingFavorites())
    end,
})
```

- `enabled:SetFavorite(true)`, `enabled:IsFavorite()` and `window:GetFavorites()` manage pins. `Pinnable=false` excludes a control.
- `enabled:SetKeybind(Enum.KeyCode.G)` returns success and a reason on failure. Use `nil` to clear. `enabled:CaptureKey()` starts interactive capture.
- Keys run buttons and toggles directly. Other value controls are brought into view. Input focus, hidden rows, locks and an open dialog suppress normal shortcuts.
- Every key must be unique within the window. Reserve the menu key, Escape and Backspace.

## Notifications and dialogs

```luau
audio:Button({
    Title = "Reset volume", Icon = "Reset", Flag = "sound.reset",
    Callback = function()
        window:Dialog({
            Title = "Reset volume to 60%?", Type = "Warning",
            Confirm = "Reset", Cancel = "Cancel",
            OnConfirm = function()
                local before = volume:Get()
                volume:Set(60)
                window:Notify({
                    Title = "Volume reset", Type = "Success",
                    Action = "Undo", OnAction = function() volume:Set(before) end,
                })
            end,
        })
    end,
})
```

`Notify` displays up to three messages. `Duration` defaults to 3.5 seconds. Zero keeps a notification until dismissed or displaced. Use `:Dismiss()` to close or `:Act()` to invoke the optional action. Both overlays accept `Title`, `Description`, `Icon` and `Type` (`Info`, `Success`, `Warning` or `Error`).

`Dialog` blocks interaction behind it. An open dialog rejects a second one with nil. Use `OnConfirm` and `OnCancel`, or the returned handle's `:Confirm()` and `:Cancel()`. Escape and gamepad B cancel.

## Color and themes

![Live hue, saturation, brightness, transparency, HEX and RGB editing in Studio](media/color-picker.png)

```luau
local blur = display:Slider({
    Title = "Blur", Flag = "glass.blur", Default = 90, Suffix = "%",
    Callback = function(n) window:SetBlur(n / 100) end,
})
window:RegisterTheme("Lake", {
    Color = Color3.fromRGB(20, 54, 85), Tint = 0.68,
    Accent = Color3.fromRGB(68, 210, 150), Blur = 0.8,
})
local editor = styles:ThemeManager({Blur = blur})
editor.Picker:Set({Color = Color3.fromRGB(20, 54, 113), Transparency = 0.39})
```

- To edit something else, create `display:ColorPicker({Title="Light", Flag="light.color", Default=Color3.fromRGB(255,195,86), Transparency=0.2})`. The callback receives a table with `Color` (Color3) and `Transparency` (0 opaque, 1 transparent). Setting only a Color3 preserves the current transparency.
- `ThemeManager` creates the picker and theme controls. Optionally link percentage sliders for `Blur`, `Power` and `Tint`. Tint and transparency add up to 1. The default picker flag is `ui.glassColor`.
- Apply `window:SetTheme("Lake")` or `window:SetTheme("기본")`. The four built-in keys are `기본` (Default), `잉크` (Ink), `빙하` (Glacier) and `솔잎` (Pine). Use these exact names.
- `:GetPalette()` returns `Color`, `Accent`, `SliderColor`, `Tint`, `Power` and `Blur`. `:RegisterTheme(name, spec)` defines a theme. `:SaveTheme(name)` snapshots the current palette. `:GetTheme()`, `:ListThemes()` and `:DeleteTheme(name)` manage it. Only custom themes can be deleted.

## Profiles

Call `InitProfiles` once **after** creating your saved controls and theme editor. Add the profile manager afterwards. Each manager is optional and can be created once per window.

```luau
local ok, reason = window:InitProfiles({
    Namespace = "CampMenu", Default = "Default", AutoSave = true, Delay = 1.2,
    OnError = function(message) window:Notify({Title = message, Type = "Warning"}) end,
})
if not ok then window:Notify({Title = reason, Type = "Warning"}) end
if window:GetProfile() then profiles:ConfigManager() end
```

Give every saved value, button shortcut and favorite a stable `Flag`. Set `Save=false` for transient controls. The profile stores values, keys, pins and the selected theme. Custom themes are shared within a namespace. Use distinct namespaces for menus with different option names.

| Operation | Behavior |
| --- | --- |
| `window:SaveProfile("Night")` | Creates or overwrites a profile and activates it. With no argument, saves the current one. |
| `:LoadProfile(name)`, `:DeleteProfile(name)` | Switches or deletes. The last remaining profile is protected. Check the returned success flag and message. |
| `:GetProfile()`, `:ListProfiles()` | Active name and sorted name list. |
| `:SetAutoSave(true)`, `:IsAutoSave()` | Saves after edits settle. Use explicit save for important changes before leaving. |
| `:ExportConfig()`, `:ApplyConfig(data)` | Read or restore a versioned Lua table using your own storage. |

**Persistence is opt-in.** Without a server companion, `window.ProfileStorage` reads `Memory`. It lasts only in the same module instance on that client. Reloading the module from a URL starts a new instance. The notification example deliberately uses `Remote=false`.

For your own published experience, put [GlassProfiles.server.luau](../extras/GlassProfiles.server.luau) in `ServerScriptService` as a Script. Before calling `InitProfiles`, wait for `game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlassProfiles", 10)` and handle a timeout. Omit `Remote=false`. Check `window.ProfileStorage` afterwards.

- `Studio` keeps the player's settings for the current test only. `DataStore` uses `LiquidGlass_UI_v1` in a published experience. `Offline` means the server read failed and only local session storage is available.
- Names allow 1–24 characters. Each namespace allows 12 profiles and 24 custom themes. The server limits one player to six namespaces and each namespace to 128 KiB.
- Only save personal UI preferences. Keep currency, ownership and permissions in separate server-side systems. Don't save private text fields. No analytics are included.

## Rendering

Use `window:SetPower(n)`, `:SetBlur(n)` and `:SetTint(n)` with values between 0 and 1. A low tint shows more of the world. For white text on bright maps, increase the tint or pick Ink.

`Renderer="Auto"` tries a curved mesh, then solid geometry, then a flat panel. `window.Renderer` reports `Loading`, `Mesh`, `Solid` or `Flat`. To skip the mesh attempt, choose `"Solid"`. Choose `"Flat"` to skip the 3D lens. `TabGlass=false` disables the second lens on the active tab.

The default depth effect can soften other objects very close to the camera. Windows from the same module share the strongest active blur. Existing ScreenGuis are unaffected by the 3D lens. Graphics quality and [mobile Glass support](https://create.roblox.com/docs/reference/engine/enums/Material) affect the result. `BlurMode="Native"` is experimental and requires UIBlur support in your client. Test on the devices you ship to.

## Attach a lens

Place this **separate LocalScript** under a translucent Frame inside a ScreenGui.

```luau
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
local panel = script.Parent
panel.BackgroundTransparency = 0.55
local lens = Glass.attach(panel, {Power = 0.35, Blur = 0.9})
script.Destroying:Connect(function() lens:Destroy() end)
```

`lens:SetPower(n)` and `lens:SetBlur(n)` update the effect. `lens:Destroy()` leaves the original Frame intact. The lens follows position and scale. Attach it to an unrotated outer panel, with its UICorner already in place. Recreate it after large aspect ratio or corner-radius changes. Windows created with `Glass.new` already have a lens.
