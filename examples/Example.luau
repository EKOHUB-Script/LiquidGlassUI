local Glass = loadstring(game:HttpGet("https://ekoobf.xyz/LiquidGlassUI"))()

-- Liquid Glass UI · notification builder and live watermark
-- Run the entire example to open the window. The first line only loads the library.
-- Left Alt toggles the window. E toggles notifications, N shows a preview and K opens favorites.

-- 1. Remove only a prior copy of this example.
local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local GuiName = "LiquidGlassExample"

for _, gui in PlayerGui:GetChildren() do
    if gui.Name == GuiName and gui:GetAttribute("LiquidGlassExample") == true then
        gui:Destroy()
    end
end

-- 2. The third argument to Tab groups adjacent entries in the sidebar.
local Window = Glass.new({
    SearchPlaceholder = "Search", SearchTitle = "Results", EmptySearch = "No matching controls",
    Name = GuiName,
    Title = "Liquid Glass",
    Icon = "Layers",
    KeyCode = Enum.KeyCode.LeftAlt,
    Width = 740,
    Height = 510,
    SidebarWidth = 196,
    Power = 0.4,
    Blur = 0.85,
    Tint = 0.61,
    Sounds = true,
    Volume = 0.4,
})
Window.Gui:SetAttribute("LiquidGlassExample", true)

local Home = Window:Tab("Notifications", "Bell", "Example")
local Badge = Window:Tab("Watermark", "Star", "Example")
local Surface = Window:Tab("Glass", "Layers", "Appearance")
local Themes = Window:Tab("Themes", "Palette", "Appearance")
local Settings = Window:Tab("Window", "Sliders", "Preferences")
local Profiles = Window:Tab("Profiles", "Person", "Preferences")

-- 3. Flags identify controls for lookups and saved profiles. Keep each flag unique.
Home:Section("Preview a notification")

local Preview
local Enabled = Home:Toggle({
    Title = "Enable notifications",
    Flag = "notice.enabled",
    Default = true,
    Keybind = Enum.KeyCode.E,
    Favorite = true,
    Callback = function(on)
        Preview:SetEnabled(on, "Turn notifications on first.")
    end,
})

local Message = Home:Input({
    Title = "Message",
    Flag = "notice.message",
    Default = "Your first notification.",
    Placeholder = "Message to show",
})

local Kind = Home:Dropdown({
    Title = "Type",
    Flag = "notice.kind",
    Options = {"Info", "Success", "Warning", "Error"},
    Default = "Success",
})

local Duration = Home:Slider({
    Title = "Duration",
    Flag = "notice.seconds",
    Min = 1,
    Max = 10,
    Step = 1,
    Default = 4,
    Suffix = "s",
})

local Types = {["Info"] = "Info", ["Success"] = "Success", ["Warning"] = "Warning", ["Error"] = "Error"}

Preview = Home:Button({
    Title = "Show notification",
    Flag = "notice.preview",
    Primary = true,
    Favorite = true,
    Callback = function()
        -- Replace this callback with the action your own button should run.
        Window:Notify({
            Title = Kind:Get(),
            Type = Types[Kind:Get()],
            Description = Message:Get(),
            Duration = Duration:Get(),
        })
    end,
})

Home:Section("Shortcuts")
Home:Keybind({
    Title = "Show notification",
    Flag = "notice.key",
    Default = Enum.KeyCode.N,
    Callback = function()
        Preview:Press()
    end,
})

Home:Label({
    Text = "Select a shortcut, then press a key. Backspace clears it and Esc cancels.",
    Height = 58,
})

-- 4. The watermark is a regular Roblox TextLabel. This entire section is optional.
local Mark = Instance.new("TextLabel")
Mark.Name = "ExampleWatermark"
Mark.AnchorPoint = Vector2.new(1, 0)
Mark.Position = UDim2.new(1, -16, 0, 12)
Mark.Size = UDim2.fromOffset(0, 30)
Mark.AutomaticSize = Enum.AutomaticSize.X
Mark.BackgroundColor3 = Color3.fromRGB(22, 35, 57)
Mark.BackgroundTransparency = 0.15
Mark.TextColor3 = Color3.fromRGB(245, 250, 255)
Mark.Font = Enum.Font.GothamMedium
Mark.TextSize = 13
Mark.Text = "Liquid Glass"
Mark.ZIndex = 2
Mark.Parent = Window.Gui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Mark

local Padding = Instance.new("UIPadding")
Padding.PaddingLeft = UDim.new(0, 13)
Padding.PaddingRight = UDim.new(0, 13)
Padding.Parent = Mark

local function updateMark(fields)
    local parts = {"Liquid Glass"}
    if table.find(fields, "Version") then table.insert(parts, "v" .. Glass.Version) end
    if table.find(fields, "Date") then table.insert(parts, os.date("%m/%d")) end
    if table.find(fields, "Time") then table.insert(parts, os.date("%H:%M:%S")) end
    Mark.Text = table.concat(parts, "   ·   ")
end

Badge:Section("Content")

local Visible = Badge:Toggle({
    Title = "Show watermark",
    Flag = "mark.enabled",
    Default = true,
    Callback = function(on)
        Mark.Visible = on
    end,
})

