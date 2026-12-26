-- Run this LocalScript in StarterPlayerScripts with LiquidGlass in ReplicatedStorage.
-- Uses a fresh, client-only profile namespace. No HTTP or server storage is involved.
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
local window = Glass.new({
    Title = "Glass smoke test", Renderer = "Flat", Sounds = false,
    ReducedMotion = true, KeyCode = Enum.KeyCode.RightShift,
})

local function run()
    local page = window:Tab("Display", "Sun")
    local actions = 0
    local toggle = page:Toggle({
        Title = "Lights", Flag = "lights", Default = false, Keybind = Enum.KeyCode.L,
        Description = "Illuminate the camp", Callback = function() actions += 1 end,
    })
    local reset = page:Button({
        Title = "Reset", Flag = "reset", Callback = function() toggle:Set(false) end,
    })
    local areas = page:MultiDropdown({
        Title = "Areas", Flag = "areas", Options = {"Tent", "Path", "Bridge"},
    })
    local tint = page:ColorPicker({
        Title = "Light color", Flag = "tint", Default = Color3.fromRGB(255, 220, 120),
        Transparency = 0.25,
    })

    assert(#Glass.Icons == 64 and #Glass.GameIcons == 32, "Icon registry")
    assert(window:GetControl("lights") == toggle and actions == 0, "Registration")
    toggle:Set(true)
    toggle:Set(true)
    assert(actions == 1, "Duplicate callback")
    reset:Lock("Lighting is fixed")
    reset:Press()
    assert(reset:IsLocked() and toggle:Get(), "Lock")
    reset:Unlock()
    reset:Press()
    assert(not toggle:Get() and actions == 2, "Button")
    assert(not reset:SetKeybind(Enum.KeyCode.L), "Duplicate shortcut")
    assert(reset:SetKeybind(Enum.KeyCode.R), "Unassigned shortcut")
    toggle:SetFavorite(true)
    assert(window:GetFavorites()[1] == toggle, "Favorites")

    areas:Set({"Bridge", "Tent", "Bridge"})
    assert(table.concat(areas:Get(), ",") == "Tent,Bridge", "Selection order")
    areas:SetOptions({"Tent", "Path"})
    assert(table.concat(areas:Get()) == "Tent", "Removed selection")
    tint:Set(Color3.fromRGB(10, 132, 255))
    assert(tint:Get().Transparency == 0.25, "Color update discarded transparency")

    local notice = window:Notify({
        Title = "Restore lighting?", Duration = 0, Action = "Restore",
        OnAction = function() toggle:Set(true) end,
    })
    local dialog = window:Dialog({Title = "Leave?"})
    assert(not notice:Act() and dialog:Cancel(), "Modal input")
    assert(notice:Act() and toggle:Get() and not notice:Act(), "One-shot notification")

    local namespace = "Smoke" .. game:GetService("HttpService"):GenerateGUID(false):sub(1, 8)
    assert(window:InitProfiles({Namespace = namespace, Remote = false, AutoSave = false}))
    assert(window.ProfileStorage == "Memory", "Unexpected storage")
    assert(window:RegisterTheme("Lake", {Tint = 0.7}))
    window:SetTheme("Lake")
    assert(window:SaveProfile("Evening"))
    toggle:Set(false)
    areas:Set({})
    window:SetTheme("기본")
    assert(window:LoadProfile("Evening"))
    assert(toggle:Get() and areas:Get()[1] == "Tent" and window:GetTheme() == "Lake", "Restore")
end

local ok, message = pcall(run)
window:Destroy()
assert(ok, tostring(message))
print("Liquid Glass UI " .. Glass.Version .. " | Smoke test passed")
