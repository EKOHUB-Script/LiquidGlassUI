local Glass = loadstring(game:HttpGet("https://ekoobf.xyz/LiquidGlassUI"))()

-- Liquid Glass UI · 사용 예제
-- 첫 줄은 라이브러리를 불러옵니다. 이 파일 전체를 실행하면 예제 창이 열립니다.
-- 왼쪽 Alt = 창 열기 / 닫기, E = 알림 켜기 / 끄기, N = 미리 보기, K = 즐겨찾기

-- 1. 같은 예제를 다시 실행하면 이전 예제 창만 정리합니다.
local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local GuiName = "LiquidGlassExample"

for _, gui in PlayerGui:GetChildren() do
    if gui.Name == GuiName and gui:GetAttribute("LiquidGlassExample") == true then
        gui:Destroy()
    end
end

-- 2. 창과 탭. Tab의 세 번째 인수는 사이드바에서 탭을 묶는 그룹 이름입니다.
local Window = Glass.new({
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

local Home = Window:Tab("알림 만들기", "Bell", "예제")
local Badge = Window:Tab("워터마크", "Star", "예제")
local Surface = Window:Tab("유리 효과", "Layers", "꾸미기")
local Themes = Window:Tab("테마", "Palette", "꾸미기")
local Settings = Window:Tab("창 설정", "Sliders", "환경 설정")
local Profiles = Window:Tab("프로필", "Person", "환경 설정")

-- 3. 컨트롤은 탭에 추가합니다. Flag는 설정을 저장하고 다시 찾을 때 쓰는 고유 이름입니다.
Home:Section("알림 미리 보기")

local Preview
local Enabled = Home:Toggle({
    Title = "알림 사용",
    Flag = "notice.enabled",
    Default = true,
    Keybind = Enum.KeyCode.E,
    Favorite = true,
    Callback = function(on)
        Preview:SetEnabled(on, "먼저 알림 사용을 켜 주세요.")
    end,
})

local Message = Home:Input({
    Title = "내용",
    Flag = "notice.message",
    Default = "첫 번째 알림입니다.",
    Placeholder = "알림에 표시할 문구",
})

local Kind = Home:Dropdown({
    Title = "유형",
    Flag = "notice.kind",
    Options = {"안내", "성공", "주의", "오류"},
    Default = "성공",
})

local Duration = Home:Slider({
    Title = "표시 시간",
    Flag = "notice.seconds",
    Min = 1,
    Max = 10,
    Step = 1,
    Default = 4,
    Suffix = "초",
})

local Types = {["안내"] = "Info", ["성공"] = "Success", ["주의"] = "Warning", ["오류"] = "Error"}

Preview = Home:Button({
    Title = "알림 띄우기",
    Flag = "notice.preview",
    Primary = true,
    Favorite = true,
    Callback = function()
        -- 자기 프로젝트에서는 이 부분에 버튼으로 실행할 동작을 적습니다.
        Window:Notify({
            Title = Kind:Get(),
            Type = Types[Kind:Get()],
            Description = Message:Get(),
            Duration = Duration:Get(),
        })
    end,
})

Home:Section("단축키")
Home:Keybind({
    Title = "알림 띄우기",
    Flag = "notice.key",
    Default = Enum.KeyCode.N,
    Callback = function()
        Preview:Press()
    end,
})

Home:Label({
    Text = "단축키를 클릭한 다음 원하는 키를 눌러 보세요. Backspace로 해제하고 Esc로 취소할 수 있어요.",
    Height = 58,
})

-- 4. 워터마크는 일반 Roblox TextLabel입니다. 이 부분은 통째로 빼도 됩니다.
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
    if table.find(fields, "버전") then table.insert(parts, "v" .. Glass.Version) end
    if table.find(fields, "날짜") then table.insert(parts, os.date("%m/%d")) end
    if table.find(fields, "시각") then table.insert(parts, os.date("%H:%M:%S")) end
    Mark.Text = table.concat(parts, "   ·   ")
end

Badge:Section("표시할 정보")

local Visible = Badge:Toggle({
    Title = "워터마크 표시",
    Flag = "mark.enabled",
    Default = true,
    Callback = function(on)
        Mark.Visible = on
    end,
})

local Fields = Badge:Dropdown({
    Title = "표시 항목",
    Flag = "mark.fields",
    Multi = true,
    Options = {"버전", "날짜", "시각"},
    Default = {"버전", "시각"},
    Callback = updateMark,
})

local Position = Badge:Choices({
    Title = "위치",
    Flag = "mark.position",
    Options = {"왼쪽", "가운데", "오른쪽"},
    Default = "오른쪽",
    Callback = function(value)
        local x = if value == "왼쪽" then 0 elseif value == "가운데" then 0.5 else 1
        Mark.AnchorPoint = Vector2.new(x, 0)
        Mark.Position = UDim2.new(x, 16 - 32 * x, 0, 12)
    end,
})

local OriginalColor = {Color = Mark.BackgroundColor3, Transparency = Mark.BackgroundTransparency}
local MarkColor = Badge:ColorPicker({
    Title = "배경색과 투명도",
    Flag = "mark.color",
    Default = OriginalColor,
    Callback = function(value)
        Mark.BackgroundColor3 = value.Color
        Mark.BackgroundTransparency = value.Transparency
    end,
})

Badge:Button({
    Title = "워터마크 초기화",
    Flag = "mark.reset",
    Callback = function()
        Window:Dialog({
            Title = "워터마크를 초기화할까요?",
            Description = "표시 항목, 위치와 색상이 처음 설정으로 돌아갑니다.",
            Type = "Warning",
            Confirm = "초기화",
            Cancel = "취소",
            OnConfirm = function()
                Visible:Set(true)
                Fields:Set({"버전", "시각"})
                Position:Set("오른쪽")
                MarkColor:Set(OriginalColor)
            end,
        })
    end,
})

-- GUI를 닫아 제거하면 시계도 함께 멈춥니다.
task.spawn(function()
    while Mark.Parent do
        if Mark.Visible then updateMark(Fields:Get()) end
        task.wait(1)
    end
end)

-- 5. 슬라이더의 0~100 값을 라이브러리의 0~1 범위로 변환합니다.
Surface:Section("유리 표면")

local Power = Surface:Slider({
    Title = "굴절 강도",
    Flag = "glass.power",
    Min = 0, Max = 100, Step = 1, Default = 40, Suffix = "%",
    Callback = function(value)
        Window:SetPower(value / 100)
    end,
})

local Blur = Surface:Slider({
    Title = "배경 흐림",
    Flag = "glass.blur",
    Min = 0, Max = 100, Step = 1, Default = 85, Suffix = "%",
    Callback = function(value)
        Window:SetBlur(value / 100)
    end,
})

local Tint = Surface:Slider({
    Title = "색 농도",
    Flag = "glass.tint",
    Min = 0, Max = 100, Step = 1, Default = 61, Suffix = "%",
    Callback = function(value)
        Window:SetTint(value / 100)
    end,
})

-- 6. 원하는 팔레트를 등록하고 기본 테마 편집기에 슬라이더를 연결합니다.
Window:RegisterTheme("라군", {
    Color = Color3.fromRGB(11, 48, 58),
    Accent = Color3.fromRGB(76, 227, 187),
    SliderColor = Color3.fromRGB(68, 209, 234),
    Power = 0.32,
    Blur = 0.7,
    Tint = 0.75,
})

Themes:Section("색상과 테마")
Themes:ThemeManager({Power = Power, Blur = Blur, Tint = Tint})

-- 7. 창 설정. 다른 키를 쓰려면 Default를 바꾸세요.
Settings:Section("화면")

Settings:Toggle({
    Title = "모션 줄이기",
    Flag = "window.motion",
    Default = false,
    KeepMotion = true,
    Callback = function(on)
        Window:SetReducedMotion(on)
    end,
})

Settings:Button({
    Title = "사이드바 접기 / 펼치기",
    Flag = "window.sidebar",
    Callback = function()
        Window:SetCollapsed(not Window:IsCollapsed())
    end,
})

Settings:Keybind({
    Title = "즐겨찾기 열기 / 닫기",
    Flag = "window.favorites",
    Default = Enum.KeyCode.K,
    Callback = function()
        Window:SetOpen(true)
        Window:ShowFavorites(not Window:IsShowingFavorites())
    end,
})

Settings:Section("소리")

Settings:Toggle({
    Title = "효과음 사용",
    Flag = "sound.enabled",
    Default = true,
    Callback = function(on)
        Window:SetSounds(on)
    end,
})

Settings:Slider({
    Title = "음량",
    Flag = "sound.volume",
    Min = 0, Max = 100, Step = 1, Default = 40, Suffix = "%",
    Callback = function(value)
        Window:SetVolume(value / 100)
    end,
})

Settings:Button({
    Title = "효과음 듣기",
    Flag = "sound.preview",
    Callback = function()
        Window:PlaySound("On")
    end,
})

-- 8. 저장할 컨트롤을 모두 추가한 다음 프로필 관리자를 엽니다.
-- 이 예제의 설정은 같은 플레이 세션 안에서만 유지됩니다.
Profiles:Label({Text = "저장한 프로필은 현재 플레이 세션에서 불러올 수 있어요.", Height = 52})
local ok, reason = Window:InitProfiles({
    Namespace = "LiquidGlassExample",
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
    Description = "왼쪽 Alt로 창을 열고 닫으세요. N을 누르면 알림이 표시됩니다.",
    Type = "Info",
    Duration = 4,
})

-- 다른 코드에서 이 창을 사용하려면 반환값을 받아 Window:GetControl("notice.message")처럼 접근하세요.
return Window
