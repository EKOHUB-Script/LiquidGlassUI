-- This controller only ships in the Studio place. The standalone module never creates a demo.
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
local locale = game:GetService("LocalizationService").RobloxLocaleId
local window, example

local function close()
    if window then window:Destroy() end
    if example then example:Destroy() end
    window, example = nil, nil
end

local function open(language, demo, stay)
    close()
    local ko = language == "ko"
    local function tr(en, kr)
        return if ko then kr else en
    end

    -- Clone the ModuleScript so returning to a demo constructs a fresh window.
    example = script:WaitForChild(language .. demo):Clone()
    local current = require(example)
    window = current
    local page = current:Tab(tr("Playground", "체험실"), "Gamepad", tr("Preferences", "환경 설정"))
    local function change(lang, nextDemo, keepTab)
        task.defer(function()
            if current == window then open(lang, nextDemo, keepTab) end
        end)
    end
    page:Choices({
        Title = tr("Example language", "예제 언어"), Options = {"English", "한국어"},
        Default = tr("English", "한국어"), Height = 32, Pinnable = false,
        Flag = "demo.language", Save = false,
        Callback = function(value)
            change(if value == "한국어" then "ko" else "en", demo, true)
        end,
    })

    local inSettings = demo == "Settings"
    page:Button({
        Title = if inSettings then tr("Try notifications and watermark", "알림과 워터마크 체험하기")
            else tr("Back to glass settings", "유리 설정으로 돌아가기"),
        Icon = if inSettings then "Bell" else "Layers",
        Flag = "demo.switch", Save = false, Pinnable = false,
        Callback = function()
            change(language, if inSettings then "Example" else "Settings", false)
        end,
    })

    local games, general = {}, {}
    for _, name in Glass.Icons do
        table.insert(if table.find(Glass.GameIcons, name) then games else general, name)
    end
    local first, second
    page:Dropdown({
        Title = tr("Icon set", "아이콘 종류"), Options = {"Game", "General"},
        Default = "General", Flag = "demo.set", Save = false, Pinnable = false,
        Callback = function(value)
            first:SetVisible(value == "General")
            second:SetVisible(value == "Game")
            page:SetIcon((if value == "General" then first else second):Get())
        end,
    })
    local function icons(list, default, flag)
        return page:Choices({
            Title = tr("Icon name", "아이콘 이름"), Options = list, Height = 29,
            Default = default, Columns = 8, Flag = flag, Save = false, Pinnable = false,
            Draw = function(button, _, name) Glass.icon(button, name, {Size = 21}) end,
            Callback = function(value) page:SetIcon(value) end,
        })
    end
    first = icons(general, "Gamepad", "demo.general")
    second = icons(games, "House", "demo.game")
    second:SetVisible(false)
    if stay then current:SelectTab(page) end
end

script.Destroying:Connect(close)
open(if locale:sub(1, 2) == "ko" then "ko" else "en", "Settings", false)
