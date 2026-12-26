local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))

-- Example | This part creates the controls. Replace it with your own menu.
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("LiquidGlassQuickStart")
if old and old:GetAttribute("QuickStart") then old:Destroy() end

local window = Glass.new({
    Title = "Liquid Glass",
    Name = "LiquidGlassQuickStart",
    KeyCode = Enum.KeyCode.RightShift,
    SidebarWidth = 222, Power = 0.4, Tint = 0.61, Blur = 0.9,
})
window.Gui:SetAttribute("QuickStart", true)
local lens = window:Channel({Title = "유리", Icon = "Layers", Group = "화면"})
local options = window:Tab("창 설정", "Panel", "화면")
local appearance = window:Tab("테마", "Palette", "화면")
local sound = window:Tab("효과음", "Audio", "환경 설정")
local controls = window:Tab("조작", "Sliders", "환경 설정")
local profiles = window:Tab("프로필", "Person", "환경 설정")
lens:Section("유리 효과")
local amount = lens:Slider({
    Title = "굴절 강도",Flag="glass.power", Compact = true, Default = 40, Suffix = "%",
    Callback = function(x) window:SetPower(x / 100) end,
})
local frost = lens:Slider({
    Title = "배경 흐림",Flag="glass.blur",Favorite=true, Keywords = "blur frost", Compact = true, Default = 90, Suffix = "%",
    Callback = function(x) window:SetBlur(x / 100) end,
})
local shade = lens:Slider({
    Title = "유리 농도",Flag="glass.tint", Compact = true, Min = 0, Max = 100, Default = 61, Suffix = "%",
    Callback = function(x) window:SetTint(x / 100) end,
})
local reduce = lens:Toggle({
    Title = "모션 줄이기",Flag="glass.motion",Description="창과 채널이 움직이지 않고 바로 전환됩니다.", KeepMotion = true,
    Callback = function(on) window:SetReducedMotion(on) end,
})
lens:Button({Title = "초기화",Flag="glass.reset", Callback = function()
    reduce:Set(false)
    window:SetTheme("기본")
    window:Notify({Title="유리 효과를 초기화했어요.",Type="Success"})
end})
local themeEditor = appearance:ThemeManager({Power=amount, Blur=frost, Tint=shade})

local anchors = {["왼쪽"] = 0.22, ["가운데"] = 0.5, ["오른쪽"] = 0.78}
options:Choices({
    Title = "창 위치",Flag="window.position", Options = {"왼쪽", "가운데", "오른쪽"}, Default = "가운데", Height = 42,
    Callback = function(text) window:SetPosition(UDim2.fromScale(anchors[text], 0.5)) end,
})
options:Input({
    Title = "창 제목",Flag="settings.title", Default = "Liquid Glass", Placeholder = "새 제목",
    Callback = function(text)
        window:SetTitle(if text == "" then "Liquid Glass" else text)
    end,
})
options:Button({Title = "창 숨기기",Flag="window.hide", Callback = function() window:SetOpen(false) end})
sound:Section("사운드")
local volume
sound:Toggle({Title = "UI 효과음",Flag="sound.enabled",Favorite=true,Description="창과 버튼을 조작할 때 소리를 냅니다.", Default = true, Divider = false, Callback = function(on)
    window:SetSounds(on)
    volume:SetEnabled(on, "UI 효과음을 먼저 켜세요.")
end})
volume = sound:Slider({Title = "볼륨",Flag="sound.volume", Suffix = "%", Default = 60, Callback = function(x)
    window:SetVolume(x / 100)
end})
local categories = {"채널", "버튼", "스위치", "슬라이더", "창"}
local soundFilter = sound:Dropdown({
    Title = "소리를 낼 동작",Flag="sound.filter", Multi = true, Options = categories, Default = categories,
    Callback = function(items)
        local function has(name) return table.find(items, name) ~= nil end
        window:SetSoundFilter({Tab=has("채널"), Tap=has("버튼"), On=has("스위치"), Off=has("스위치"),
            Tick=has("슬라이더"), Open=has("창"), Close=has("창")})
    end,
})
sound:Button({Title = "효과음 듣기",Flag="sound.test", Callback = function()
    task.delay(0.25, function() window:PlaySound("On") end)
end})
controls:Section({Title = "채널 아이콘", Collapsed = true})
local iconOptions = table.clone(Glass.GameIcons)
for _, name in {"Sliders", "Home", "Gamepad", "Settings", "Layers", "Camera", "Star", "Heart"} do
    table.insert(iconOptions, name)
end
local iconChoice = controls:Choices({
    Title = "조작 아이콘",Flag="settings.icon", Options = iconOptions, Default = "Sliders", Columns = 8, Height = 40,
    Keywords = "집 칼 검 방패 " .. table.concat(iconOptions, " "),
    Draw = function(button, _, name) Glass.icon(button, name, {Size = 22}) end,
    Callback = function(name) controls:SetIcon(name) end,
})
controls:Section("사이드바")
controls:Button({Title = "사이드바 접기 / 펼치기",Flag="window.fold", Icon = "Panel", Callback = function()
    window:SetCollapsed(not window:IsCollapsed())
end})
controls:Button({Title = "배경 흐림으로 이동",Flag="control.frost", Icon = "Search", Callback = function()
    window:Reveal(frost)
end})
controls:Label({Text = "오른쪽 Shift 키로 창을 열고 닫을 수 있어요.", Height = 58})
controls:Keybind({Title="즐겨찾기 열기", Flag="openFavorites", Default=Enum.KeyCode.K,
    Callback=function()
        window:SetOpen(true)
        window:ShowFavorites(not window:IsShowingFavorites())
    end,
})
local ok, reason = window:InitProfiles({Namespace="GlassQuick", AutoSave=true,
    OnError=function(message) window:Notify({Title=message,Type="Warning"}) end})
if not ok then window:Notify({Title=reason,Type="Warning"}) end
if window:GetProfile() then profiles:ConfigManager() end
if script then script.Destroying:Connect(function() window:Destroy() end) end
