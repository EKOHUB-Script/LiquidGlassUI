<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/cover.jpg">
  <img src="docs/media/preview.webp" alt="Liquid Glass UI for Roblox. A frosted settings window over a 3D scene, switching tabs and changing tint." width="100%">
</picture>

**[한국어](docs/ko/README.md)** · [Studio demo](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI.rbxlx) · [13-second video](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/tag/v5.2.0) · [API](docs/api.md) · [64 icons](docs/icons.md)

# Liquid Glass UI

A client-side Luau library for Roblox. Drag a panel across a character and the 3D scene bends and softens behind it. The text, icons and controls stay sharp.

**Try it in Studio** — [open the demo place](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI.rbxlx) and press **Play**. Drag the header, lower **Background blur** to zero, then bring it back up. Open **Playground** to try the notification builder, switch languages or browse the icons.

## Load the library

In a client environment that provides both `game:HttpGet` and `loadstring`, this line fetches the current version from `ekoobf.xyz` and returns `Glass`.

```luau
local Glass = loadstring(game:HttpGet("https://ekoobf.xyz/LiquidGlassUI"))()
```

**Roblox Studio** uses a ModuleScript. Import [LiquidGlass.rbxmx](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlass.rbxmx) into `ReplicatedStorage`. In a LocalScript under `StarterPlayer → StarterPlayerScripts`, use this line instead.

```luau
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
```

Both paths return the library. **Append the following code to open a window.**

```luau
local window = Glass.new({ Title = "Display", KeyCode = Enum.KeyCode.RightShift })
local view = window:Tab("Effects", "Sun")

local blur = view:Slider({
    Title = "Blur", Default = 90, Suffix = "%",
    Callback = function(value) window:SetBlur(value / 100) end,
})

view:Button({
    Title = "Reset blur", Icon = "Reset",
    Callback = function()
        blur:Set(90)
        window:Notify({ Title = "Blur reset to 90%", Type = "Success" })
    end,
})
```

The first loader runs remote code. For a fixed version you can review, use the [5.2.0 module](https://github.com/EKOHUB-Script/LiquidGlassUI/blob/v5.2.0/src/LiquidGlass.luau) or the [Studio package](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI-5.2.0.zip). Studio LocalScripts use `require`. Leave [LoadStringEnabled](https://create.roblox.com/docs/reference/engine/classes/ServerScriptService) off.

## Build your menu

| I want to… | Start here |
| --- | --- |
| Run the full notification and watermark example | [Example.luau](examples/Example.luau) · [Korean original](examples/ko/Example.luau) |
| Recreate the settings panel in the video | [Settings.client.luau](examples/Settings.client.luau) · [한국어](examples/ko/Settings.client.luau) |
| Add a toggle, color picker or searchable list | [Controls and callbacks](docs/api.md#controls) |
| Let players pin actions and bind keys | [Favorites and shortcuts](docs/api.md#favorites-and-shortcuts) |
| Save themes and player preferences | [Profiles](docs/api.md#profiles) · [Optional server script](extras/GlassProfiles.server.luau) |
| Put glass behind an existing Frame | [Attach a lens](docs/api.md#attach-a-lens) |

**Right Shift** toggles the settings window. The notification example uses **Left Alt** for the window, **E** for notifications and **N** to preview one. **K** opens favorites in both examples.

<details>
<summary>Rendering, storage and language support</summary>

- Refraction affects the 3D world. Other ScreenGuis stay flat. Roblox [does not support Glass refraction on mobile](https://create.roblox.com/docs/reference/engine/enums/Material). Use `Renderer = "Flat"` for a 2D panel.
- The module includes its logo, icon drawings and built-in sound references. The Studio demo needs no HTTP access. Settings stay in memory until you install and enable [server storage](docs/api.md#profiles).
- Both examples have English and Korean versions. Some built-in manager labels, preset names and system messages in 5.2 are Korean.

</details>

[Build and test locally](docs/build.md) · [Report a bug](https://github.com/EKOHUB-Script/LiquidGlassUI/issues/new?template=bug_report.yml) · [Usage terms](LICENSE)

You can include the unmodified library in your projects and customize your UI through the API. The [usage terms](LICENSE) cover redistribution.
