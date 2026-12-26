local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))

-- Example | This part creates the controls. Replace it with your own menu.
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("LiquidGlassQuickStart")
if old and old:GetAttribute("QuickStart") then old:Destroy() end

local window = Glass.new({
    Title = "Liquid Glass",
    SearchPlaceholder = "Search", SearchTitle = "Results", EmptySearch = "No matching controls",
    Name = "LiquidGlassQuickStart",
    KeyCode = Enum.KeyCode.RightShift,
    SidebarWidth = 222, Power = 0.4, Tint = 0.61, Blur = 0.9,
})
window.Gui:SetAttribute("QuickStart", true)
local lens = window:Channel({Title = "Glass", Icon = "Layers", Group = "Display"})
local options = window:Tab("Window", "Panel", "Display")
local appearance = window:Tab("Themes", "Palette", "Display")
local sound = window:Tab("Sounds", "Audio", "Preferences")
local controls = window:Tab("Controls", "Sliders", "Preferences")
local profiles = window:Tab("Profiles", "Person", "Preferences")
lens:Section("Glass effects")
local amount = lens:Slider({
    Title = "Refraction",Flag="glass.power", Compact = true, Default = 40, Suffix = "%",
    Callback = function(x) window:SetPower(x / 100) end,
})
local frost = lens:Slider({
    Title = "Background blur",Flag="glass.blur",Favorite=true, Keywords = "blur frost", Compact = true, Default = 90, Suffix = "%",
    Callback = function(x) window:SetBlur(x / 100) end,
})
local shade = lens:Slider({
    Title = "Tint",Flag="glass.tint", Compact = true, Min = 0, Max = 100, Default = 61, Suffix = "%",
    Callback = function(x) window:SetTint(x / 100) end,
})
local reduce = lens:Toggle({
    Title = "Reduce motion",Flag="glass.motion",Description="Skip transitions between tabs and windows.", KeepMotion = true,
    Callback = function(on) window:SetReducedMotion(on) end,
})
lens:Button({Title = "Reset",Flag="glass.reset", Callback = function()
    reduce:Set(false)
    window:SetTheme("기본")
    window:Notify({Title="Glass effects reset.",Type="Success"})
end})
local themeEditor = appearance:ThemeManager({Power=amount, Blur=frost, Tint=shade})

local anchors = {["Left"] = 0.22, ["Center"] = 0.5, ["Right"] = 0.78}
options:Choices({
    Title = "Window position",Flag="window.position", Options = {"Left", "Center", "Right"}, Default = "Center", Height = 42,
    Callback = function(text) window:SetPosition(UDim2.fromScale(anchors[text], 0.5)) end,
})
options:Input({
    Title = "Window title",Flag="settings.title", Default = "Liquid Glass", Placeholder = "New title",
    Callback = function(text)
        window:SetTitle(if text == "" then "Liquid Glass" else text)
    end,
})
options:Button({Title = "Hide window",Flag="window.hide", Callback = function() window:SetOpen(false) end})
sound:Section("Sound")
local volume
sound:Toggle({Title = "UI sounds",Flag="sound.enabled",Favorite=true,Description="Play sounds when you interact with the window.", Default = true, Divider = false, Callback = function(on)
    window:SetSounds(on)
    volume:SetEnabled(on, "Turn on UI sounds to adjust the volume.")
end})
volume = sound:Slider({Title = "Volume",Flag="sound.volume", Suffix = "%", Default = 60, Callback = function(x)
    window:SetVolume(x / 100)
end})
local categories = {"Tabs", "Buttons", "Toggles", "Sliders", "Window"}
local soundFilter = sound:Dropdown({
    Title = "Play sounds for",Flag="sound.filter", Multi = true, SearchPlaceholder = "Filter events", EmptySearch = "No matches", Placeholder = "None",
    Options = categories, Default = categories,
    Callback = function(items)
        local function has(name) return table.find(items, name) ~= nil end
        window:SetSoundFilter({Tab=has("Tabs"), Tap=has("Buttons"), On=has("Toggles"), Off=has("Toggles"),
            Tick=has("Sliders"), Open=has("Window"), Close=has("Window")})
    end,
})
sound:Button({Title = "Play sample",Flag="sound.test", Callback = function()
    task.delay(0.25, function() window:PlaySound("On") end)
end})
controls:Section({Title = "Tab icons", Collapsed = true})
local iconOptions = table.clone(Glass.GameIcons)
for _, name in {"Sliders", "Home", "Gamepad", "Settings", "Layers", "Camera", "Star", "Heart"} do
    table.insert(iconOptions, name)
end
local iconChoice = controls:Choices({
    Title = "Controls icon",Flag="settings.icon", Options = iconOptions, Default = "Sliders", Columns = 8, Height = 40,
    Keywords = "home sword shield " .. table.concat(iconOptions, " "),
    Draw = function(button, _, name) Glass.icon(button, name, {Size = 22}) end,
    Callback = function(name) controls:SetIcon(name) end,
})
controls:Section("Sidebar")
controls:Button({Title = "Toggle sidebar",Flag="window.fold", Icon = "Panel", Callback = function()
    window:SetCollapsed(not window:IsCollapsed())
end})
controls:Button({Title = "Show background blur",Flag="control.frost", Icon = "Search", Callback = function()
    window:Reveal(frost)
end})
controls:Label({Text = "Press Right Shift to show or hide this window.", Height = 58})
controls:Keybind({Title="Open favorites", Flag="openFavorites", Default=Enum.KeyCode.K,
    Callback=function()
        window:SetOpen(true)
        window:ShowFavorites(not window:IsShowingFavorites())
    end,
})
local ok, reason = window:InitProfiles({Namespace="GlassQuickEN", Default="Default", AutoSave=true,
    OnError=function(message) window:Notify({Title=message,Type="Warning"}) end})
if not ok then window:Notify({Title=reason,Type="Warning"}) end
if window:GetProfile() then profiles:ConfigManager() end
if script then script.Destroying:Connect(function() window:Destroy() end) end