local Fields = Badge:Dropdown({
    Title = "Fields",
    Flag = "mark.fields",
    Multi = true,
    SearchPlaceholder = "Search fields", EmptySearch = "No matching fields", Placeholder = "None",
    Options = {"Version", "Date", "Time"},
    Default = {"Version", "Time"},
    Callback = updateMark,
})

local Position = Badge:Choices({
    Title = "Position",
    Flag = "mark.position",
    Options = {"Left", "Center", "Right"},
    Default = "Right",
    Callback = function(value)
        local x = if value == "Left" then 0 elseif value == "Center" then 0.5 else 1
        Mark.AnchorPoint = Vector2.new(x, 0)
        Mark.Position = UDim2.new(x, 16 - 32 * x, 0, 12)
    end,
})

local OriginalColor = {Color = Mark.BackgroundColor3, Transparency = Mark.BackgroundTransparency}
local MarkColor = Badge:ColorPicker({
    Title = "Background color",
    Flag = "mark.color",
    Default = OriginalColor, TransparencyTitle = "Alpha",
    Callback = function(value)
        Mark.BackgroundColor3 = value.Color
        Mark.BackgroundTransparency = value.Transparency
    end,
})

Badge:Button({
    Title = "Reset watermark",
    Flag = "mark.reset",
    Callback = function()
        Window:Dialog({
            Title = "Reset the watermark?",
            Description = "This restores the original fields, position and color.",
            Type = "Warning",
            Confirm = "Reset",
            Cancel = "Cancel",
            OnConfirm = function()
                Visible:Set(true)
                Fields:Set({"Version", "Time"})
                Position:Set("Right")
                MarkColor:Set(OriginalColor)
            end,
        })
    end,
})

-- Destroying the GUI also stops the clock.
task.spawn(function()
    while Mark.Parent do
        if Mark.Visible then updateMark(Fields:Get()) end
        task.wait(1)
    end
end)

-- 5. Sliders use percentages. The corresponding window methods take values from 0 to 1.
Surface:Section("Surface")

local Power = Surface:Slider({
    Title = "Refraction",
    Flag = "glass.power",
    Min = 0, Max = 100, Step = 1, Default = 40, Suffix = "%",
    Callback = function(value)
        Window:SetPower(value / 100)
    end,
})

local Blur = Surface:Slider({
    Title = "Blur",
    Flag = "glass.blur",
    Min = 0, Max = 100, Step = 1, Default = 85, Suffix = "%",
    Callback = function(value)
        Window:SetBlur(value / 100)
    end,
})

local Tint = Surface:Slider({
    Title = "Tint",
    Flag = "glass.tint",
    Min = 0, Max = 100, Step = 1, Default = 61, Suffix = "%",
    Callback = function(value)
        Window:SetTint(value / 100)
    end,
})

-- 6. Register a palette and keep the three sliders in sync with the theme editor.
Window:RegisterTheme("Lagoon", {
    Color = Color3.fromRGB(11, 48, 58),
    Accent = Color3.fromRGB(76, 227, 187),
    SliderColor = Color3.fromRGB(68, 209, 234),
    Power = 0.32,
    Blur = 0.7,
    Tint = 0.75,
})

Themes:Section("Color and themes")
Themes:ThemeManager({Power = Power, Blur = Blur, Tint = Tint})

-- 7. Set Default to choose a different initial shortcut.
Settings:Section("Display")

Settings:Toggle({
    Title = "Reduce motion",
    Flag = "window.motion",
    Default = false,
    KeepMotion = true,
    Callback = function(on)
        Window:SetReducedMotion(on)
    end,
})

Settings:Button({
    Title = "Toggle sidebar",
    Flag = "window.sidebar",
    Callback = function()
        Window:SetCollapsed(not Window:IsCollapsed())
    end,
})

Settings:Keybind({
    Title = "Toggle favorites",
    Flag = "window.favorites",
    Default = Enum.KeyCode.K,
    Callback = function()
        Window:SetOpen(true)
        Window:ShowFavorites(not Window:IsShowingFavorites())
    end,
})

Settings:Section("Sound")

Settings:Toggle({
    Title = "UI sounds",
    Flag = "sound.enabled",
    Default = true,
    Callback = function(on)
        Window:SetSounds(on)
    end,
})

Settings:Slider({
    Title = "Volume",
    Flag = "sound.volume",
    Min = 0, Max = 100, Step = 1, Default = 40, Suffix = "%",
    Callback = function(value)
        Window:SetVolume(value / 100)
    end,
})

Settings:Button({
    Title = "Play sample",
    Flag = "sound.preview",
    Callback = function()
        Window:PlaySound("On")
    end,
})

-- 8. Register all saved controls before initializing the profile manager.
-- This example stores its settings only for the current session.
Profiles:Label({Text = "Your saved profiles are available during this play session.", Height = 52})
local ok, reason = Window:InitProfiles({
    Namespace = "LiquidGlassExampleEN", Default = "Default",
    Remote = false,
    AutoSave = false,
})

if ok then
    Profiles:ConfigManager()
else
    Profiles:Label({Text = tostring(reason)})
end

Window:SelectTab(Home)
Window:Notify({
    Title = "Liquid Glass",
    Description = "Use Left Alt to toggle the window. Press N to preview a notification.",
    Type = "Info",
    Duration = 4,
})

-- The returned window supports lookups such as Window:GetControl("notice.message").
return Window
