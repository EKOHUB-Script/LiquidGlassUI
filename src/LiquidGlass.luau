-- Liquid Glass UI 5.2.0  |  https://ekoobf.xyz/LiquidGlassUI
--
-- 누구나 이 라이브러리를 수정 없이 자신의 프로젝트에 포함해 사용할 수 있습니다.
-- 공개 API로 창, 스타일, 콘텐츠를 구성할 수 있습니다.
-- 라이브러리 자체를 수정한 버전을 재배포하거나 원본을 자신의 창작물로 주장하지 마세요.
--
-- Anyone may use and include the unmodified library in their projects.
-- Windows, styles and content may be customized through the public API.
-- Do not redistribute modified versions of the library or claim the original as your own.

-- LiquidGlass 5.2 | client UI for Roblox
-- Put the ModuleScript in ReplicatedStorage, then require it in a LocalScript.
-- The optional server companion supplies the same vector logo via GitHub.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")

local Glass = {Version = "5.2.0"}
local Window, Page, Control = {}, {}, {}
Window.__index, Page.__index, Control.__index = Window, Page, Control

local rgb, off, scale = Color3.fromRGB, UDim2.fromOffset, UDim2.fromScale
local V, vec = Vector3.new, Vector2.new
local white, ink = rgb(255,255,255), rgb(15,27,46)
local center = vec(0.5,0.5)
local full = scale(1,1)
local mouse, touch = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch

local function put(class, parent, props)
    local obj = Instance.new(class)
    for k,v in props do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    return put("UICorner", obj, {CornerRadius=UDim.new(0,radius)})
end
local function frame(parent, name, size, pos, color, transparency, radius)
    local f = put("Frame", parent, {Name=name, Size=size, Position=pos or off(0,0),
        BackgroundColor3=color or white, BackgroundTransparency=transparency or 1, BorderSizePixel=0})
    if radius then round(f, radius) end
    return f
end
local function hit(parent, name, size, pos)
    return put("TextButton", parent, {Name=name, Size=size or full, Position=pos or off(0,0),
        AutoButtonColor=false, Text="", BackgroundTransparency=1, BorderSizePixel=0})
end
local function label(parent, name, text, size, pos, fontSize, bold, align)
    return put("TextLabel", parent, {Name=name, Size=size, Position=pos, Text=text or "",
        TextColor3=white, BackgroundTransparency=1, TextSize=(fontSize or 16)+2,
        TextXAlignment=align or Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
        Font=if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium})
end
local function outline(obj, color, thickness, transparency)
    return put("UIStroke",obj,{Thickness=thickness,Color=color,Transparency=transparency,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function shadow(obj, color, blur, y, opacity, inset)
    -- Older renderers can still draw the gradient and rim.
    pcall(function()
        put("UIShadow",obj,{BlurRadius=UDim.new(0,blur),Color=color,Offset=off(0,y),
            Transparency=1-opacity, Inset=inset or false, ShowBehindParent=false})
    end)
end
local function seq(values)
    local keys = {}
    for i,k in values do keys[i] = NumberSequenceKeypoint.new(k[1],k[2]) end
    return NumberSequence.new(keys)
end
local function line(parent,x,y,w,angle,color,thickness)
    local bar = frame(parent,"Line",off(w,thickness or 2),off(x,y),color or white,0,2)
    bar.AnchorPoint, bar.Rotation = center, angle
    return bar
end
local function ring(parent,x,y,d,color,thickness)
    local loop = frame(parent,"Ring",off(d,d),off(x,y),white,1,d/2)
    loop.AnchorPoint = center
    return outline(loop,color or white,thickness or 1.65,0)
end
local function icon(parent, name, pos, color)
    local box = frame(parent,"Icon",off(24,24),pos)
    box.AnchorPoint = center
    local function dash(x,y,w,angle) return line(box,x,y,w,angle,color,1.8) end
    if name=="Minus" then dash(12,12,14,0)
    elseif name=="Arrow" then dash(14,9,8,45) dash(14,15,8,-45)
    elseif name=="Down" then dash(9,12,9,43) dash(15,12,9,-43)
    elseif name=="Check" then dash(8,13,7,45) dash(14,11,12,-47)
    elseif name=="Orbit" then
        ring(box,12,12,18,color,1.8)
        local o=frame(box,"Ring",off(28,9),off(12,12),white,1,10)
        o.AnchorPoint,o.Rotation=center,-32
        outline(o,color,1.65,0)
        frame(box,"Moon",off(5,5),off(17,1),color,0,3)
    elseif name=="Sun" then
        ring(box,12,12,9,color)
        for n=0,7 do
            local a=n*math.pi/4
            line(box,12+math.cos(a)*9,12+math.sin(a)*9,3.6,n*45,color,2.2)
        end
    elseif name=="Camera" then
        local b=frame(box,"Body",off(19,13),off(2,6),white,1,4)
        outline(b,color,1.7,0)
        dash(11.5,4,7,0)
        ring(box,11.5,12.5,6,color,1.6)
    elseif name=="Layers" then
        for _,y in {8,13,18} do
            dash(7.5,y,11,24) dash(16.5,y,11,-24)
        end
        dash(7.5,4,11,-24) dash(16.5,4,11,24)
    end
    return box
end

-- Exact solution of a damped spring over a frame. Retargeting preserves velocity.
-- One per-window driver sleeps each spring when it settles.
local function spring(win, initial, omega, damping, apply, keepMotion)
    local s = {x=initial, v=0, goal=initial, keepMotion=keepMotion==true}
    function s:to(value, instant)
        if instant or (win._reduced and not self.keepMotion) then
            self.x,self.v,self.goal=value,0,value
            win._moving[self]=nil
            apply(value,0)
        elseif self.goal~=value then
            self.goal=value
            win._moving[self]=true
        end
    end
    -- A tap may begin and end during one render interval. Preserve its impulse.
    function s:push(value,velocity)
        self:to(value)
        if self.keepMotion or not win._reduced then
            self.v+=velocity
            win._moving[self]=true
        end
    end
    function s:step(dt)
        local w=omega*math.sqrt(1-damping*damping)
        local k=omega*damping
        local e=math.exp(-k*dt)
        local a,b=math.cos(w*dt),math.sin(w*dt)/w
        local dx=self.x-self.goal
        self.x=self.goal+e*(dx*(a+k*b)+self.v*b)
        self.v=e*(self.v*(a-k*b)-omega*omega*dx*b)
        if math.abs(self.x-self.goal)<0.0005 and math.abs(self.v)<0.005 then
            self.x,self.v=self.goal,0
            win._moving[self]=nil
        end
        apply(self.x,self.v)
    end
    apply(initial,0)
    return s
end
local function press(io) return io.UserInputType==mouse or io.UserInputType==touch end
local function pointer(io) return vec(io.Position.X,io.Position.Y) end
local function released(io, previous)
    return previous and (io==previous or (previous.UserInputType==mouse and io.UserInputType==mouse))
end
local function on(win, signal, callback)
    local c=signal:Connect(callback)
    table.insert(win._events,c)
    return c
end
local function tactile(win, target, amount, hot, effect)
    local u=put("UIScale",target,{Scale=1})
    local bounce=spring(win,1,26,0.61,function(x,v)
        u.Scale=x
        if effect then effect(x,v) end
    end)
    local over=false
    local function reset()
        bounce:to(if over then hot or 1.025 else 1)
    end
    on(win,target.MouseEnter,function() over=true if not win._pressed[target] then reset() end end)
    on(win,target.MouseLeave,function() over=false if not win._pressed[target] then reset() end end)
    on(win,target.InputBegan,function(io)
        if not press(io) then return end
        if io.UserInputType==touch then over=false end
        win._pressed[target]={io,reset}
        bounce:push(amount or 0.94,((amount or 0.94)-1)*22)
    end)
    return bounce
end

-- Symbols use a 24 x 24 drawing space. Numeric paths connect successive x,y pairs.
-- A ring or dot uses its center and diameter. A box uses left, top, width, height, radius.
local symbolShapes = {
    Audio = {
        {3,9, 7,9, 12,5, 12,19, 7,15, 3,15, 3,9},
        {15.5,9, 16.5,12, 15.5,15}, {18.5,6, 20.5,9, 21,12, 20.5,15, 18.5,18},
    },
    Bell = {
        {4,17, 6,13, 6,9, 7.5,5.5, 10,4, 14,4, 16.5,5.5, 18,9, 18,13, 20,17, 4,17},
        {10,20, 12,21, 14,20}, {12,2, 12,4},
    },
    Close = {{6,6, 18,18}, {18,6, 6,18}},
    Cube = {
        {3,7, 12,2, 21,7, 21,17, 12,22, 3,17, 3,7, 12,12, 21,7},
        {12,12, 12,22},
    },
    Expand = {{4,9, 4,4, 9,4}, {15,4, 20,4, 20,9}, {20,15, 20,20, 15,20}, {9,20, 4,20, 4,15}},
    Eye = {
        {2,12, 5,8, 8,6, 12,5, 16,6, 19,8, 22,12, 19,16, 16,18, 12,19, 8,18, 5,16, 2,12},
        {"Ring",12,12,5},
    },
    Gamepad = {
        {7,6, 17,6, 19.5,8, 22,17, 21,19, 19,19, 15,15, 9,15, 5,19, 3,19, 2,17, 4.5,8, 7,6},
        {6,11, 10,11}, {8,9, 8,13}, {"Dot",15,12,2.3}, {"Dot",17.5,9.5,2.3},
    },
    Grid = {
        {"Box",4,4,6,6,2}, {"Box",14,4,6,6,2}, {"Box",4,14,6,6,2}, {"Box",14,14,6,6,2},
    },
    Heart = {
        {12,21, 4,13, 2.5,10, 3,7, 5,5, 8,4, 10,4.5, 12,6.5, 14,4.5, 16,4, 19,5, 21,7, 21.5,10, 20,13, 12,21},
    },
    Home = {
        {3,10, 12,2.5, 21,10, 21,19, 19.5,21, 15,21, 15,14, 9,14, 9,21, 4.5,21, 3,19, 3,10},
    },
    Keyboard = {
        {"Box",3,6,18,12,3}, {"Dot",6,10,2}, {"Dot",10,10,2}, {"Dot",14,10,2}, {"Dot",18,10,2},
        {"Dot",6,14,2}, {9,14, 15,14}, {"Dot",18,14,2},
    },
    Monitor = {{"Box",3,4,18,12,3}, {12,17, 12,20}, {8,20, 16,20}},
    Moon = {
        {10,3, 9,7, 10,11, 13,14, 17,15, 21,14, 19,18, 15,21, 10,21, 6,19, 3,15, 3,10, 5,6, 10,3},
    },
    Palette = {
        {12,21, 8,20, 4,17, 2.5,12, 4,7, 8,4, 12,3, 17,4, 20.5,7, 21.5,11, 20,14, 15,14, 13,16, 14.5,19, 12,21},
        {"Dot",7,12,2.8}, {"Dot",10,8,2.8}, {"Dot",15.5,8.5,2.8},
    },
    Panel = {{"Box",3,4,18,16,3}, {9,5, 9,19}},
    Person = {{"Ring",12,7,7}, {4,21, 4,19, 5,17, 8,15, 16,15, 19,17, 20,19, 20,21}},
    Pin = {{10,3, 21,14}, {11,4, 6,11, 3,12, 12,21, 13,18, 20,13}, {7.5,16.5, 3,21}},
    Reset = {
        {3,4, 3,10, 9,10},
        {3,10, 6,5.5, 10,3.5, 14,3.5, 18,5.5, 20.5,10, 20.5,14, 18,18.5, 14,20.5, 10,20.5, 6,18.5, 4,16},
    },
    Search = {{"Ring",10,10,13}, {15.5,15.5, 21,21}},
    Settings = {
        {"Ring",12,12,13}, {"Ring",12,12,4},
        {12,2, 12,5}, {12,19, 12,22}, {2,12, 5,12}, {19,12, 22,12},
        {5,5, 7,7}, {17,17, 19,19}, {5,19, 7,17}, {17,7, 19,5},
    },
    Sliders = {
        {3,7, 5,7}, {"Ring",8,7,4}, {11,7, 21,7},
        {3,17, 13,17}, {"Ring",16,17,4}, {19,17, 21,17},
    },
    Sparkles = {
        {10,4, 12.5,10.5, 19,13, 12.5,15.5, 10,22, 7.5,15.5, 1,13, 7.5,10.5, 10,4},
        {16,5, 22,5}, {19,2, 19,8},
    },
    Star = {{12,2, 15,8.5, 22,9.5, 17,14.5, 18,21, 12,18, 6,21, 7,14.5, 2,9.5, 9,8.5, 12,2}},
    -- Game symbols
    House = {
        {2,11, 12,2.5, 22,11}, {16,5.8, 16,3, 19.5,3, 19.5,8.8},
        {5,9, 5,21, 19,21, 19,9}, {9.5,21, 9.5,14, 14.5,14, 14.5,21},
    },
    Sword = {
        {7,13, 16.5,3.5, 21.5,2.5, 20.5,7.5, 11,17},
        {5,11, 13,19}, {9,15, 4,20}, {2.5,18.5, 5.5,21.5},
    },
    Shield = {
        {12,2, 16,4.5, 21,6, 20.5,13, 19,16.5, 16,19.5, 12,22,
            8,19.5, 5,16.5, 3.5,13, 3,6, 8,4.5, 12,2}, {12,6.5, 12,17},
    },
    Swords = {
        {14,8, 18.5,3.5, 21.5,2.5, 20.5,6, 16,10.5},
        {9.5,12, 6,15.5}, {12,14.5, 8.5,18},
        {18,15.5, 5.5,3, 2.5,2.5, 3,5.5, 15.5,18},
        {4.5,14, 10,19.5}, {14,19.5, 19.5,14},
        {7,17, 3,21}, {17,17, 21,21},
    },
    Axe = {
        {3,20, 4,21, 17.5,7.5, 16.5,6.5, 3,20},
        {10,3, 15,4, 20,9, 21,14, 17,16, 13.5,11, 8,7, 10,3},
        {16,4.5, 18.5,2, 22,5.5, 19.5,8},
    },
    Bow = {
        {3,4, 9,4, 14.5,6, 18,9.5, 20,15, 20,21},
        {3,4, 6,18, 20,21}, {3,21, 21,3}, {15.5,3, 21,3, 21,8.5},
    },
    Helmet = {
        {3.5,12, 4,8, 6,5, 9,3, 15,3, 18,5, 20,8, 20.5,12,
            19,19.5, 14.5,21.5, 14.5,15, 20.5,12},
        {3.5,12, 5,19.5, 9.5,21.5, 9.5,15, 3.5,12}, {12,3, 12,9},
    },
    Target = {
        {"Ring",11,13,17}, {"Ring",11,13,9}, {"Dot",11,13,2.5},
        {11,13, 19,5}, {16,8, 16,4.5, 19.5,1.5, 19.5,5, 22.5,5, 19.5,8, 16,8},
    },
    Crosshair = {
        {"Ring",12,12,15}, {"Dot",12,12,3},
        {12,1.5, 12,7}, {12,17, 12,22.5}, {1.5,12, 7,12}, {17,12, 22.5,12},
    },
    Wand = {
        {2.5,18.5, 15,6, 18,9, 5.5,21.5, 2.5,18.5}, {11.5,9.5, 14.5,12.5},
        {7,2, 7,8}, {4,5, 10,5}, {19.5,13.5, 19.5,18.5}, {17,16, 22,16},
        {"Dot",20.5,3.5,2.6},
    },
    Flame = {
        {12,22, 8,21, 5,18, 4,14, 6,9, 9,12, 11,8, 10,2, 15,5.5, 19,10,
            20,14, 19,18, 16,21, 12,22}, {9,21, 9,18, 12.5,13.5, 15,18, 15,21},
    },
    Bolt = {{13.5,2, 3.5,14, 11,14, 10,22, 20.5,9.5, 13,9.5, 13.5,2}},
    Potion = {
        {"Box",8,2.5,8,3,1}, {9,6, 9,9, 5,13, 4,16, 5,19, 8,21.5, 16,21.5,
            19,19, 20,16, 19,13, 15,9, 15,6}, {5,14, 9,13, 15,15, 19,14}, {"Dot",10,17,2},
    },
    Skull = {
        {7,17, 3.5,15, 2.5,10, 4,6, 8,3, 12,2.5, 16,3, 20,6, 21.5,10, 20.5,15,
            17,17, 17,21, 7,21, 7,17}, {"Dot",8,11,4.2}, {"Dot",16,11,4.2},
        {10.5,18.5, 10.5,21}, {13.5,18.5, 13.5,21},
    },
    ShieldCheck = {
        {12,2, 16,4.5, 21,6, 20.5,13, 19,16.5, 16,19.5, 12,22,
            8,19.5, 5,16.5, 3.5,13, 3,6, 8,4.5, 12,2}, {8,11.5, 11,14.5, 16.5,9},
    },
    Castle = {
        {2.5,4, 2.5,21, 21.5,21, 21.5,4}, {2.5,7, 7.5,7, 7.5,4},
        {16.5,4, 16.5,7, 21.5,7}, {7.5,7, 7.5,10, 16.5,10, 16.5,7},
        {9.5,21, 9.5,16, 12,14, 14.5,16, 14.5,21}, {12,10, 12,2.5, 14.5,3.5},
    },
    Backpack = {
        {"Box",4.5,6,15,15.5,4}, {8.5,6, 9,3.5, 10.5,2.5, 13.5,2.5, 15,3.5, 15.5,6},
        {"Box",8,13,8,5,1.5}, {9.5,9.5, 14.5,9.5},
    },
    Chest = {
        {3,11, 3,8, 4,6, 6.5,4.5, 17.5,4.5, 20,6, 21,8, 21,19.5, 3,19.5, 3,11},
        {3,11, 10,11}, {14,11, 21,11}, {"Box",10,9.5,4,5,1}, {7,5, 7,10.5}, {17,5, 17,10.5},
    },
    Coin = {{"Ring",12,12,18}, {12,6.5, 16,12, 12,17.5, 8,12, 12,6.5}},
    Gem = {
        {2,9, 6,4, 18,4, 22,9, 12,21, 2,9, 22,9},
        {9,4, 7.5,9, 12,21, 16.5,9, 15,4},
    },
    Crown = {
        {5,16.5, 2,6, 8,10, 12,3, 16,10, 22,6, 19,16.5, 5,16.5}, {6,20.5, 18,20.5},
    },
    Trophy = {
        {6,3, 18,3, 18,9, 16.5,13, 14,15, 10,15, 7.5,13, 6,9, 6,3},
        {6,5.5, 2,5.5, 2.5,9.5, 4.5,11.5, 7,12}, {18,5.5, 22,5.5, 21.5,9.5, 19.5,11.5, 17,12},
        {12,15, 12,21}, {7,21, 17,21},
    },
    Medal = {
        {"Ring",12,15.5,11.5}, {"Dot",12,15.5,3.5},
        {8,11, 3,2.5, 9,2.5, 13.5,10}, {12,7, 15,2.5, 21,2.5, 16,11},
    },
    Shop = {
        {4,12, 4,21, 20,21, 20,12}, {9.5,21, 9.5,15, 14.5,15, 14.5,21},
        {2.5,9, 5,3.5, 19,3.5, 21.5,9, 21,11, 18.5,12, 16,11, 15,9, 14,11, 12,12,
            10,11, 9,9, 8,11, 5.5,12, 3,11, 2.5,9}, {9,9, 10,4}, {15,9, 14,4},
    },
    Gift = {
        {"Box",2.5,8,19,5,1.5}, {4.5,13, 4.5,21, 19.5,21, 19.5,13}, {12,8, 12,21},
        {8,8, 5.5,6, 5.5,4, 7.5,2.5, 10,3.5, 12,8, 14,3.5, 16.5,2.5, 18.5,4, 18.5,6, 16,8},
    },
    Map = {
        {2.5,6, 9,3, 15,6, 21.5,3, 21.5,18, 15,21, 9,18, 2.5,21, 2.5,6},
        {9,3, 9,18}, {15,6, 15,21},
    },
    Compass = {{"Ring",12,12,18}, {16.5,7.5, 14,14, 7.5,16.5, 10,10, 16.5,7.5}},
    Flag = {
        {5,22, 5,3, 9,2.5, 15,4.5, 20,3.5, 20,14, 15,15, 9,13, 5,13.5},
    },
    Users = {
        {"Ring",9,7.5,7}, {2,20, 2.5,17, 4.5,15, 7,14.5, 11,14.5, 13.5,15, 15.5,17, 16,20},
        {16,4.5, 18,5.5, 19,7.5, 18,10, 16,11}, {18,14.5, 20.5,16, 22,19.5},
    },
    Chat = {
        {3,6, 4,4, 6,3, 18,3, 20,4, 21,6, 21,14, 20,16, 18,17, 10,17, 4,21, 4,16, 3,14, 3,6},
        {"Dot",8,10,2.2}, {"Dot",12,10,2.2}, {"Dot",16,10,2.2},
    },
    Key = {
        {"Ring",16,8,10.5}, {"Dot",17,7,2.4},
        {12,12, 3,21}, {5,19, 7.5,21.5}, {8.5,15.5, 11,18},
    },
    Lock = {{"Box",4.5,10,15,11,2.5}, {7.5,10, 7.5,7, 8.5,4, 10.5,2.5, 13.5,2.5, 15.5,4, 16.5,7, 16.5,10},
        {"Dot",12,14.5,3}, {12,15, 12,17.5}},
    -- End game symbols
}

Glass.Icons = {"Arrow", "Camera", "Check", "ChevronRight", "Down", "Layers", "Minus", "Orbit", "Sun"}
Glass.GameIcons = {
    "House","Sword","Shield","Swords","Axe","Bow","Helmet","Target",
    "Crosshair","Wand","Flame","Bolt","Potion","Skull","ShieldCheck","Castle",
    "Backpack","Chest","Coin","Gem","Crown","Trophy","Medal","Shop",
    "Gift","Map","Compass","Flag","Users","Chat","Key","Lock",
}
for name in symbolShapes do table.insert(Glass.Icons,name) end
table.sort(Glass.Icons)
local symbolNames = {}
for _,name in Glass.Icons do symbolNames[string.lower(name)] = name end
-- Aliases share a drawing and do not inflate the public icon list.
for alias,name in {
    ["집"]="House",["칼"]="Sword",["방패"]="Shield",["쌍검"]="Swords",
    ["도끼"]="Axe",["활"]="Bow",["투구"]="Helmet",["과녁"]="Target",
    ["조준점"]="Crosshair",["마법봉"]="Wand",["불꽃"]="Flame",["번개"]="Bolt",
    ["물약"]="Potion",["해골"]="Skull",["방패체크"]="ShieldCheck",["성"]="Castle",
    ["배낭"]="Backpack",["보물상자"]="Chest",["동전"]="Coin",["보석"]="Gem",
    ["왕관"]="Crown",["트로피"]="Trophy",["메달"]="Medal",["상점"]="Shop",
    ["선물"]="Gift",["지도"]="Map",["나침반"]="Compass",["깃발"]="Flag",
    ["친구"]="Users",["채팅"]="Chat",["열쇠"]="Key",["자물쇠"]="Lock",
    ["홈"]="Home",["검"]="Sword",["가방"]="Backpack",["코인"]="Coin",["방어"]="Shield",
    ["조준선"]="Crosshair",["포션"]="Potion",["헬멧"]="Helmet",["파티"]="Users",
} do symbolNames[alias]=name end

local function symbol(parent, name, pos, color, size)
    pos, color = pos or scale(0.5,0.5), color or white
    local asset
    if type(name)=="number" and name>0 and name%1==0 then
        asset = string.format("%.0f",name)
    elseif type(name)=="string" then
        asset = name:match("^rbxassetid://(%d+)$") or name:match("^(%d+)$")
    end
    local key = symbolNames[string.lower(tostring(name))] or "Grid"
    local shape = symbolShapes[key]
    local box
    if not asset and not shape then
        box = icon(parent,if key=="ChevronRight" then "Arrow" else key,pos,color)
    else
        box = frame(parent,"Icon",off(24,24),pos)
        box.AnchorPoint = center
        if asset then
            put("ImageLabel",box,{
                Name="Asset", Size=full, BackgroundTransparency=1, ScaleType=Enum.ScaleType.Fit,
                Image="rbxassetid://"..asset, ImageColor3=color,
            })
        else
            for _,p in shape do
                if p[1]=="Ring" then
                    ring(box,p[2],p[3],p[4],color,1.8)
                elseif p[1]=="Box" then
                    local rect = frame(box,"Box",off(p[4],p[5]),off(p[2],p[3]),white,1,p[6])
                    outline(rect,color,1.8,0)
                elseif p[1]=="Dot" then
                    local d = p[4]/24
                    local dot = frame(box,"Dot",scale(d,d),scale(p[2]/24,p[3]/24),color,0,2)
                    dot.AnchorPoint = center
                else
                    for i=1,#p-2,2 do
                        local x,y,u,v = p[i],p[i+1],p[i+2],p[i+3]
                        local dx,dy = u-x,v-y
                        -- Extend by one cap at each end. Scale units retain subpixel coordinates.
                        local w = math.sqrt(dx*dx+dy*dy)+1.8
                        local bar = frame(box,"Line",scale(w/24,1.8/24),scale((x+u)/48,(y+v)/48),color,0,2)
                        bar.AnchorPoint,bar.Rotation = center,math.deg(math.atan2(dy,dx))
                    end
                end
            end
        end
    end
    box:SetAttribute("IconName",if asset then "rbxassetid://"..asset else key)
    put("UIScale",box,{Scale=(size or 22)/24})
    return box
end

function Glass.icon(parent, name, opts)
    opts = opts or {}
    return symbol(parent,name,opts.Position,opts.Color,opts.Size)
end

-- Build an unparented optic. The caller owns both the part and its live mesh.
local function makeOptic(W,H,R,mode)
    if mode=="Flat" then return nil,"Flat" end
    if mode~=nil and mode~="Auto" and mode~="Solid" then return nil,"Unknown optical mode" end
    local small=math.min(W,H)
    if small<2 then return nil,"Lens must be at least two pixels across" end
    R=math.clamp(R,1,small/2)
    local V=Vector3.new
    local function prepare(p)
        p.Name="Lens"
        p.Anchored=true
        p.CanCollide=false
        p.CanQuery,p.CanTouch,p.CastShadow=false,false,false
        p.Material=Enum.Material.Glass
        p.Color=Color3.new(1,1,1)
        p.Reflectance=0
    end
    local meshError
    if mode~="Solid" then
        local mesh,part
        local ok,result=pcall(function()
            local assets=game:GetService("AssetService")
            mesh=assert(assets:CreateEditableMesh(),"EditableMesh unavailable")
            local depth=math.min(25,small*0.12)
            local bevel=math.min(43,R*0.72,small*0.25)
            local a,b=W/2-R,H/2-R
            local function vertex(x,y,f,rim)
                local u,v=x/(W/2),y/(H/2)
                -- Keep the entire outline in the z=0 plane, even on a circle.
                local z=depth*f*(2-f)*(0.48+0.52*(1-u*u)*(1-v*v))
                local qx,qy=u+0.105+0.045*v,v-0.075+0.045*u
                local slope=1.50/(1+3.10*(qx*qx+0.81*qy*qy))
                local t=math.min(1,f*1.30)
                local fade=t*t*(3-2*t)
                local normal=(rim+V(qx,0.81*qy,0)*(slope*fade)).Unit
                return {mesh:AddVertex(V(x,y,z)/100),mesh:AddNormal(normal)}
            end
            local function tri(x,y,z)
                local id=mesh:AddTriangle(x[1],y[1],z[1])
                mesh:SetFaceNormals(id,{x[2],y[2],z[2]})
            end
            local last={}
            local function loop(f,degrees,scale)
                local ring={}
                local r=R-f*bevel
                local pitch=math.rad(degrees)
                local s,c=math.sin(pitch),math.cos(pitch)
                local function add(x,y,nx,ny)
                    ring[#ring+1]=vertex(x*scale,y*scale,f,V(nx*s,ny*s,c))
                end
                for q=0,3 do
                    local sx=if q==0 or q==3 then 1 else -1
                    local sy=if q<2 then 1 else -1
                    -- Half-open arcs. The straight span owns its first point
                    -- and disappears completely on the round ends of a pill.
                    for j=0,7 do
                        local theta=(q+j/8)*math.pi/2
                        local nx,ny=math.cos(theta),math.sin(theta)
                        add(sx*a+nx*r,sy*b+ny*r,nx,ny)
                    end
                    local horizontal=q%2==0
                    local half=if horizontal then a else b
                    local count=math.min(14,math.ceil(half/10))
                    for j=0,count-1 do
                        local t=1-2*j/count
                        if horizontal then add(sx*a*t,sy*(b+r),0,sy)
                        else add(sx*(a+r),sy*b*t,sx,0) end
                    end
                end
                for i=1,#last do
                    local j=i%#last+1
                    tri(last[i],last[j],ring[j])
                    tri(last[i],ring[j],ring[i])
                end
                last=ring
            end
            -- At most 88 samples on each of 11 rings, 1,848 triangles.
            for _,profile in {{0,72},{0.10,57},{0.27,38},{0.50,20},{0.74,8},{1,0}} do
                loop(profile[1],profile[2],1)
            end
            for j=5,1,-1 do loop(1,0,j/6) end
            local center=vertex(0,0,1,V(0,0,1))
            for i=1,#last do tri(last[i],last[i%#last+1],center) end
            part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{
                CollisionFidelity=Enum.CollisionFidelity.Box,
                RenderFidelity=Enum.RenderFidelity.Precise,
            })
            prepare(part)
            return {part=part,mesh=mesh,kind="Mesh",size=V(W,H,depth),offset=depth/2}
        end)
        if ok then return result end
        if part then part:Destroy() end
        if mesh then mesh:Destroy() end
        meshError=tostring(result)
    end

    local scratch={}
    local function primitive(shape,size,cf)
        local p=Instance.new("Part")
        table.insert(scratch,p)
        p.Anchored=true
        p.Shape,p.Size,p.CFrame=shape,size,cf
        p.Material=Enum.Material.Glass
        return p
    end
    local function single(results)
        for _,p in results do table.insert(scratch,p) end
        assert(#results==1,"Expected one glass solid")
        return results[1]
    end
    local ok,result=pcall(function()
        local geometry=game:GetService("GeometryService")
        local opt={SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Box,
            RenderFidelity=Enum.RenderFidelity.Precise}
        local w,h,r=W/100,H/100,R/100
        local u,v=w/2-r,h/2-r
        local shift=math.min(w,h)*0.04
        local reach=math.sqrt((u+shift)^2+(v+shift*0.7)^2)+r
        local radius=math.max(w,h)*1.08
        -- Match the box to the sagitta of the dome. Leave a small margin
        -- behind the farthest corner and above the peak to prevent clipping.
        local sag=radius-math.sqrt(radius*radius-reach*reach)
        local thickness=sag+0.14*reach
        local block,cylinder=Enum.PartType.Block,Enum.PartType.Cylinder
        local axial=CFrame.Angles(0,math.pi/2,0)
        local slab
        if u==0 and v==0 then
            -- Clip the cylinder with a camera-aligned box to retain XYZ axes.
            local box=primitive(block,V(w+r,h+r,thickness),CFrame.identity)
            local disc=primitive(cylinder,V(thickness*2,w,h),axial)
            slab=single(geometry:IntersectAsync(box,{disc},opt))
        else
            local pieces={}
            if u>0 then table.insert(pieces,primitive(block,V(2*u,h,thickness),CFrame.identity)) end
            if v>0 then table.insert(pieces,primitive(block,V(w,2*v,thickness),CFrame.identity)) end
            local base=table.remove(pieces,1)
            local xs=if u==0 then {0} else {-u,u}
            local ys=if v==0 then {0} else {-v,v}
            for _,x in xs do
                for _,y in ys do
                    table.insert(pieces,primitive(cylinder,V(thickness,2*r,2*r),CFrame.new(x,y,0)*axial))
                end
            end
            slab=single(geometry:UnionAsync(base,pieces,opt))
        end
        local sphere=primitive(Enum.PartType.Ball,V(1,1,1)*(2*radius),
            CFrame.new(-shift,shift*0.7,sag/2-radius))
        local cap=single(geometry:IntersectAsync(slab,{sphere},opt))
        prepare(cap)
        return {part=cap,kind="Solid",size=cap.Size*100,offset=0}
    end)
    for _,p in scratch do
        if not ok or p~=result.part then p:Destroy() end
    end
    if ok then return result end
    if meshError then return nil,meshError.." / "..tostring(result) end
    return nil,tostring(result)
end

-- The curved glass writes near depth. Keep the rest of the 3D scene in focus.
-- A single local post effect is shared by all visible lenses in this module.
local depthUsers={}
local depthEffect
local function requestDepth(owner,amount)
    local cam=workspace.CurrentCamera
    local level=if amount>0 and cam then amount else nil
    if depthUsers[owner]==level and (not level or (depthEffect and depthEffect.Parent==cam)) then return end
    depthUsers[owner]=level
    local strongest=0
    for _,v in depthUsers do strongest=math.max(strongest,v) end
    if not cam or strongest==0 then
        if depthEffect then depthEffect:Destroy() depthEffect=nil end
        return
    end
    if not depthEffect or depthEffect.Parent~=cam then
        if depthEffect then depthEffect:Destroy() end
        depthEffect=put("DepthOfFieldEffect",cam,{
            Name="LiquidGlassFrost",FocusDistance=500,InFocusRadius=498,
            FarIntensity=0,NearIntensity=strongest,Enabled=true,
        })
    else
        depthEffect.NearIntensity=strongest
    end
end

-- Some Studio versions accept UIBlur without drawing it. Use it only on request.
local function setupBlur(owner,face,cfg)
    owner._blur=math.clamp(cfg.Blur or 0.9,0,1)
    owner.BlurMode="Depth"
    if cfg.BlurMode~="Native" then return end
    local blur
    local ok=pcall(function()
        if face:FindFirstChildOfClass("UIBlur") then return end
        blur=Instance.new("UIBlur")
        blur.Name="LiquidGlassFrost"
        blur.Strength=Enum.UIBlurStrength.Heavy
        blur.Enabled=owner._blur>0
        blur.Transparency=1-owner._blur
        blur.Parent=face
    end)
    if ok and blur then
        owner._nativeBlur=blur
        owner.BlurMode="Native"
    elseif blur then blur:Destroy() end
end
function Window:SetBlur(amount)
    self._blur=math.clamp(amount,0,1)
    local blur=self._nativeBlur
    if blur then
        blur.Transparency=1-self._blur
        blur.Enabled=self._blur>0
    end
end
local function clearBlur(owner)
    requestDepth(owner,0)
    if owner._nativeBlur then owner._nativeBlur:Destroy() owner._nativeBlur=nil end
end

-- The main glass and the moving tab each own one reusable lens.
-- Derive size from the current UI after all animation and layout changes.
local function bindOptics(owner, root, screen, w, h, radius, mode)
    local optical
    owner.Renderer = "Loading"
    task.defer(function()
        if owner._dead then return end
        local ok,result,why=pcall(makeOptic,w,h,radius,mode)
        if owner._dead then
            if ok and result then
                result.part:Destroy()
                if result.mesh then result.mesh:Destroy() end
            end
            return
        end
        if ok and result then
            optical=result
            if owner._front then optical.part.Name="SelectionLens" end
            owner.Renderer=result.kind
        else
            owner.Renderer="Flat"
            if mode~="Flat" then warn("[LiquidGlass] 3D lens unavailable",if ok then why else result) end
        end
        if not owner._front and not optical and not owner._nativeBlur then owner.BlurMode="Off" end
        if not owner._attached then root:SetAttribute("Renderer",owner.Renderer) end
    end)
    owner._disposeLens=function()
        if optical then
            optical.part:Destroy()
            if optical.mesh then optical.mesh:Destroy() end
            optical=nil
        end
    end
    owner._project=function()
        if not optical then return end
        local part=optical.part
        local cam=workspace.CurrentCamera
        local sz=root.AbsoluteSize
        local frost=if owner.BlurMode=="Depth" then owner._blur else 0
        if not cam or not screen.Enabled or not screen.Parent or not root.Visible or owner._hidden
            or (owner._power<=0 and frost<=0)
            or sz.X<1 or sz.Y<1 or cam.ViewportSize.Y<2 then
            if part.Parent then part.Parent=nil end
            if not owner._front then requestDepth(owner,0) end
            return
        end
        local cf=cam:GetRenderCFrame()
        local depth=if owner._overlay then math.max(0.625,math.abs(cam.NearPlaneZ)+0.14)
            elseif owner._front then math.max(0.525,math.abs(cam.NearPlaneZ)+0.08)
            else math.max(0.75,math.abs(cam.NearPlaneZ)+0.2)
        local function plane(x,y)
            local v=cf:VectorToObjectSpace(cam:ScreenPointToRay(x,y).Direction)
            return v*(-depth/v.Z)
        end
        local c=root.AbsolutePosition+sz/2
        local p=plane(c.X,c.Y)
        local k=(plane(c.X+sz.X,c.Y).X-p.X)/w
        local ky=k*sz.Y*w/(sz.X*h)
        local size=optical.size*V(k,ky,math.min(k,ky))
        if (part.Size-size).Magnitude>0.00001 then part.Size=size end
        part.CFrame=cf*CFrame.new(p+V(0,0,optical.offset*math.min(k,ky)))
        -- At zero refraction retain an almost invisible depth mask for independent blur.
        local alpha=if owner._power<=0 then 0.99999994 else 0.985-owner._power*0.69
        if math.abs(part.Transparency-alpha)>0.0001 then part.Transparency=alpha end
        if part.Parent~=workspace then part.Parent=workspace end
        if not owner._front then requestDepth(owner,frost) end
    end
end

-- Build at the settled pill dimensions, never at an in-between spring size.
-- Give each glass surface a distinct camera depth to prevent z fighting.
local function projectTab(win)
    local count=#win._tabs
    if count==0 or win._mode=="Flat" or not win._useTabGlass then return end
    local lens=win._tabLens
    local width=if win._sidebar then (if win._collapsed then 44 else win._rail-28) else (win.Width-48)/count
    local height=if win._sidebar then 38 else 36
    if not lens or lens._width~=width then
        if lens then
            lens._dead=true
            lens._disposeLens()
        end
        lens={_front=true,_width=width,_power=0}
        win._tabLens=lens
        bindOptics(lens,win._selection,win.Gui,width,height,math.min(height/2,width*0.5),win._mode)
    end
    lens._power=math.min(0.36,win._power*0.40)
    lens._hidden=not win.Root.Visible or not win._bar.Visible
    if win._sidebar then
        -- A 3D part cannot be clipped by a ScrollingFrame.
        local y=win._selection.AbsolutePosition.Y-win._bar.AbsolutePosition.Y
        lens._hidden=lens._hidden or y < -0.5 or y+win._selection.AbsoluteSize.Y>win._bar.AbsoluteSize.Y+0.5
    end
    lens._project()
end

local function glassFace(win, root, radius)
    local face=frame(root,"Glass",full,off(0,0),win._color,1-win._tint,radius)
    shadow(face,rgb(3,13,34),34,15,0.42)
    -- Let the glass silhouette form the edge. Pointer motion only turns the wash.
    local gloss=frame(face,"Light",full,off(0,0),white,0.91,radius)
    local wash=put("UIGradient",gloss,{Rotation=68,Transparency=seq({
        {0,0},{0.29,0.76},{0.58,1},{0.84,0.94},{1,0.50}})})
    win._face=face
    win._light=spring(win,68,10,0.86,function(x) wash.Rotation=x end)
end

local function reposition(win)
    local s=win.Gui.AbsoluteSize
    if s.X<2 or s.Y<2 then return end
    local size=math.max(0.04,math.min(1,(s.X-24)/win.Width,(s.Y-36)/win.Height))
    win._scale=size
    win._zoom.Scale=size*math.max(0.01,win._entrance.x)*win._squeeze.x
    local pad=vec(win.Width*size/2+10,win.Height*size/2+12)
    local pt=win._position
    local function clamp(x,a,b) return math.clamp(x,a,math.max(a,b)) end
    local x=clamp(pt.X.Scale*s.X+pt.X.Offset,pad.X,s.X-pad.X)
    local y=clamp(pt.Y.Scale*s.Y+pt.Y.Offset,pad.Y,s.Y-pad.Y)
    win._x:to(x,true)
    win._y:to(y,true)
end

function Window:SetPower(value)
    self._power=math.clamp(value,0,1)
end
function Window:SetTitle(value)
    self.Root.Header.Title.Text=tostring(value)
end
function Window:SetTint(value)
    self._tint=math.clamp(value,0,1)
    self._face.BackgroundTransparency=1-self._tint
    if self._themeUI then
        local picker=self._themeUI.Picker
        local v=picker:Get()
        if v.Color~=self._color or math.abs(v.Transparency-(1-self._tint))>0.00001 then
            picker:Set({Color=self._color,Transparency=1-self._tint},true)
        end
    end
end

-- A lens with no window chrome. The host keeps its appearance and lifetime.
-- Keep the host axis-aligned. Derive the rounded profile at its first valid size.
local Lens={SetPower=Window.SetPower,SetBlur=Window.SetBlur}
Lens.__index=Lens
function Lens:Destroy()
    if self._dead then return end
    self._dead=true
    clearBlur(self)
    Run:UnbindFromRenderStep(self._binding)
    for _,conn in self._events do conn:Disconnect() end
    table.clear(self._events)
    if self._disposeLens then self._disposeLens() end
end
function Lens:_step()
    if self._dead then return end
    local obj=self.Root
    if not obj:IsDescendantOf(self.Gui) then self:Destroy() return end
    local size=obj.AbsoluteSize
    if not self._project then
        if size.X<2 or size.Y<2 then return end
        local corner=obj:FindFirstChildOfClass("UICorner")
        local r=self._radius
        if not r and corner then
            local udim=corner.CornerRadius
            r=udim.Scale*math.min(size.X,size.Y)+udim.Offset
        end
        bindOptics(self,obj,self.Gui,size.X,size.Y,r or 1,self._mode)
    end
    self._hidden=math.abs(obj.AbsoluteRotation)>0.01
    local node=obj.Parent
    while node and node~=self.Gui do
        if node:IsA("GuiObject") and not node.Visible then
            self._hidden=true
            break
        end
        node=node.Parent
    end
    self._project()
end
function Glass.attach(obj,options)
    assert(Run:IsClient() and obj:IsA("GuiObject"),"attach expects a GuiObject on the client")
    local gui=obj:FindFirstAncestorWhichIsA("ScreenGui")
    assert(gui,"Parent the target to a ScreenGui before calling attach")
    local cfg=options or {}
    local lens=setmetatable({Root=obj,Gui=gui,Renderer="Loading",_attached=true,_events={},
        _radius=cfg.Radius,_mode=cfg.Renderer or "Auto",_power=math.clamp(cfg.Power or 0.39,0,1),
        _binding="GlassLens_"..Http:GenerateGUID(false)},Lens)
    setupBlur(lens,obj,cfg)
    on(lens,obj.Destroying,function() lens:Destroy() end)
    Run:BindToRenderStep(lens._binding,Enum.RenderPriority.Camera.Value+9,function() lens:_step() end)
    lens:_step()
    return lens
end
function Window:SetReducedMotion(enabled)
    self._reduced=enabled==true
    if self._reduced then
        -- The preference switch can finish its own press and travel in both directions.
        for s in table.clone(self._moving) do
            if not s.keepMotion then s:to(s.goal,true) end
        end
    end
end
function Window:SetPosition(pos)
    self._position=pos
    reposition(self)
end
function Window:IsOpen() return self._open end
function Window:SetOpen(open)
    if self._dead or self._open==open then return end
    self._open=open
    self:_cue(if open then "Open" else "Close")
    if not open then
        self:_cancelCapture()
        if self._modal then self._modal:Cancel() end
        if self._search then self:_leaveResults() end
        self:_release()
        local focus=Input:GetFocusedTextBox()
        if focus and focus:IsDescendantOf(self.Root) then focus:ReleaseFocus(false) end
    end
    self.Root.Visible=true
    self._launcher.Visible=not open and self._showLauncher
    self._entrance:to(if open then 1 else 0)
end
function Window:Destroy()
    if self._dead then return end
    self:_cancelCapture()
    self:_closeProfiles()
    self:_clearOverlays()
    self._dead=true
    clearBlur(self)
    Run:UnbindFromRenderStep(self._binding)
    for _,event in self._events do event:Disconnect() end
    table.clear(self._events)
    table.clear(self._moving)
    table.clear(self._pressed)
    self._drag=nil
    if self._tabLens then
        self._tabLens._dead=true
        self._tabLens._disposeLens()
        self._tabLens=nil
    end
    if self._logoImage then self._logoImage:Destroy() self._logoImage=nil end
    self._disposeLens()
    if not self._external then self.Gui:Destroy() end
end

function Window:_release(io)
    local d=self._drag
    if d and (not io or released(io,d.input)) then
        self._drag=nil
        d.finish()
    end
    for target,entry in self._pressed do
        if not io or released(io,entry[1]) then
            self._pressed[target]=nil
            entry[2]()
        end
    end
end
function Window:_input(handle, key)
    on(self,handle.InputBegan,function(io)
        if not press(io) or self._drag or self._modal then return end
        local start=pointer(io)
        local anchor=vec(self._x.x,self._y.x)
        self._squeeze:to(0.973)
        self._drag={input=io,move=function(pt)
            local p=anchor+pt-start
            local pad=vec(self.Width,self.Height)*self._scale/2+vec(9,10)
            local max=self.Gui.AbsoluteSize-pad
            local x=math.clamp(p.X,pad.X,math.max(pad.X,max.X))
            local y=math.clamp(p.Y,pad.Y,math.max(pad.Y,max.Y))
            self._position=scale(x/math.max(1,self.Gui.AbsoluteSize.X),y/math.max(1,self.Gui.AbsoluteSize.Y))
            self._x:to(x)
            self._y:to(y)
        end,finish=function() self._squeeze:to(1) end}
    end)
    on(self,Input.InputChanged,function(io)
        if not self._open then return end
        local move=io.UserInputType==Enum.UserInputType.MouseMovement
        local d=self._drag
        if d and (io==d.input or (move and d.input.UserInputType==mouse)) then d.move(pointer(io)) end
        if move or io.UserInputType==touch then
            local delta=pointer(io)-self.Root.AbsolutePosition-self.Root.AbsoluteSize/2
            self._light:to(68+math.clamp((delta.X-delta.Y)*0.04,-18,18))
        end
    end)
    on(self,Input.InputEnded,function(io) self:_release(io) end)
    on(self,Input.WindowFocusReleased,function() self:_release() self:_cancelCapture() end)
    on(self,Input.InputBegan,function(io,processed)
        if io.UserInputType==Enum.UserInputType.Keyboard then self:_handleKey(io.KeyCode,processed) end
    end)
end

-- The same four white polygons are in the GitHub SVG and embedded for offline play.
-- Parse coordinates only. No linked resources, scripts, XML execution or HTML renderer.
local function installMark(win,title,restore)
    local fallback=[=[<svg xmlns="http://www.w3.org/2000/svg" viewBox="195 46 864 1154" fill="#fff">
  <polygon points="627,46 936,767 874,875 627,288 380,875 318,767"/>
  <polygon points="627,330 691,566 718,568 755,674 690,680 627,1200 564,680 499,674 536,568 563,566"/>
  <polygon points="195,605 380,568 343,653"/>
  <polygon points="1059,605 874,568 911,653"/>
</svg>]=]
    local store=game:GetService("ReplicatedStorage")
    local key="LiquidGlassMarkSVG"
    local header=frame(title,"Mark",off(24,32),off(24,31))
    local launcher=frame(restore,"Mark",off(24,32),scale(0.5,0.5))
    header.AnchorPoint,launcher.AnchorPoint=center,center
    local hosts={header,launcher}
    local function readMark(svg)
        if type(svg)~="string" or #svg>2048 then return end
        local polygons={}
        for coords in svg:gmatch('<polygon points="([%d, ]+)"/>') do
            if #polygons>=4 then return end
            local points={}
            for sx,sy in coords:gmatch("(%d+),(%d+)") do
                local x,y=tonumber(sx),tonumber(sy)
                if not x or not y or x<195 or x>1059 or y<46 or y>1200 or #points>=20 then return end
                table.insert(points,vec((x-195)/864,(y-46)/1154))
            end
            if #points<3 then return end
            table.insert(polygons,points)
        end
        if #polygons==4 then return polygons end
    end
    -- Intersect a normalized scan line with every outline, including the inner cutouts.
    local function spans(polygons,y,paint)
        for _,points in polygons do
            local xs={}
            local a=points[#points]
            for _,b in points do
                if (a.Y>y)~=(b.Y>y) then
                    table.insert(xs,a.X+(y-a.Y)*(b.X-a.X)/(b.Y-a.Y))
                end
                a=b
            end
            table.sort(xs)
            for i=1,#xs-1,2 do paint(xs[i],xs[i+1]) end
        end
    end
    local function texture(polygons)
        local width,height=96,128
        local pixels=buffer.create(width*height*4)
        local coverage=table.create(width,0)
        for y=0,height-1 do
            local function add(a,b)
                local left,right=a*width,b*width
                for x=math.max(0,math.floor(left)),math.min(width-1,math.ceil(right)-1) do
                    coverage[x+1]+=math.min(x+1,right)-math.max(x,left)
                end
            end
            for sample=1,4 do spans(polygons,(y+(sample-0.5)/4)/height,add) end
            for x=0,width-1 do
                local alpha=math.clamp(math.round(coverage[x+1]*255/4),0,255)
                buffer.writeu32(pixels,4*(y*width+x),0xFFFFFF+alpha*0x1000000)
                coverage[x+1]=0
            end
        end
        local img=assert(game:GetService("AssetService"):CreateEditableImage({Size=vec(width,height)}))
        win._logoImage=img
        img:WritePixelsBuffer(Vector2.zero,img.Size,pixels)
        local content=Content.fromObject(img)
        for _,host in hosts do
            put("ImageLabel",host,{Name="WhiteMark",BackgroundTransparency=1,Size=full,
                ImageContent=content,BorderSizePixel=0,Active=false})
        end
    end
    local function rows(polygons)
        -- No Mesh/Image API access. Use the same silhouette, with transparent gaps.
        for y=0,31 do
            spans(polygons,(y+0.5)/32,function(a,b)
                local first=math.clamp(math.round(a*24),0,23)
                local last=math.clamp(math.round(b*24),first+1,24)
                local width=(b-a)*24
                for _,host in hosts do
                    frame(host,"Ink",off(last-first,1),off(first,y),white,1-math.min(1,width))
                end
            end)
        end
    end
    local function clear()
        for _,host in hosts do host:ClearAllChildren() end
        if win._logoImage then win._logoImage:Destroy() win._logoImage=nil end
    end
    local current
    local function update()
        if win._dead then return end
        local data=store:GetAttribute(key)
        local polygons=readMark(data)
        win.LogoSource=if polygons then "GitHub" else "Embedded"
        if not polygons then data=fallback polygons=readMark(fallback) end
        win.Root:SetAttribute("LogoSource",win.LogoSource)
        if current==data then return end
        current=data
        clear()
        if not pcall(texture,polygons) then
            clear()
            rows(polygons)
        end
    end
    on(win,store:GetAttributeChangedSignal(key),update)
    update()
end

-- Existing local Roblox effects. Optional SoundPack is the asset ID of GlassEffects.wav.
-- Playback uses bounded Sound instances. A drag never queues a backlog of events.
local cueData={
    -- File region (seconds), stock speed, stock gain
    Tap   ={0.00,0.20,2.04,0.34},
    Tab   ={0.50,0.72,1.82,0.43},
    On    ={1.00,1.34,2.38,0.44},
    Off   ={1.50,1.76,1.28,0.40},
    Tick  ={2.00,2.09,3.10,0.115},
    Open  ={2.50,3.32,1.70,0.38},
    Close ={3.50,4.19,1.44,0.33},
}
-- Keep the public volume range and the relative mix. Only this window gets the boost.
local function applyVolume(win)
    local gain=if win._muted then 0 else win._volume*2
    local function setLevel(sound,level)
        sound.Volume=gain*level
        if gain==0 then sound:Stop() end
    end
    for name,entry in win._effects do
        setLevel(entry.stock,cueData[name][4])
        if entry.clip then setLevel(entry.clip,0.52) end
    end
    setLevel(win._air,0.38)
end
local function setupSound(win,cfg)
    local folder=put("Folder",win.Gui,{Name="Effects"})
    win._volume=math.clamp(cfg.Volume or 0.6,0,1)
    win._muted=cfg.Sounds==false
    win._ticked=-math.huge
    win._effects={}
    local bank=cfg.SoundPack or game:GetService("ReplicatedStorage"):GetAttribute("LiquidGlassSoundPack")
    if bank and tonumber(bank) and tonumber(bank)>0 then bank="rbxassetid://"..tostring(bank) end
    local useBank=type(bank)=="string" and bank:match("^rbxassetid://%d+$")
    local function sound(name,id)
        return put("Sound",folder,{Name=name,SoundId=id,Looped=false,Volume=0})
    end
    local queue={}
    for name,d in cueData do
        local stock=sound(name,"rbxasset://sounds/volume_slider.ogg")
        stock.PlaybackSpeed=d[3]
        local entry={stock=stock}
        win._effects[name]=entry
        table.insert(queue,stock)
        if useBank then
            local original=sound(name.."Clip",bank)
            original.PlaybackRegionsEnabled=true
            original.PlaybackRegion=NumberRange.new(d[1],d[2])
            entry.clip=original
            table.insert(queue,original)
        end
    end
    local air=sound("Swish","rbxasset://sounds/action_get_up.mp3")
    win._air=air
    table.insert(queue,air)
    applyVolume(win)
    task.defer(function()
        if win._dead then return end
        pcall(function() game:GetService("ContentProvider"):PreloadAsync(queue) end)
    end)
end

function Window:SetVolume(value)
    if self._dead then return end
    self._volume=math.clamp(value,0,1)
    applyVolume(self)
end
function Window:SetSounds(enabled)
    if self._dead then return end
    self._muted=not enabled
    applyVolume(self)
end
function Window:SetSoundFilter(allowed)
    self._allowedSounds=if allowed then table.clone(allowed) else nil
end
function Window:_cue(name)
    if self._dead or self._muted or self._volume<=0 then return end
    if self._allowedSounds and not self._allowedSounds[name] then return end
    if name=="Tick" then
        local now=os.clock()
        if now-self._ticked<0.048 then return end
        self._ticked=now
    end
    local e=self._effects[name]
    local d=cueData[name]
    local clip=e.clip and e.clip.IsLoaded and e.clip.TimeLength>=4.19
    local s=if clip then e.clip else e.stock
    if name=="Open" or name=="Close" then
        local opposite=self._effects[if name=="Open" then "Close" else "Open"]
        opposite.stock:Stop()
        if opposite.clip then opposite.clip:Stop() end
        local air=self._air
        air:Stop()
        if not clip then
            air.PlaybackSpeed=if name=="Open" then 1.05 else 1.46
            air:Play()
        end
    end
    s:Stop()
    s.TimePosition=if clip then d[1] else 0
    s:Play()
end

-- The sidebar and the content each scroll independently. Only the current page draws.
local function scrolling(parent,name,size,pos)
    return put("ScrollingFrame",parent,{Name=name,Size=size,Position=pos or off(0,0),
        BackgroundTransparency=1,ScrollingDirection=Enum.ScrollingDirection.Y,BorderSizePixel=0,
        ScrollBarThickness=3,ScrollBarImageTransparency=0.54,ScrollBarImageColor3=white,
        CanvasSize=off(0,0),ClipsDescendants=true,ElasticBehavior=Enum.ElasticBehavior.WhenScrollable})
end

local function bringIntoView(list,y,height,pad)
    -- CanvasPosition is in screen pixels, including the current UIScale.
    local factor=list.AbsoluteSize.Y/math.max(1,list.Size.Y.Offset)
    if list.Size.Y.Scale==1 then factor=list.AbsoluteSize.Y/math.max(1,list.Parent.Size.Y.Offset) end
    if factor<=0 then return end
    local top=math.max(0,(y-pad)*factor)
    local bottom=(y+height+pad)*factor-list.AbsoluteWindowSize.Y
    local current=list.CanvasPosition.Y
    local goal=math.clamp(current,math.min(top,math.max(0,bottom)),top)
    list.CanvasPosition=vec(0,math.clamp(goal,0,math.max(0,list.AbsoluteCanvasSize.Y-list.AbsoluteWindowSize.Y)))
end

local function searchTerms(query)
    local words={}
    for word in string.lower(query):gmatch("%S+") do table.insert(words,word) end
    return words
end

function Window:Search(query)
    local words=searchTerms(query or "")
    local found={}
    if #words==0 then return found end
    for _,page in self._tabs do
        for _,c in page._rows do
            if c._hidden or c._sectionHeader or (c._section and c._section._hidden) then continue end
            local title=if c.Kind=="Label" then tostring(c:Get()) else c.Title
            if title=="" then continue end
            local haystack=string.lower(table.concat({page.Group,page.Title,
                if c._section then c._section.Title else "",title,c._keywords,c.Description}," "))
            local matches=true
            for _,word in words do
                if not haystack:find(word,1,true) then matches=false break end
            end
            if matches then table.insert(found,c) end
        end
    end
    return found
end

function Window:Reveal(c)
    if not c or not c._page or c._win~=self or c._hidden or self._dead
        or (c._section and c._section._hidden) then return false end
    local page=c._page
    if c._section then c._section:SetCollapsed(false) end
    self:SelectTab(page)
    local function reveal()
        if self._dead or self.Selected~=page or not c.Root.Visible then return end
        bringIntoView(page.Root,c.Root.Position.Y.Offset,c._height,10)
    end
    reveal()
    task.defer(reveal)
    if not c._flash then
        round(c.Root,12)
        c._flash=spring(self,0,6,0.9,function(x)
            c.Root.BackgroundTransparency=1-math.clamp(x,0,1)*0.22
        end)
    end
    c._flash:to(1,true)
    if self._reduced then
        task.delay(0.45,function() if not self._dead then c._flash:to(0,true) end end)
    else
        c._flash:to(0)
    end
    return true
end

local function resultButton(win,index)
    local w=win._pageWidth
    local b=frame(win._results,"Result"..index,off(w,54),off(16,6+(index-1)*58))
    local jump=hit(b,"Open",off(w-128,54))
    b.BackgroundColor3,b.BackgroundTransparency=white,0.93
    round(b,15)
    local name=label(b,"Title","",off(w-88,24),off(48,5),15,true)
    local path=label(b,"Path","",off(w-88,19),off(48,28),12,false)
    path.TextTransparency=0.25
    local star=hit(b,"Pin",off(40,44),off(w-42,5))
    local emptyStar=symbol(star,"Star",nil,white,20)
    local pinnedStar=symbol(star,"Star",nil,rgb(255,215,108),21)
    local bind=hit(b,"Shortcut",off(80,38),off(w-126,8))
    local keyboard=symbol(bind,"Keyboard",nil,white,19)
    local key=label(bind,"Key","",full,off(0,0),13,true,Enum.TextXAlignment.Center)
    key.BackgroundColor3,key.BackgroundTransparency=ink,0.68
    round(key,10)
    local entry={button=b}
    on(win,star.Activated,function()
        local c=entry.control
        win:_cue(if c._favorite then "Off" else "On")
        c:SetFavorite(not c._favorite)
    end)
    on(win,bind.Activated,function() entry.control:CaptureKey() end)
    function entry:updateKey()
        local c=self.control
        local capture=win._capture==c
        key.Visible=capture or c.Keybind~=nil
        keyboard.Visible=not key.Visible
        key.Text=if capture then "키 입력" elseif c.Keybind then c.Keybind.Name else ""
    end
    on(win,b.MouseEnter,function() b.BackgroundTransparency=0.82 end)
    on(win,b.MouseLeave,function() b.BackgroundTransparency=0.93 end)
    on(win,jump.Activated,function()
        win:_cue("Tab")
        win:Reveal(entry.control)
    end)
    function entry:set(c,position)
        self.control,self.position=c,position
        b.Position=off(16,6+(position-1)*58)
        local page=c._page
        if self.glyph~=page.Icon then
            if self.icon then self.icon:Destroy() end
            self.icon=symbol(b,page.Icon,off(24,27),white,21)
            self.glyph=page.Icon
        end
        name.Text=if c.Kind=="Label" then tostring(c:Get()) else c.Title
        star.Visible,bind.Visible=c._canPin,c._canPin and not c._locked
        jump.Size=off(if c._canPin then w-128 else w,54)
        pinnedStar.Visible,emptyStar.Visible=c._favorite,not c._favorite
        local available=w-(if c._canPin then 182 else 65)
        name.Size,path.Size=off(available,24),off(available,19)
        self:updateKey()
        path.Text=page.Title..(if c._section then "   /   "..c._section.Title else "")
        b.BackgroundTransparency=0.93
        b.Visible=true
    end
    return entry
end

-- Reuse a viewport of rows even if a shared word matches hundreds of controls.
local function paintMatches(win)
    if win._dead then return end
    local list=win._results
    local h=list.Size.Y.Offset
    local unit=if list.AbsoluteSize.Y>0 then list.AbsoluteSize.Y/h else 1
    local first=math.max(1,math.floor(list.CanvasPosition.Y/(58*unit)))
    if win._firstMatch==first then return end
    win._firstMatch=first
    local count=math.min(#win._matches-first+1,math.ceil(h/58)+3)
    for i=1,count do
        local entry=win._pool[i] or resultButton(win,i)
        win._pool[i]=entry
        entry:set(win._matches[first+i-1],first+i-1)
    end
    for i=math.max(1,count+1),#win._pool do win._pool[i].button.Visible=false end
end

function Window:_refreshResults(keepScroll)
    if not self._search then return end
    local text=self._query or ""
    local fav=self._favoritesOnly
    local active=fav or text:find("%S")~=nil
    self._clear.Visible=text~=""
    self._pages.Visible=not active
    self._results.Visible=active
    self._heading.Text=if fav then "즐겨찾기" elseif active then self._searchTitle else (if self.Selected then self.Selected.Title else "")
    self._starButton.BackgroundTransparency=if fav then 0.80 else 1
    self._starButton.Visible=self._allowFav
    self._manage.Visible=fav
    self._editText.Text=if self._favEdit then "완료" else "편집"
    self._results.Size=if fav then off(self._body-32,self.Height-130) else self._pages.Size
    self._results.Position=if fav then self._pages.Position+off(0,38) else self._pages.Position
    local matches={}
    if fav then
        local filter
        if text:find("%S") then
            filter={}
            for _,c in self:Search(text) do filter[c]=true end
        end
        for _,page in self._tabs do
            for _,c in page._rows do
                if c._canPin and (self._favEdit or c._favorite) and not c._hidden
                    and not (c._section and c._section._hidden) and (not filter or filter[c]) then
                    table.insert(matches,c)
                end
            end
        end
    elseif active then matches=self:Search(text) end
    self._matches=matches
    self._empty.Visible=active and #matches==0
    self._empty.Text=if fav and text=="" and not self._favEdit then "편집을 눌러 자주 쓰는 기능을 골라 보세요." else self._emptyMessage
    if not keepScroll then self._results.CanvasPosition=vec(0,0) end
    self._results.CanvasSize=off(0,#matches*58+10)
    self._firstMatch=nil
    paintMatches(self)
end
function Window:_filter(text)
    if not self._search then return end
    if self._search.Text~=text then self._search.Text=text end
    if self._query==text then return end
    self:_cancelCapture()
    self._query=text
    self:_refreshResults()
end
function Window:_leaveResults()
    self:_cancelCapture()
    self._favoritesOnly,self._favEdit=false,false
    self._query=nil
    self:_filter("")
end
function Window:IsShowingFavorites() return self._favoritesOnly==true end
function Window:ShowFavorites(open)
    if not self._allowFav then return false end
    self:_leaveResults()
    if open~=false then
        self._favoritesOnly=true
        self._favEdit=#self:GetFavorites()==0
        self:_refreshResults()
    end
    return true
end

local function setupSearch(win,cfg)
    local w=win._body
    local root=win.Root
    local width=math.min(198,math.floor(w*0.41))
    local x=w-76-width
    win._allowFav=cfg.Favorites~=false
    win._heading=label(root,"ChannelTitle","",off(x-(if win._allowFav then 78 else 40),46),UDim2.new(1,32-w,0,15),24,true)
    local star=hit(root,"Favorites",off(36,36),UDim2.new(1,-104-width,0,38))
    star.BackgroundColor3=white
    star.AnchorPoint,star.Visible=center,win._allowFav
    round(star,18)
    symbol(star,"Star",nil,white,21)
    win._starButton=star
    tactile(win,star,0.86,1.04)
    on(win,star.Activated,function()
        win:_cue("Tab")
        win:ShowFavorites(not win._favoritesOnly)
    end)
    local guide=frame(root,"FavoritesBar",off(w-64,36),UDim2.new(1,32-w,0,72))
    guide.Visible=false
    win._manage=guide
    win._guideText=label(guide,"Hint","",off(w-123,36),off(0,0),12,false)
    win._guideText.TextWrapped=true
    win._guideText.TextTransparency=0.16
    local edit=hit(guide,"Edit",off(54,36),off(w-118,0))
    win._editText=label(edit,"Caption","편집",full,off(0,0),14,true,Enum.TextXAlignment.Right)
    on(win,edit.Activated,function()
        win:_cancelCapture()
        win._favEdit=not win._favEdit
        win:_refreshResults()
    end)
    local well=frame(root,"Search",off(width,36),UDim2.new(1,-76-width,0,20),ink,0.65,18)
    local rim=outline(well,white,1,0.82)
    symbol(well,"Search",off(20,18),white,18)
    local box=put("TextBox",well,{Name="Query",Position=off(37,0),Size=off(width-68,36),
        Text="",TextColor3=white,TextSize=16,Font=Enum.Font.BuilderSansMedium,
        TextXAlignment=Enum.TextXAlignment.Left,PlaceholderText=cfg.SearchPlaceholder or "기능 검색",
        PlaceholderColor3=rgb(211,222,235),BackgroundTransparency=1,ClipsDescendants=true,
        ClearTextOnFocus=false,MultiLine=false})
    local clear=hit(well,"Clear",off(30,32),off(width-17,18))
    clear.AnchorPoint,clear.Visible=center,false
    symbol(clear,"Close",nil,white,15)
    tactile(win,clear,0.85,1.12)
    local list=scrolling(root,"Matches",win._pages.Size,win._pages.Position)
    list.Visible=false
    local empty=label(list,"Empty",cfg.EmptySearch or "검색 결과가 없어요",off(w-32,60),off(0,44),16,false,Enum.TextXAlignment.Center)
    win._emptyMessage=empty.Text
    empty.TextTransparency=0.21
    win._search,win._clear,win._empty,win._results=box,clear,empty,list
    win._query,win._pool,win._matches="",{},{}
    win._searchTitle=cfg.SearchTitle or "검색 결과"
    on(win,list:GetPropertyChangedSignal("CanvasPosition"),function() paintMatches(win) end)
    on(win,list:GetPropertyChangedSignal("AbsoluteSize"),function()
        if list.Visible then paintMatches(win) end
    end)
    on(win,box:GetPropertyChangedSignal("Text"),function() win:_filter(box.Text) end)
    on(win,box.Focused,function() win:_cancelCapture() rim.Transparency=0.35 end)
    on(win,box.FocusLost,function(enter,input)
        rim.Transparency=0.82
        if enter and win._matches[1] then
            win:_cue("Tab")
            win:Reveal(win._matches[1])
        elseif input and input.KeyCode==Enum.KeyCode.Escape then
            win:_filter("")
        end
    end)
    on(win,clear.Activated,function() win:_filter("") end)
end

function Window:IsCollapsed() return self._collapsed==true end
function Window:SetCollapsed(value)
    if not self._sidebar or self._dead then return end
    self._manualRail=true
    self._collapsed=value==true
    self._fold:to(if self._collapsed then 72 else self._rail)
end

local function navLayout(win,width)
    local narrow=width<win._rail-18
    local y=3
    for index,group in win._groups do
        if index>1 then y+=if narrow then 13 else 9 end
        if group.caption then
            local heading=group.caption
            heading.Visible=not narrow
            heading.Position=off(27,y)
            if not narrow then y+=30 end
        end
        for _,page in group.pages do
            local button=page._button
            page._cy=y+21
            button.Size=off(width-28,38)
            button.Position=off(width/2,page._cy)
            page._name.Visible=not narrow
            page._icon.Position=off(if narrow then (width-28)/2 else 23,19)
            y+=42
        end
    end
    win._bar.CanvasSize=off(0,y+4)
end

local function chooseChannel(win,page,instant)
    win._hint.Visible=false
    win._heading.Text=page.Title
    win._pill:to(page._cy,instant)
    bringIntoView(win._bar,page._cy-19,38,3)
    for _,other in win._tabs do
        other._name.TextTransparency=if other==page then 0 else 0.12
        other._name.Font=if other==page then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium
    end
end

local function addChannel(win,page)
    local name=page.Group
    local group=win._groupNames[name]
    if not group then
        group={pages={}}
        if name~="" then
            group.caption=label(win._bar,"Group",name,off(win._rail-45,30),off(0,0),12,true)
            group.caption.TextTransparency=0.32
        end
        win._groupNames[name]=group
        table.insert(win._groups,group)
    end
    table.insert(group.pages,page)
    local button=hit(win._bar,"Tab"..page._index,off(1,38))
    button.AnchorPoint=center
    round(button,19)
    button.BackgroundColor3=white
    page._button=button
    page._icon=symbol(button,page.Icon,off(23,19),white,21)
    page._name=label(button,"Caption",page.Title,UDim2.new(1,-57,1,0),off(44,0),16,false)
    page._name.TextTransparency=0.12
    local hover=spring(win,0,24,0.81,function(x)
        button.BackgroundTransparency=1-math.clamp(x,0,1)*0.085
    end)
    on(win,button.MouseEnter,function()
        hover:to(1)
        if not win._collapsed and page._name.TextFits then return end
        local hint=win._hint
        hint.Text=page.Title
        local unit=win.Root.AbsoluteSize.Y/win.Height
        local top=(button.AbsolutePosition.Y-win.Root.AbsolutePosition.Y)/math.max(0.01,unit)
        hint.Position=off(win._bar.Size.X.Offset+2,top+2)
        hint.Visible=true
    end)
    on(win,button.MouseLeave,function()
        hover:to(0)
        if win._hint.Text==page.Title then win._hint.Visible=false end
    end)
    tactile(win,button,0.94,1.015)
    navLayout(win,win._bar.Size.X.Offset)
end

local function setupSidebar(win,cfg,title,pill)
    local root,rail,body,h=win.Root,win._rail,win._body,win.Height
    win._groups,win._groupNames={},{}
    win._pageWidth=body-64
    local seam=frame(root,"Divider",off(1,h-48),off(rail,24),white,0.78)
    put("UIGradient",seam,{Rotation=90,Transparency=seq({{0,1},{0.09,0},{0.9,0},{1,1}})})
    local toggle=hit(root,"ToggleSidebar",off(34,34),off(rail-29,38))
    toggle.AnchorPoint=center
    symbol(toggle,"Panel",nil,white,20)
    tactile(win,toggle,0.83,1.10)
    on(win,toggle.Activated,function()
        win:_cue("Tab")
        win:SetCollapsed(not win:IsCollapsed())
    end)
    local footer
    if cfg.KeyCode and h>=458 then
        footer=hit(root,"Shortcut",off(rail-36,34),off(18,h-50))
        symbol(footer,"Keyboard",off(18,17),white,20)
        local text=label(footer,"Key",cfg.KeyCode.Name,off(rail-74,32),off(37,1),13,false)
        text.TextTransparency=0.19
        on(win,footer.Activated,function() win:SetOpen(false) end)
    end
    local bar=scrolling(root,"Channels",off(rail,h-68-(if footer then 54 else 18)),off(0,68))
    win._bar=bar
    local hint=label(root,"ChannelHint","",off(0,34),off(0,0),14,true)
    hint.AutomaticSize=Enum.AutomaticSize.X
    hint.Visible,hint.ZIndex=false,10
    hint.BackgroundColor3,hint.BackgroundTransparency=ink,0.13
    put("UIPadding",hint,{PaddingLeft=UDim.new(0,13),PaddingRight=UDim.new(0,13)})
    put("UISizeConstraint",hint,{MaxSize=vec(body-24,34)})
    round(hint,13)
    win._hint=hint
    on(win,bar:GetPropertyChangedSignal("CanvasPosition"),function() hint.Visible=false end)
    pill.Parent=bar
    pill.Visible=false
    local function movePill(y,v)
        local width=bar.Size.X.Offset
        local stretch=math.min(0.27,math.abs(v)*0.00015)
        pill.Size=off((width-28)*(1-stretch*0.18),38*(1+stretch))
        pill.Position=off(width/2,y)
        pill.Visible=#win._tabs>0
    end
    win._pill=spring(win,0,22,0.73,movePill)
    win._pages=frame(root,"Pages",off(body-32,h-92),UDim2.new(1,16-body,0,72))
    win._pages.ClipsDescendants=true
    setupSearch(win,cfg)
    local function resize(x)
        local width=math.clamp(math.round(x),72,rail)
        local slim=width<rail-18
        win.Width=body+width
        root.Size=off(win.Width,h)
        title.Size=off(win.Width-win.Root.Search.Size.X.Offset-142,62)
        hint.Visible=false
        bar.Size=off(width,bar.Size.Y.Offset)
        seam.Position=off(width,24)
        toggle.Position=off(if slim then width/2 else width-29,38)
        title.Title.Visible=not slim
        local mark=title:FindFirstChild("Mark") or title:FindFirstChild("Icon")
        if mark then mark.Visible=not slim end
        if footer then footer.Visible=not slim end
        navLayout(win,width)
        if win.Selected then
            win._pill:to(win.Selected._cy,true)
            if width==72 or width==rail then bringIntoView(bar,win.Selected._cy-19,38,3) end
        end
        if win._entrance then reposition(win) end
    end
    win._fold=spring(win,if win._collapsed then 72 else rail,22,0.78,resize)
end

function Window:_step(dt)
    if self._dead then return end
    for s in self._moving do s:step(math.min(dt,0.1)) end
    self._project()
    projectTab(self)
end

function Glass.new(config)
    assert(Run:IsClient() and Players.LocalPlayer,"Require LiquidGlass from a LocalScript")
    local cfg=config or {}
    local sidebar=cfg.Layout~="Compact" and (cfg.Layout=="Sidebar" or not cfg.Width or cfg.Width>=580)
    local w,h=math.max(280,cfg.Width or 360),math.max(228,cfg.Height or 392)
    if sidebar then w,h=math.max(580,cfg.Width or 720),math.max(320,cfg.Height or 500) end
    local rail=if sidebar then math.clamp(cfg.SidebarWidth or 196,164,math.min(290,w-396)) else 0
    local r=math.clamp(cfg.Radius or 36,8,math.min(w,h)/2)
    local win=setmetatable({
        _events={}, _pressed={}, _moving={}, _tabs={}, _open=true, _scale=1,
        _flags={}, _bindings={}, _menuKey=cfg.KeyCode, _customThemes={}, _theme="기본",
        _binding="LiquidGlass_"..Http:GenerateGUID(false), _reduced=cfg.ReducedMotion==true,
        Layout=if sidebar then "Sidebar" else "Compact", _sidebar=sidebar,
        _rail=rail,_body=w-rail,_collapsed=cfg.Collapsed==true and sidebar,_manualRail=cfg.Collapsed~=nil,
        Width=w, Height=h, Accent=cfg.Accent or rgb(52,199,89),
        SliderColor=cfg.SliderColor or rgb(0,134,255),
        _mode=cfg.Renderer or "Auto", _useTabGlass=cfg.TabGlass~=false,
        _position=cfg.Position or scale(0.5,0.5), _showLauncher=cfg.Launcher~=false,
        _tint=math.clamp(cfg.Tint or (if sidebar then 0.61 else 0.49),0,1), _power=math.clamp(cfg.Power or 0.39,0,1),
        _color=cfg.Color or rgb(15,27,48),
    },Window)
    local gui=put("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{
        Name=cfg.Name or "LiquidGlass",ResetOnSpawn=false,DisplayOrder=cfg.DisplayOrder or 30,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None,
        ClipToDeviceSafeArea=false,SafeAreaCompatibility=Enum.SafeAreaCompatibility.None})
    local root=frame(gui,"Window",off(w,h))
    root.AnchorPoint,root.Active=center,true
    win.Gui,win.Root=gui,root
    win.Flags=win._flags
    setupSound(win,cfg)
    win._zoom=put("UIScale",root,{Scale=1})
    glassFace(win,root,r)
    setupBlur(win,win._face,cfg)
    win._baseTheme=win:GetPalette()
    local title=frame(root,"Header",off(if sidebar then w-306 else w-78,62),off(12,if sidebar then 7 else 4))
    title.Active=true
    label(title,"Title",cfg.Title or "Liquid Glass",off(if sidebar then rail-101 else w-132,40),off(if sidebar then 44 else 48,11),if sidebar then 21 else 23,true)
    if sidebar then
        title.Title.TextScaled=true
        put("UITextSizeConstraint",title.Title,{MinTextSize=14,MaxTextSize=23})
    end
    local close=hit(root,"Minimize",off(34,34),if sidebar then UDim2.new(1,-40,0,38) else off(w-37,35))
    close.AnchorPoint=center
    round(close,17)
    close.BackgroundColor3,close.BackgroundTransparency=white,0.86
    icon(close,"Minus",scale(0.5,0.5),white)
    tactile(win,close,0.81,1.09)
    on(win,close.Activated,function() win:SetOpen(false) end)
    local restore=hit(gui,"Open",off(54,54),UDim2.new(0,44,0.5,0))
    win._launcher=restore
    restore.AnchorPoint,restore.Visible=center,false
    restore.BackgroundColor3,restore.BackgroundTransparency=win._color,0.24
    round(restore,27)
    shadow(restore,ink,15,5,0.28)
    if cfg.Icon and cfg.Icon~="Mark" then
        symbol(title,cfg.Icon,off(24,31),white)
        symbol(restore,cfg.Icon,scale(0.5,0.5),white)
    else
        installMark(win,title,restore)
    end
    tactile(win,restore,0.84,1.08)
    on(win,restore.Activated,function() win:SetOpen(true) end)
    local pill=frame(root,"Selection",off(0,36),off(4,22),rgb(219,238,255),0.83,18)
    win._selection=pill
    pill.AnchorPoint=center
    pill.UICorner.CornerRadius=UDim.new(0.5,0)
    shadow(pill,ink,7,2,0.25)
    shadow(pill,white,6,1,0.23,true)
    local edge=outline(pill,white,1.25,0.16)
    put("UIGradient",edge,{Rotation=72,Transparency=seq({
        {0,0.02},{0.28,0.36},{0.59,0.63},{0.84,0.40},{1,0.03}})})
    local glint=frame(pill,"Sheen",full,off(0,0),white,0.79,18)
    put("UIGradient",glint,{Rotation=88,Transparency=seq({
        {0,0.05},{0.22,0.87},{0.55,1},{0.9,0.89},{1,0.29}})})
    if sidebar then
        setupSidebar(win,cfg,title,pill)
    else
        local strip=frame(root,"Tabs",off(w-40,44),off(20,66),ink,0.75,22)
        win._bar=strip
        pill.Parent=strip
        shadow(strip,ink,5,2,0.22,true)
        win._pill=spring(win,1,22,0.73,function(x,v)
            local n=#win._tabs
            if n==0 then return end
            local step=(w-48)/n
            local stretch=math.min(0.24,math.abs(v)*0.014)
            local span=step*(1+stretch)
            local cx=math.clamp(4+(x-0.5)*step,2+span/2,w-42-span/2)
            pill.Position=off(cx,22)
            pill.Size=off(span,36*(1-stretch*0.45))
            for i,t in win._tabs do
                local distance=math.clamp(math.abs(x-i)*1.5,0,1)
                t._name.TextTransparency=distance*0.15
                t._name.TextStrokeTransparency=0.68+distance*0.23
            end
        end)
        local pages=frame(root,"Pages",off(w-20,h-128),off(10,119))
        pages.ClipsDescendants=true
        win._pages=pages
    end
    local function place()
        if win._x and win._y then root.Position=off(win._x.x,win._y.x) end
    end
    win._x=spring(win,0,37,0.88,place)
    win._y=spring(win,0,37,0.88,place)
    win._squeeze=spring(win,1,24,0.57,function(x)
        if win._entrance then win._zoom.Scale=win._scale*math.max(0.01,win._entrance.x)*x end
    end)
    win._entrance=spring(win,if win._reduced then 1 else 0.73,20,0.68,function(x)
        root.Visible=win._open or x>0.09
        win._zoom.Scale=win._scale*math.max(0.01,x)*win._squeeze.x
    end)
    win._entrance:to(1)
    win:_input(title,cfg.KeyCode)
    local function fit()
        if sidebar and not win._manualRail and gui.AbsoluteSize.X>1 then
            win._collapsed=gui.AbsoluteSize.X<w+24
            win._fold:to(if win._collapsed then 72 else rail,true)
        end
        reposition(win)
    end
    on(win,gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
    fit()
    bindOptics(win,root,gui,w,h,r,cfg.Renderer or "Auto")
    if cfg.Theme then win:SetTheme(cfg.Theme) end
    on(win,gui.Destroying,function()
        win._external=true
        win:Destroy()
    end)
    on(win,root.Destroying,function() if not win._dead then win:Destroy() end end)
    Run:BindToRenderStep(win._binding,Enum.RenderPriority.Camera.Value+9,function(dt) win:_step(dt) end)
    return win
end

function Window:SelectTab(page)
    if type(page)=="number" then page=self._tabs[page] end
    assert(page and page._win==self,"Tab must belong to the window")
    if self._sidebar then
        self:_leaveResults()
        if self._search:IsFocused() then self._search:ReleaseFocus(false) end
        chooseChannel(self,page,self.Selected==nil)
    end
    if page==self.Selected then return end
    self:_release()
    local prev=self.Selected
    local direction=if not prev or page._index>prev._index then 1 else -1
    if prev then
        local focus=Input:GetFocusedTextBox()
        if focus and focus:IsDescendantOf(prev.Root) then focus:ReleaseFocus(false) end
        prev.Root.Visible=false
    end
    self.Selected=page
    if not self._sidebar then self._pill:to(page._index,not prev) end
    page.Root.Visible=true
    if prev then
        page._enter:to(28*direction,true)
        page._enter:to(0)
    end
end

local function compactIcon(page,glyph)
    local dx=math.min(32,(utf8.len(page.Title) or 0)*4.2+11)
    return symbol(page._button,glyph,UDim2.new(0.5,-dx,0.5,0),white,21.6)
end

local function fitCompactIcon(page,step)
    if not page._icon then return end
    page._icon.Visible=step>=95
    local pad=if page._icon.Visible then 21 else 0
    page._name.Position=off(pad+2,0)
    page._name.Size=UDim2.new(1,-pad-4,1,0)
end

function Page:SetIcon(glyph)
    local win=self._win
    if win._dead then return self end
    self.Icon=glyph or "Grid"
    local old=self._icon
    if win._sidebar then
        self._icon=symbol(self._button,self.Icon,old.Position,white,21)
        for _,entry in win._pool do
            if entry.button.Visible and entry.control._page==self then
                entry:set(entry.control,entry.position)
            end
        end
    else
        self._icon=compactIcon(self,self.Icon)
        fitCompactIcon(self,(win.Width-48)/#win._tabs)
    end
    if old then old:Destroy() end
    return self
end

function Window:Tab(name,glyph,group)
    if type(name)=="table" then name,glyph,group=name.Title,name.Icon,name.Group end
    assert(type(name)=="string" and name~="","Tab needs a title")
    local index=#self._tabs+1
    local t=setmetatable({_win=self,_index=index,_rows={},Width=self._pageWidth or self.Width-52,
        Title=name,Icon=glyph or "Grid",Group=group or ""},Page)
    if self._sidebar then
        addChannel(self,t)
    else
        local btn=hit(self._bar,"Tab"..index)
        btn.AnchorPoint=center
        t._button=btn
        local inset=if glyph then 21 else 0
        t._name=label(btn,"Caption",name,UDim2.new(1,-inset-4,1,0),off(inset+2,0),15,true,Enum.TextXAlignment.Center)
        t._name.TextStrokeColor3=ink
        if glyph then t._icon=compactIcon(t,glyph) end
        tactile(self,btn,0.91,1.035)
    end
    on(self,t._button.Activated,function()
        if self.Selected~=t then self:_cue("Tab") end
        self:SelectTab(t)
    end)
    t.Root=scrolling(self._pages,name,full)
    t.Root.Visible=false
    t._enter=spring(self,0,21,0.70,function(x) t.Root.Position=off(x,0) end)
    table.insert(self._tabs,t)
    if self._sidebar then
        if index==1 then self:SelectTab(t) else self._pill:to(self.Selected._cy,true) end
        return t
    end
    local step=(self.Width-48)/index
    for i,tab in self._tabs do
        tab._button.Size=off(step,36)
        tab._button.Position=off(4+(i-0.5)*step,22)
        fitCompactIcon(tab,step)
    end
    if index==1 then self:SelectTab(t) else self._pill:to(self.Selected._index,true) end
    return t
end

Window.Channel=Window.Tab
function Window:PlaySound(cue)
    assert(cueData[cue],"Unknown UI cue")
    self:_cue(cue)
end

function Page:_layout()
    local y=5
    for _,c in self._rows do
        c.Root.Visible=not c._hidden and not (c._section and (c._section._collapsed or c._section._hidden))
        if c.Root.Visible then
            c.Root.Position=off(16,y)
            if c._note then c._note.Position=off(0,c._height-3) end
            y+=c._height+(c._extra or 0)
        end
    end
    self.Root.CanvasSize=off(0,y+7)
end
local function row(page, kind, height, options)
    local win=page._win
    local flag=options.Flag
    if flag then
        assert(type(flag)=="string" and #flag>0 and not win._flags[flag],"Invalid or duplicate Flag: "..tostring(flag))
    end
    local c=setmetatable({Title=options.Title or options.Text or "",Kind=kind,
        Flag=flag,_noSave=options.Save==false,_save=flag~=nil and options.Save~=false and kind~="Keybind" and kind~="Button",
        _favorite=options.Favorite==true,_canPin=kind~="Section" and kind~="Label" and options.Pinnable~=false and win._allowFav~=false,
        _locked=options.Locked==true or options.Enabled==false, _reason=options.LockReason,
        Description=options.Description or options.Desc or "",
        _section=page._section,_keywords=options.Keywords or "",_hidden=options.Visible==false,
        _page=page,_win=page._win,_height=height,_callback=options.Callback},Control)
    c.Root=frame(page.Root,kind,off(page.Width,height))
    if flag then win._flags[flag]=c end
    c:_updateNote()
    if options.Keybind then
        local ok,message=c:SetKeybind(options.Keybind)
        assert(ok,message)
    end
    table.insert(page._rows,c)
    page:_layout()
    return c
end
function Control:SetVisible(visible)
    self._hidden=not visible
    self._page:_layout()
    local win=self._win
    if win._favoritesOnly or (win._query and win._query~="") then
        win._query=nil
        win:_filter(win._search.Text)
    end
end
function Control:Get()
    return if type(self._value)=="table" then table.clone(self._value) else self._value
end
function Control:Set(value,silent)
    assert(self._draw,"This control has no value")
    local new=if self._normalize then self._normalize(value) else value
    local old=self._value
    if new==old or (self._equals and old~=nil and self._equals(new,old)) then return self end
    self._value=new
    self._draw(new,old==nil)
    if not silent and not self._win._dead then
        if self.Flag and self._save then self._win:_profileChanged() end
        if self._callback then self._callback(self:Get(),self) end
    end
    return self
end
function Control:Press()
    assert(self._button,"Press is only available on buttons")
    if self._locked or self._win._modal then return end
    if self._callback and not self._win._dead then self._callback(self) end
end
-- Sections collect subsequent controls on this page, without reparenting the rows.
function Page:EndSection() self._section=nil end
function Page:Section(title)
    self:EndSection()
    local o=if type(title)=="table" then title else {Title=title}
    local c=row(self,"Section",38,o)
    c._sectionHeader=true
    local b=hit(c.Root,"Fold")
    local text=label(b,"Title",o.Title,off(self.Width-30,32),off(0,3),14,true)
    text.TextTransparency=0.23
    local arrow=symbol(b,"Down",off(self.Width-10,19),white,17)
    local anim=spring(self._win,0,25,0.72,function(x) arrow.Rotation=-90*x end)
    function c:IsCollapsed() return self._collapsed==true end
    function c:SetCollapsed(value)
        local first=self._collapsed==nil
        self._collapsed=value==true
        anim:to(if self._collapsed then 1 else 0,first)
        self._page:_layout()
    end
    c:SetCollapsed(o.Collapsed)
    on(self._win,b.Activated,function()
        self._win:_cue("Tab")
        c:SetCollapsed(not c:IsCollapsed())
    end)
    self._section=c
    return c
end

local function heading(c,title,w,y)
    return label(c.Root,"Label",title,off(w,26),off(0,y),16,true)
end
local function valueLabel(c,w,y)
    local t=label(c.Root,"Value","",off(w,26),off(c._page.Width-w,y),15,false,Enum.TextXAlignment.Right)
    t.TextTransparency=0.12
    return t
end
local function divider(c)
    frame(c.Root,"Divider",UDim2.new(1,0,0,1),off(0,0),white,0.82)
end

function Page:Toggle(o)
    local c=row(self,"Toggle",58,o)
    local w,win=self.Width,self._win
    if o.Divider~=false then divider(c) end
    heading(c,o.Title,w-65,16)
    local button=hit(c.Root,"Switch",full)
    local track=frame(button,"Pill",off(54,28),off(w-27,29),white,0.76,16)
    track.AnchorPoint=center
    outline(track,white,1,0.77)
    local thumb=frame(track,"Thumb",off(30,22),off(18,14),white,0,14)
    thumb.AnchorPoint=center
    shadow(thumb,ink,5,2,0.3)
    local keep=o.KeepMotion==true
    local slide=spring(win,0,if keep then 21 else 24,if keep then 0.58 else 0.62,function(x,v)
        local a=math.clamp(x,0,1)
        local active=o.Color or win.Accent
        local fill=if keep then math.clamp((a-0.015)/0.97,0,1) else a
        track.BackgroundColor3=if fill==1 then active else white:Lerp(active,fill)
        track.BackgroundTransparency=0.76*(1-fill)
        local stretch=if keep then math.min(9,math.abs(v)*0.86) else math.min(6,math.abs(v)*0.47)
        -- The trailing edge catches up at the stop, then the thumb regains its shape.
        local squash=if keep then math.min(1,math.abs(x-a)*9) else 0
        local width=30+stretch-3*squash
        local px=18+18*x
        if keep then
            local inset=width/2+1.5
            px=math.clamp(px-math.sign(v)*stretch*0.36,inset,54-inset)
        end
        -- Round near the resting position so subpixel motion cannot flip one pixel.
        thumb.Position=UDim2.new(0,math.round(px),0.5,0)
        thumb.Size=off(math.round(width),math.round(22-stretch*0.35+1.5*squash))
    end,keep)
    if not o.Color then
        c._applyTheme=function()
            track.BackgroundColor3=white:Lerp(win.Accent,math.clamp(slide.x,0,1))
        end
    end
    local scaleUp=put("UIScale",track,{Scale=1})
    local squeeze=spring(win,1,30,0.58,function(x) scaleUp.Scale=x end,keep)
    on(win,button.InputBegan,function(io)
        if press(io) then
            squeeze:push(0.89,-2.8)
            win._pressed[button]={io,function() squeeze:to(1) end}
        end
    end)
    on(win,button.Activated,function()
        if c._locked or win._modal then return end
        local nextValue=not c:Get()
        win:_cue(if nextValue then "On" else "Off")
        c:Set(nextValue)
    end)
    c._normalize=function(value) return value==true end
    c._draw=function(value,first) slide:to(if value then 1 else 0,first) end
    return c:Set(o.Default==true,true)
end

function Page:Slider(o)
    local min,max,step=o.Min or 0,o.Max or 100,o.Step or 1
    assert(max>min and step>0,"Slider needs Max > Min and Step > 0")
    local compact=o.Compact==true
    local c=row(self,"Slider",if compact then 56 else 72,o)
    local w,win=self.Width,self._win
    local top=if compact then 0 else 5
    heading(c,o.Title,w*0.64,top)
    local value=valueLabel(c,w*0.36,top)
    local touchArea=hit(c.Root,"Adjust",off(w,if compact then 34 else 42),off(0,if compact then 21 else 28))
    local rail=frame(touchArea,"Track",off(w-26,6),off(13,if compact then 14 else 18),white,0.75,4)
    local fill=frame(rail,"Fill",scale(0,1),off(0,0),o.Color or win.SliderColor,0,4)
    if not o.Color then c._applyTheme=function() fill.BackgroundColor3=win.SliderColor end end
    local knob=frame(rail,"Grip",off(28,20),scale(0,0.5),white,0,14)
    knob.AnchorPoint=center
    shadow(knob,ink,7,2,0.4)
    local border=outline(knob,white,1.2,0.45)
    shadow(knob,white,4,1,0.25,true)
    local zoom=put("UIScale",knob,{Scale=1})
    local zoomSpring=spring(win,1,26,0.56,function(x)
        zoom.Scale=x
        local held=math.clamp((x-1)/0.24,0,1)
        knob.BackgroundTransparency=held*0.81
        border.Transparency=0.45-held*0.29
    end)
    local s=spring(win,0,41,0.87,function(x,v)
        local fraction=math.clamp(x,0,1)
        fill.Size=scale(fraction,1)
        knob.Position=scale(fraction,0.5)
        local stretch=math.min(6,math.abs(v)*1.45)
        knob.Size=off(28+stretch,20-stretch*0.32)
    end)
    c._normalize=function(x)
        x=math.clamp(x,min,max)
        if x==max then return max end
        return math.clamp(min+math.round((x-min)/step)*step,min,max)
    end
    c._draw=function(x,first)
        value.Text=if o.Format then tostring(o.Format(x)) else tostring(x)..(o.Suffix or "")
        s:to((x-min)/(max-min),first)
    end
    local lastTick
    local function update(pt)
        local t=(pt.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X)
        c:Set(min+(max-min)*math.clamp(t,0,1))
        local bucket=math.round((c:Get()-min)/(max-min)*24)
        if lastTick~=bucket then
            win:_cue("Tick")
            lastTick=bucket
        end
    end
    on(win,touchArea.InputBegan,function(io)
        if not press(io) or win._drag or c._locked or win._modal then return end
        local scrolling=self.Root.ScrollingEnabled
        self.Root.ScrollingEnabled=false
        lastTick=nil
        zoomSpring:to(1.24)
        win._drag={input=io,move=update,finish=function()
            zoomSpring:to(1)
            self.Root.ScrollingEnabled=scrolling
            if o.OnRelease then o.OnRelease(c:Get(),c) end
        end}
        update(pointer(io))
    end)
    return c:Set(o.Default or min,true)
end

local function options(o)
    assert(type(o.Options)=="table" and #o.Options>0,"Options must contain at least one string")
    local list=table.clone(o.Options)
    for i,v in list do
        assert(type(v)=="string" and table.find(list,v)==i,"Use distinct strings for Options")
    end
    return list,function(v)
        assert(table.find(list,v),"Unknown choice "..tostring(v))
        return v
    end
end

function Page:Choices(o)
    local list,normalize=options(o)
    local c=row(self,"Choices",110,o)
    local w,win=self.Width,self._win
    heading(c,o.Title,w*0.57,5)
    local text=valueLabel(c,w*0.43,5)
    local selected={}
    local gap=12
    local columns=o.Columns or math.min(#list,4)
    assert(columns>=1 and columns%1==0,"Columns should be a positive integer")
    local bw=(w-(columns-1)*gap)/columns
    local height=o.Height or 56
    c._height=42+math.ceil(#list/columns)*(height+12)
    c.Root.Size=off(w,c._height)
    self:_layout()
    for i,option in list do
        local y=41+math.floor((i-1)/columns)*(height+12)
        local x=(i-1)%columns*(bw+gap)
        local b=hit(c.Root,"Option"..i,off(bw,height),off(x+bw/2,y+height/2))
        b.AnchorPoint=center
        round(b,13)
        b.BackgroundColor3,b.BackgroundTransparency=white,0.86
        local border=frame(b,"Selection",UDim2.new(1,6,1,6),off(-3,-3),white,1,16)
        border.ZIndex=5
        local stroke=outline(border,white,2.15,1)
        if o.Draw then
            o.Draw(b,i,option)
        else
            label(b,"Text",option,UDim2.new(1,-6,1,0),off(3,0),14,true,Enum.TextXAlignment.Center)
        end
        tactile(win,b,0.88,1.045)
        selected[i]=spring(win,0,24,0.54,function(x)
            stroke.Transparency=1-math.clamp(x,0,1)
            local extra=6+(1-x)*8
            border.Position=off(-extra/2,-extra/2)
            border.Size=UDim2.new(1,extra,1,extra)
        end)
        on(win,b.Activated,function()
            if not c._locked and not win._modal then win:_cue("Tap") c:Set(option) end
        end)
    end
    c._normalize=normalize
    c._draw=function(nextValue,first)
        text.Text=nextValue
        for i,s in selected do s:to(if list[i]==nextValue then 1 else 0,first) end
    end
    return c:Set(o.Default or list[1],true)
end

function Page:Button(o)
    local c=row(self,"Button",50,o)
    local w,win=self.Width,self._win
    local b=hit(c.Root,"Action",off(w,44),off(w/2,25))
    b.AnchorPoint=center
    b.BackgroundColor3,b.BackgroundTransparency=o.Color or white,if o.Primary then 0.05 else 0.84
    round(b,18)
    outline(b,white,1,0.72)
    local text=label(b,"Label",o.Title,off(w-36,44),off(18,0),16,true,Enum.TextXAlignment.Center)
    if o.Primary then text.TextColor3=ink end
    if o.Icon then
        symbol(b,o.Icon,off(24,22),text.TextColor3,20)
        text.Position,text.Size=off(42,0),off(w-84,44)
    end
    tactile(win,b,0.95,1.015)
    c._button=b
    on(win,b.Activated,function() win:_cue("Tap") c:Press() end)
    return c
end

function Page:Dropdown(o)
    if o.Multi then return self:MultiDropdown(o) end
    local list,normalize=options(o)
    local c=row(self,"Dropdown",54,o)
    local w,win=self.Width,self._win
    local header=hit(c.Root,"Menu",off(w,48),off(w/2,26))
    header.AnchorPoint=center
    label(header,"Title",o.Title,off(w*0.48,48),off(0,0),16,true)
    local text=label(header,"Value","",off(w*0.52-28,48),off(w*0.48,0),15,false,Enum.TextXAlignment.Right)
    local arrow=icon(header,"Down",off(w-10,24),white)
    local menu=frame(c.Root,"List",off(w,0),off(0,50),ink,0.70,17)
    menu.ClipsDescendants=true
    local checks={}
    local opened=false
    local fold=spring(win,0,22,0.79,function(x)
        local height=math.max(0,x*(#list*39+8))
        menu.Visible=height>1
        menu.Size=off(w,height)
        arrow.Rotation=-180*x
        c._height=54+height
        c.Root.Size=off(w,c._height)
        self:_layout()
    end)
    local function open(state)
        opened=state
        fold:to(if state then 1 else 0)
    end
    local buttons={}
    local function addOption(i,v)
        local b=hit(menu,"Option"..i,off(w-8,39),off(w/2,4+(i-0.5)*39))
        b.AnchorPoint=center
        label(b,"Text",v,off(w-60,39),off(12,0),15,false)
        checks[i]=icon(b,"Check",off(w-30,19),win.Accent)
        tactile(win,b,0.96,1.02)
        buttons[i]=b
        on(win,b.Activated,function()
            if c._locked or win._modal then return end
            win:_cue("Tap") open(false) c:Set(list[i])
        end)
    end
    for i,v in list do addOption(i,v) end
    function c:SetOptions(values,silent)
        list,normalize=options({Options=values})
        self._normalize=normalize
        for i,b in buttons do b.Visible=i<=#list end
        for i,v in list do
            if buttons[i] then buttons[i]:FindFirstChild("Text").Text=v else addOption(i,v) end
        end
        open(false)
        if table.find(list,self._value) then self._draw(self._value) else self:Set(list[1],silent) end
        return self
    end
    tactile(win,header,0.97,1.01)
    on(win,header.Activated,function()
        if not c._locked and not win._modal then win:_cue("Tab") open(not opened) end
    end)
    c._normalize=normalize
    c._draw=function(v)
        text.Text=v
        for i,mark in checks do mark.Visible=list[i]==v end
    end
    return c:Set(o.Default or list[1],true)
end

function Page:Input(o)
    local c=row(self,"Input",60,o)
    local w,win=self.Width,self._win
    local nameWidth=if o.Title and o.Title~="" then math.floor(w*0.38) else 0
    if nameWidth>0 then heading(c,o.Title,nameWidth-6,17) end
    local well=frame(c.Root,"Field",off(w-nameWidth,42),off(nameWidth,9),ink,0.66,16)
    local border=outline(well,white,1.3,0.79)
    local box=put("TextBox",well,{Name="Text",Position=off(13,0),Size=UDim2.new(1,-26,1,0),
        Font=Enum.Font.BuilderSansMedium,TextSize=18,TextXAlignment=Enum.TextXAlignment.Left,
        Text="",PlaceholderText=o.Placeholder or "",TextColor3=white,PlaceholderColor3=rgb(204,213,230),
        BackgroundTransparency=1,ClearTextOnFocus=false,MultiLine=false,ClipsDescendants=true})
    c.TextBox=box
    local focus=spring(win,0,20,0.70,function(x)
        border.Transparency=math.clamp(0.79-0.65*x,0,1)
        well.Size=off(w-nameWidth+6*x,42+3*x)
        well.Position=off(nameWidth-3*x,9-1.5*x)
    end)
    c._normalize=function(v) return tostring(v) end
    c._draw=function(value) if box.Text~=value then box.Text=value end end
    on(win,box.Focused,function() win:_cue("Tap") focus:to(1) end)
    on(win,box.FocusLost,function(enter)
        focus:to(0)
        c:Set(box.Text)
        if enter and o.OnSubmit then o.OnSubmit(c:Get(),c) end
    end)
    if o.Live then
        on(win,box:GetPropertyChangedSignal("Text"),function() c:Set(box.Text) end)
    end
    return c:Set(o.Default or "",true)
end

function Page:Label(o)
    local h=o.Height or 42
    local c=row(self,"Label",h,o)
    c.TextLabel=label(c.Root,"Text","",off(self.Width,h),off(0,0),o.Size or 15,o.Bold)
    c.TextLabel.TextWrapped=true
    c.TextLabel.TextTransparency=if o.Bold then 0 else 0.15
    c._draw=function(v) c.TextLabel.Text=tostring(v) end
    return c:Set(o.Text or "",true)
end

-- Cross-control behavior. Keep ordinary rows free of repeated action icons.
function Control:_updateNote()
    local reason=if self._locked then (self._reason or "지금은 사용할 수 없어요") else self.Description
    local root=self.Root
    root.Interactable=not self._locked
    if self._locked and not self._cover then
        local veil=frame(root,"Locked",full,off(0,0),ink,0.68,12)
        veil.ZIndex=30
        self._cover=veil
    end
    if self._cover then self._cover.Visible=self._locked end
    self._extra=0
    if reason=="" and not self._locked then
        if self._note then self._note.Visible=false end
        return
    end
    if not self._note then
        local strip=frame(root,"Footnote",off(self._page.Width,20))
        self._note=strip
        self._lockIcon=symbol(strip,"Lock",off(8,10),white,15)
        self._noteText=label(strip,"Description","",full,off(0,0),13,false)
        self._noteText.TextTransparency=0.14
        self._noteText.TextWrapped=true
        self._noteText.TextYAlignment=Enum.TextYAlignment.Top
    end
    self._lockIcon.Visible=self._locked
    local pad=if self._locked then 23 else 0
    local width=self._page.Width-pad
    local size=game:GetService("TextService"):GetTextSize(reason,15,Enum.Font.SourceSans,vec(math.floor(width*0.88),10000))
    local h=math.max(20,math.ceil(size.Y/15)*20)
    self._noteText.Text=reason
    self._noteText.Position=off(pad,0)
    self._noteText.Size=off(width,h)
    self._note.Size=off(self._page.Width,h)
    self._note.Visible=true
    self._extra=h+7
end
function Control:SetDescription(text)
    self.Description=tostring(text or "")
    self:_updateNote()
    self._page:_layout()
    return self
end
function Control:IsLocked() return self._locked end
function Control:SetEnabled(enabled,reason)
    local win=self._win
    if not enabled then
        local focus=Input:GetFocusedTextBox()
        if focus and focus:IsDescendantOf(self.Root) then focus:ReleaseFocus(false) end
        if win._capture==self then win:_cancelCapture() end
        if win._drag then win:_release() end
        if self.SetExpanded then self:SetExpanded(false) end
    end
    self._locked=not enabled
    self._reason=reason
    self:_updateNote()
    self._page:_layout()
    return self
end
function Control:Lock(reason) return self:SetEnabled(false,reason) end
function Control:Unlock() return self:SetEnabled(true) end
function Window:GetControl(flag) return self._flags[flag] end

function Control:IsFavorite() return self._favorite==true end
function Control:SetFavorite(value)
    if value and not self._canPin then return false end
    if self._favorite==(value==true) then return true end
    self._favorite=value==true
    local win=self._win
    if win._favoritesOnly or (win._query and win._query~="") then win:_refreshResults(true) end
    if self.Flag then win:_profileChanged() end
    return true
end
function Window:GetFavorites()
    local items={}
    for _,tab in self._tabs do
        for _,item in tab._rows do
            if item._canPin and item._favorite and not item._hidden and not (item._section and item._section._hidden) then
                table.insert(items,item)
            end
        end
    end
    return items
end

-- One keyboard listener per window. Escape cancels recording and Backspace clears it.
local function refreshBinding(c)
    local win=c._win
    local caption=if win._capture==c then "키 입력" elseif c.Keybind then c.Keybind.Name else "지정"
    if c._keyText then c._keyText.Text=caption end
    if win._pool then
        for _,item in win._pool do
            if item.control==c and item.button.Visible then item:updateKey() end
        end
    end
end
function Control:GetKeybind() return self.Keybind end
function Control:SetKeybind(key)
    local win=self._win
    if key==false then key=nil end
    if key~=nil then
        if typeof(key)~="EnumItem" or key.EnumType~=Enum.KeyCode or key==Enum.KeyCode.Unknown
            or key==Enum.KeyCode.Escape or key==Enum.KeyCode.Backspace or key==win._menuKey then
            return false,"다른 키를 선택해 주세요."
        end
        local taken=win._bindings[key]
        if taken and taken~=self then return false,"‘"..taken.Title.."’에서 이미 쓰는 키예요." end
    end
    local previous=self.Keybind
    if previous then win._bindings[previous]=nil end
    self.Keybind=key
    if key then win._bindings[key]=self end
    refreshBinding(self)
    if previous~=key and self.Flag then win:_profileChanged() end
    return true
end
function Window:_cancelCapture()
    local previous=self._capture
    self._capture=nil
    if previous then refreshBinding(previous) end
    if self._guideText then self._guideText.Text="별표로 고정하고 키보드 버튼으로 단축키를 지정하세요." end
end
function Control:CaptureKey()
    local win=self._win
    if win._dead or win._modal or self._locked then return false end
    local active=win._capture==self
    win:_cancelCapture()
    if active then return false end
    local focus=Input:GetFocusedTextBox()
    if focus and focus:IsDescendantOf(win.Root) then focus:ReleaseFocus(false) end
    win._capture=self
    if win._guideText then win._guideText.Text="키를 누르세요.  Backspace로 해제 · Esc로 취소" end
    refreshBinding(self)
    return true
end
function Window:_handleKey(key,processed)
    if self._dead or self._modal or Input:GetFocusedTextBox() then return false end
    local c=self._capture
    if c then
        self:_cancelCapture()
        if key==Enum.KeyCode.Escape then return true end
        local ok,why=c:SetKeybind(if key==Enum.KeyCode.Backspace then nil else key)
        if not ok then self:Notify({Title="단축키를 지정하지 못했어요",Description=why,Type="Warning"}) end
        return true
    end
    if processed then return false end
    if self._menuKey and key==self._menuKey then self:SetOpen(not self._open) return true end
    c=self._bindings[key]
    if not c or c._hidden or c._locked or (c._section and c._section._hidden) then return false end
    if c.Kind=="Toggle" then
        self:_cue(if c:Get() then "Off" else "On")
        c:Set(not c:Get())
    elseif c.Kind=="Button" then
        self:_cue("Tap")
        c:Press()
    elseif c.Kind=="Keybind" then
        if c._callback then c._callback(key,c) end
    else
        if not self._open then self:SetOpen(true) end
        self:Reveal(c)
        if c.SetExpanded then c:SetExpanded(true) end
        if c.TextBox then c.TextBox:CaptureFocus() end
    end
    return true
end
function Page:Keybind(o)
    local c=row(self,"Keybind",52,o)
    local w=self.Width
    heading(c,o.Title,w-142,13)
    local button=hit(c.Root,"Bind",off(124,34),off(w-124,9))
    button.BackgroundColor3,button.BackgroundTransparency=ink,0.66
    round(button,11)
    symbol(button,"Keyboard",off(19,17),white,18)
    c._keyText=label(button,"Key","지정",off(80,34),off(35,0),14,true,Enum.TextXAlignment.Center)
    on(self._win,button.Activated,function() c:CaptureKey() end)
    local ok,why=c:SetKeybind(o.Default or o.Keybind)
    assert(ok,why)
    c.Get=c.GetKeybind
    function c:Set(key)
        local success,message=self:SetKeybind(key)
        assert(success,message)
        return self
    end
    return c
end

-- The expandable controls keep their editors inside the page scroll area.
do
local function canEdit(c)
    local win=c._win
    return not (c._locked or win._modal or win._dead) and win._open
        and c.Root.Visible and c._page.Root.Visible and win._pages.Visible
end

local function pickerShell(page,o,kind,extra,width)
    local c=row(page,kind,54,o)
    local w,win=page.Width,page._win
    local button=hit(c.Root,"Menu",off(w,48),off(w/2,26))
    button.AnchorPoint=center
    label(button,"Title",o.Title,off(w-width,48),off(0,0),16,true)
    local arrow=symbol(button,"Down",off(w-10,24),white,19)
    local panel=frame(c.Root,"Editor",off(w,0),off(0,50),ink,0.65,16)
    panel.ClipsDescendants=true
    local expanded=false
    local reveal=false
    local fold=spring(win,0,24,0.81,function(x)
        local h=math.max(0,extra*x)
        panel.Visible=h>1
        panel.Size=off(w,h)
        arrow.Rotation=-180*x
        c._height=54+h
        c.Root.Size=off(w,c._height)
        page:_layout()
        if reveal and expanded and canEdit(c) then
            bringIntoView(page.Root,c.Root.Position.Y.Offset,c._height,6)
            if x>=1 then reveal=false end
        end
    end)
    function c:IsExpanded() return expanded end
    function c:SetExpanded(state)
        expanded=state==true
        if not expanded then
            local focus=Input:GetFocusedTextBox()
            if focus and focus:IsDescendantOf(panel) then focus:ReleaseFocus(false) end
        end
        fold:to(if expanded then 1 else 0)
        return self
    end
    on(win,button.Activated,function()
        if not canEdit(c) then return end
        win:_cue("Tab")
        reveal=not expanded
        c:SetExpanded(not expanded)
    end)
    return c,button,panel
end

local function editField(parent,name,x,y,w)
    return put("TextBox",parent,{Name=name,Position=off(x,y),Size=off(w,34),
        Font=Enum.Font.BuilderSansMedium,TextSize=16,TextColor3=white,Text="",
        PlaceholderColor3=rgb(201,212,227),ClearTextOnFocus=false,MultiLine=false,
        BackgroundTransparency=1,ClipsDescendants=true})
end

function Page:ColorPicker(o)
    local win,w=self._win,self.Width
    local c,button,panel=pickerShell(self,o,"ColorPicker",216,146)
    local code=label(button,"Value","",off(81,48),off(w-145,0),14,false,Enum.TextXAlignment.Right)
    code.TextTransparency=0.12
    local chip=frame(button,"Swatch",off(25,25),off(w-55,12),white,0,13)
    put("UIGradient",chip,{Rotation=58,Color=ColorSequence.new(ink,white)})
    local sample=frame(chip,"Color",full,off(0,0),white,0,13)
    outline(chip,white,1,0.47)

    -- HSV uses independent horizontal saturation and vertical brightness ramps.
    local fieldW=w-62
    local pad=hit(panel,"SaturationValue",off(fieldW,106),off(16,15))
    pad.BackgroundColor3,pad.BackgroundTransparency=white,0
    round(pad,10)
    local saturation=put("UIGradient",pad,{Color=ColorSequence.new(white,rgb(255,0,0))})
    local shade=frame(pad,"Brightness",full,off(0,0),rgb(0,0,0),0,10)
    put("UIGradient",shade,{Rotation=90,Transparency=NumberSequence.new(1,0)})
    local spectrum=hit(panel,"Hue",off(36,106),off(w-42,15))
    local hueBar=frame(spectrum,"Spectrum",off(14,106),off(11,0),white,0,7)
    local colors={}
    for i=0,6 do colors[i+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end
    put("UIGradient",hueBar,{Rotation=90,Color=ColorSequence.new(colors)})

    local alpha=frame(panel,"Transparency",off(w-28,39),off(14,125))
    local title=label(alpha,"Label",o.TransparencyTitle or "투명도",off(49,39),off(2,0),13,false)
    title.TextTransparency=0.10
    local percent=label(alpha,"Percent","",off(44,39),off(w-73,0),13,false,Enum.TextXAlignment.Right)
    local track=frame(alpha,"Track",off(w-144,10),off(59,14),white,0.76,5)
    local fade=frame(track,"Color",full,off(0,0),white,0,5)
    put("UIGradient",fade,{Transparency=NumberSequence.new(0,1)})
    local function handle(parent,dx,dy)
        local h=frame(parent,"Handle",off(dx,dy),off(0,0),white,0,dy/2)
        h.AnchorPoint=center
        outline(h,ink,1,0.42)
        shadow(h,ink,4,1,0.36)
        return h
    end
    local cursor=handle(pad,15,15)
    local dot=frame(cursor,"Color",off(11,11),scale(0.5,0.5),white,0,6)
    dot.AnchorPoint=center
    local marker=handle(hueBar,23,7)
    local knob=handle(track,16,16)

    local editing,writing=nil,false
    local h,s,v=0,1,1
    local fields={}
    c.Fields=fields
    local function render(value)
        local color,t=value.Color,value.Transparency
        local r,g,b=math.round(color.R*255),math.round(color.G*255),math.round(color.B*255)
        code.Text=string.format("#%02X%02X%02X",r,g,b)
        sample.BackgroundColor3,sample.BackgroundTransparency=color,t
        dot.BackgroundColor3,fade.BackgroundColor3=color,color
        percent.Text=tostring(math.round(t*100)).."%"
        saturation.Color=ColorSequence.new(white,Color3.fromHSV(h,1,1))
        cursor.Position=scale(s,1-v)
        marker.Position=scale(0.5,h)
        knob.Position=scale(t,0.5)
        writing=true
        for name,text in {Hex=code.Text,R=tostring(r),G=tostring(g),B=tostring(b)} do
            if editing~=fields[name] and fields[name].Text~=text then fields[name].Text=text end
        end
        writing=false
    end
    c._normalize=function(value)
        if typeof(value)=="Color3" then
            value={Color=value,Transparency=if c._value then c._value.Transparency else o.Transparency}
        end
        assert(type(value)=="table" and typeof(value.Color)=="Color3","Use Color3 or {Color=Color3, Transparency=number}")
        local color,t=value.Color,if value.Transparency==nil then (o.Transparency or 0) else value.Transparency
        assert(type(t)=="number" and t==t and color.R==color.R and color.G==color.G and color.B==color.B,"Invalid picker value")
        return {Color=Color3.new(math.clamp(color.R,0,1),math.clamp(color.G,0,1),math.clamp(color.B,0,1)),
            Transparency=math.clamp(t,0,1)}
    end
    c._equals=function(a,b)
        return a and b and a.Color==b.Color and a.Transparency==b.Transparency
    end
    c._draw=function(value)
        local hue,sat,brightness=value.Color:ToHSV()
        -- Preserve cursor position at black, grey and the lower red endpoint.
        if sat>0 and brightness>0 and not (h==1 and hue==0) then h=hue end
        if brightness>0 then s=sat end
        v=brightness
        render(value)
    end
    local function drag(input,rail,change)
        on(win,input.InputBegan,function(io)
            if not press(io) or win._drag or not canEdit(c) or not c:IsExpanded() then return end
            local focus=Input:GetFocusedTextBox()
            if focus and focus:IsDescendantOf(panel) then focus:ReleaseFocus(false) end
            local scroll=self.Root.ScrollingEnabled
            self.Root.ScrollingEnabled=false
            local function update(pt)
                if not canEdit(c) or not c:IsExpanded() then return end
                local delta=pt-rail.AbsolutePosition
                local size=rail.AbsoluteSize
                local previous=c._value
                local t=change(math.clamp(delta.X/math.max(1,size.X),0,1),math.clamp(delta.Y/math.max(1,size.Y),0,1))
                c:Set({Color=if t then previous.Color else Color3.fromHSV(h,s,v),Transparency=t or previous.Transparency})
                if c._value==previous then render(previous) end
            end
            win._drag={input=io,move=update,finish=function()
                self.Root.ScrollingEnabled=scroll
                if o.OnRelease then o.OnRelease(c:Get(),c) end
            end}
            update(pointer(io))
        end)
    end
    drag(pad,pad,function(x,y) s,v=x,1-y end)
    drag(spectrum,hueBar,function(_,y) h=y end)
    local scrub=hit(alpha,"Scrub",off(w-126,39),off(50,0))
    drag(scrub,track,function(x) return x end)

    local function parse(name,text,commit)
        local value=text:match("^%s*(.-)%s*$")
        if name=="Hex" then
            local raw=value:match("^#?(%x+)$")
            if not raw then return end
            if #raw==3 and commit then raw=raw:gsub("(%x)","%1%1") end
            if #raw~=6 then return end
            return rgb(tonumber(raw:sub(1,2),16),tonumber(raw:sub(3,4),16),tonumber(raw:sub(5,6),16))
        end
        local x=tonumber(value)
        if not value:match("^%d%d?%d?$") or not x or x>255 then return end
        local old=c._value.Color
        return Color3.new(if name=="R" then x/255 else old.R,if name=="G" then x/255 else old.G,if name=="B" then x/255 else old.B)
    end
    local hexW=math.clamp(math.floor(w*0.31),80,122)
    local gap=if w<275 then 4 else 8
    local channelW=(w-24-hexW-3*gap)/3
    local x=12
    for _,name in {"Hex","R","G","B"} do
        local width=if name=="Hex" then hexW else channelW
        local inset=if name=="Hex" then 0 elseif width<49 then 10 else 18
        local well=frame(panel,name,off(width,34),off(x,168),white,0.90,10)
        local stroke=outline(well,white,1,0.81)
        if inset>0 then
            local key=label(well,"Unit",name,off(inset,34),off(if inset>10 then 3 else 2,0),11,true,Enum.TextXAlignment.Center)
            key.TextTransparency=0.32
        end
        local box=editField(well,"Entry",inset,0,width-inset)
        if width<49 then box.TextSize=13 end
        fields[name]=box
        local function edit(commit)
            local color=parse(name,box.Text,commit)
            if color and canEdit(c) and c:IsExpanded() then c:Set(color) end
            stroke.Color=if not color and box.Text~="" then rgb(255,165,126) else white
        end
        on(win,box.Focused,function()
            if not canEdit(c) then box:ReleaseFocus(false) return end
            editing=box
            stroke.Transparency=0.27
        end)
        on(win,box:GetPropertyChangedSignal("Text"),function()
            if not writing and editing==box then edit(false) end
        end)
        on(win,box.FocusLost,function()
            if editing~=box or win._dead then return end
            edit(true)
            editing=nil
            stroke.Color,stroke.Transparency=white,0.81
            render(c._value)
        end)
        x+=width+gap
    end
    return c:Set(o.Default or win.SliderColor,true)
end

function Page:MultiDropdown(o)
    local w,win=self.Width,self._win
    local function validate(items)
        assert(type(items)=="table","Options must be an array of distinct strings")
        local list,byName={},{}
        for i,v in items do
            assert(i==#list+1 and type(v)=="string" and v~="" and not byName[v],"Options must be an array of distinct strings")
            list[i]=v
            byName[v]=i
        end
        return list,byName
    end
    local list,byName=validate(o.Options)
    local visible=math.clamp(#list,2,4)
    local step=39
    local c,button,panel=pickerShell(self,o,"MultiDropdown",59+step*visible,w*0.54)
    local summary=label(button,"Value","",off(w*0.54-28,48),off(w*0.46,0),15,false,Enum.TextXAlignment.Right)
    summary.TextTransparency=0.12
    local well=frame(panel,"Search",off(w-20,34),off(10,10),ink,0.55,12)
    symbol(well,"Search",off(18,17),white,17)
    local search=editField(well,"Query",34,0,w-90)
    c.SearchBox=search
    search.TextXAlignment=Enum.TextXAlignment.Left
    search.PlaceholderText=o.SearchPlaceholder or "목록 검색"
    local clear=hit(well,"Clear",off(34,34),off(w-54,0))
    symbol(clear,"Close",nil,white,16)
    local results=scrolling(panel,"Options",off(w-12,step*visible),off(6,51))
    results.ElasticBehavior=Enum.ElasticBehavior.Never
    local empty=label(panel,"Empty",o.EmptySearch or "검색 결과가 없어요",off(w,step*visible),off(0,51),14,false,Enum.TextXAlignment.Center)
    empty.TextTransparency=0.28
    local pool,filtered,selected={},{},{}
    local function paint()
        if win._dead then return end
        local unit=results.AbsoluteSize.Y/(step*visible)
        local first=math.max(1,math.floor(results.CanvasPosition.Y/(step*math.max(0.01,unit))))
        for i,item in pool do
            local index=first+i-1
            local name=filtered[index]
            item.name=name
            item.button.Visible=name~=nil
            if name then
                item.button.Position=off(0,(index-1)*step)
                item.text.Text=name
                item.mark.Visible=selected[name]==true
                item.border.Transparency=if selected[name] then 0.23 else 0.61
                item.check.BackgroundTransparency=if selected[name] then 0.10 else 1
                item.check.BackgroundColor3=win.SliderColor
            end
        end
    end
    for i=1,visible+2 do
        local b=hit(results,"Option"..i,off(w-20,step))
        local text=label(b,"Text","",off(w-70,step),off(11,0),15,false)
        local check=frame(b,"Checkbox",off(18,18),off(w-47,10),win.SliderColor,1,6)
        local mark=symbol(check,"Check",nil,white,18)
        local item={button=b,text=text,check=check,mark=mark,border=outline(check,white,1.1,0.55)}
        pool[i]=item
        on(win,b.Activated,function()
            if not item.name or not canEdit(c) or not c:IsExpanded() then return end
            local values=table.clone(c._value)
            local index=table.find(values,item.name)
            if index then table.remove(values,index) else table.insert(values,item.name) end
            win:_cue(if index then "Off" else "On")
            c:Set(values)
        end)
    end
    local function filter()
        if win._dead then return end
        local query=search.Text:lower():match("^%s*(.-)%s*$")
        clear.Visible=search.Text~=""
        table.clear(filtered)
        for _,v in list do
            if v:lower():find(query,1,true) then table.insert(filtered,v) end
        end
        empty.Visible=#filtered==0
        results.CanvasPosition=vec(0,0)
        results.CanvasSize=off(0,#filtered*step)
        paint()
    end
    c._applyTheme=paint
    on(win,results:GetPropertyChangedSignal("CanvasPosition"),paint)
    on(win,results:GetPropertyChangedSignal("AbsoluteSize"),paint)
    on(win,search:GetPropertyChangedSignal("Text"),filter)
    on(win,search.Focused,function() if not canEdit(c) then search:ReleaseFocus(false) end end)
    on(win,clear.Activated,function() if canEdit(c) then search.Text="" end end)
    c._normalize=function(values)
        assert(type(values)=="table","MultiDropdown expects an array")
        local wanted,out={},{}
        for i,v in values do
            assert(type(i)=="number" and i>=1 and i<=#values and byName[v],"Unknown choice "..tostring(v))
            wanted[v]=true
        end
        for _,v in list do if wanted[v] then table.insert(out,v) end end
        return out
    end
    c._equals=function(a,b)
        if not a or not b or #a~=#b then return false end
        for i,v in a do if b[i]~=v then return false end end
        return true
    end
    c._draw=function(values)
        summary.Text=if #values==0 then o.Placeholder or "선택 안 함" elseif #values==1 then values[1]
            else values[1].." 외 "..(#values-1).."개"
        table.clear(selected)
        for _,v in values do selected[v]=true end
        paint()
    end
    function c:SetOptions(items,silent)
        list,byName=validate(items)
        local keep={}
        for _,v in self._value do if byName[v] then table.insert(keep,v) end end
        search.Text=""
        filter()
        return self:Set(keep,silent)
    end
    filter()
    return c:Set(o.Default or {},true)
end
end

-- Named palettes are window-local. Every preset keeps white type on a tinted surface.
do
    local presets={
        ["잉크"]={Color=rgb(9,19,36),Accent=rgb(57,195,117),SliderColor=rgb(87,165,255),Tint=0.84,Power=0.28,Blur=0.84},
        ["빙하"]={Color=rgb(20,58,83),Accent=rgb(48,190,137),SliderColor=rgb(93,205,255),Tint=0.68,Power=0.54,Blur=0.97},
        ["솔잎"]={Color=rgb(13,47,41),Accent=rgb(42,183,99),SliderColor=rgb(94,219,174),Tint=0.76,Power=0.36,Blur=0.86},
    }
    function Window:GetPalette()
        return {Color=self._color,Accent=self.Accent,SliderColor=self.SliderColor,
            Tint=self._tint,Power=self._power,Blur=self._blur}
    end
    function Window:GetTheme() return self._theme end
    function Window:ListThemes()
        local names={"기본","잉크","빙하","솔잎"}
        local custom={}
        for name in self._customThemes do table.insert(custom,name) end
        table.sort(custom)
        for _,name in custom do table.insert(names,name) end
        return names
    end
    function Window:RegisterTheme(name,spec)
        if type(name)~="string" or not utf8.len(name) or utf8.len(name)>24 or not name:find("%S")
            or name:find("%c") or name:match("^%s") or name:match("%s$") or type(spec)~="table" then
            return false,"테마 이름을 1~24자로 입력하세요."
        end
        if name=="기본" or presets[name] then return false,"기본 테마의 이름은 사용할 수 없어요." end
        if not self._customThemes[name] and #self:ListThemes()>=28 then return false,"테마는 24개까지 추가할 수 있어요." end
        local theme=table.clone(self._baseTheme)
        for k,v in spec do
            if theme[k]==nil or typeof(v)~=typeof(theme[k]) then return false,"테마 값을 확인하세요." end
            if type(v)=="number" and not (v>=0 and v<=1) then return false,"0과 1 사이의 값을 사용하세요." end
            theme[k]=v
        end
        self._customThemes[name]=theme
        if not self._applyingConfig and self._themeUI then self._themeUI:refreshList() end
        self:_profileChanged()
        return true
    end
    function Window:_setSurfaceColor(color)
        self._color=color
        self._face.BackgroundColor3=color
        self._launcher.BackgroundColor3=color
    end
    function Window:SetTheme(name)
        local theme=if name=="기본" then self._baseTheme else presets[name] or self._customThemes[name]
        if not theme then return false,"테마를 찾을 수 없어요." end
        self._theme=name
        self:_setSurfaceColor(theme.Color)
        self.Accent,self.SliderColor=theme.Accent,theme.SliderColor
        self:SetTint(theme.Tint)
        self:SetPower(theme.Power)
        self:SetBlur(theme.Blur)
        for _,tab in self._tabs do
            for _,c in tab._rows do
                if c._applyTheme then c._applyTheme() end
            end
        end
        if self._themeUI then self._themeUI:sync() end
        self:_profileChanged()
        return true
    end
    function Window:SaveTheme(name)
        local ok,why=self:RegisterTheme(name,self:GetPalette())
        if not ok then return false,why end
        return self:SetTheme(name)
    end
    function Window:DeleteTheme(name)
        if not self._customThemes[name] then return false,"직접 만든 테마만 지울 수 있어요." end
        self._customThemes[name]=nil
        if self._theme==name then self:SetTheme("기본")
        elseif self._themeUI then self._themeUI:refreshList() end
        self:_profileChanged()
        return true
    end

    -- Group actions that act on the same object, with a single shared background.
    local function commandBar(page,title,actions)
        local w=page.Width
        local c=row(page,"Commands",54,{Title=title,Pinnable=false})
        local panel=frame(c.Root,"Actions",off(w,42),off(0,6),white,0.9,14)
        outline(panel,white,1,0.83)
        local unit=w/#actions
        c.Buttons={}
        for i,action in actions do
            if i>1 then frame(panel,"Separator",off(1,20),off((i-1)*unit,11),white,0.78) end
            local b=hit(panel,action[1],off(unit,42),off((i-1)*unit,0))
            local t=label(b,"Caption",action[1],full,off(0,0),14,true,Enum.TextXAlignment.Center)
            if action[3] then t.TextColor3=rgb(255,209,201) end
            on(page._win,b.Activated,function()
                if not c._locked and not page._win._modal then page._win:_cue("Tap") action[2]() end
            end)
            c.Buttons[i]=b
        end
        return c
    end
    local function report(win,ok,what)
        win:Notify({Title=what or (if ok then "저장했어요." else "변경하지 못했어요."),Type=if ok then "Success" else "Warning"})
    end
    function Page:ThemeManager(options)
        local win=self._win
        assert(not win._themeUI,"One theme editor per window")
        local o=options or {}
        local editor={}
        local selectTheme=self:Dropdown({Title="테마",Options=win:ListThemes(),Default=win:GetTheme(),Save=false,
            Callback=function(name) win:SetTheme(name) end})
        local picker=self:ColorPicker({Title="유리 색상",Flag=o.Flag or "ui.glassColor",
            Default={Color=win._color,Transparency=1-win._tint},Keywords="RGB HEX 투명도",
            Callback=function(v)
                win:_setSurfaceColor(v.Color)
                win:SetTint(1-v.Transparency)
                if o.Tint then o.Tint:Set(win._tint*100,true) end
            end})
        function editor:refreshList()
            selectTheme:SetOptions(win:ListThemes(),true)
            selectTheme:Set(win:GetTheme(),true)
        end
        function editor:sync()
            self:refreshList()
            if o.Tint then o.Tint:Set(win._tint*100,true) end
            if o.Blur then o.Blur:Set(win._blur*100,true) end
            if o.Power then o.Power:Set(win._power*100,true) end
            picker:Set({Color=win._color,Transparency=1-win._tint},true)
        end
        local nameField=self:Input({Title="테마 이름",Placeholder="새 이름",Save=false,Pinnable=false})
        local function save(name)
            local ok,why=win:SaveTheme(name)
            if ok then nameField:Set("",true) end
            report(win,ok,why or "테마를 저장했어요.")
        end
        local bar=commandBar(self,"테마 저장과 삭제",{
            {"테마 저장",function()
                local name=nameField:Get():match("^%s*(.-)%s*$")
                if win._customThemes[name] then
                    win:Dialog({Title="기존 테마를 바꿀까요?",Description="‘"..name.."’에 현재 색상과 유리 효과를 저장합니다.",
                        Confirm="덮어쓰기",OnConfirm=function() save(name) end})
                else save(name) end
            end},
            {"테마 삭제",function()
                local name=win:GetTheme()
                if not win._customThemes[name] then return report(win,false,"직접 만든 테마만 지울 수 있어요.") end
                win:Dialog({Title="테마 삭제",Type="Warning",Description="‘"..name.."’을 지우고 기본 테마로 돌아갑니다.",
                    Confirm="삭제",OnConfirm=function()
                        local ok,why=win:DeleteTheme(name)
                        report(win,ok,why or "테마를 삭제했어요.")
                    end})
            end,true},
        })
        editor.Theme,editor.Picker,editor.Name,editor.Actions=selectTheme,picker,nameField,bar
        win._themeUI=editor
        return editor
    end
    function Window:_refreshPreferences()
        if self._themeUI then self._themeUI:sync() end
        if self._profileUI then self._profileUI:sync() end
    end

    function Page:ConfigManager()
        local win=self._win
        assert(win:GetProfile() and not win._profileUI,"Call InitProfiles once before ConfigManager")
        local editor={}
        local current=self:Dropdown({Title="프로필",Options=win:ListProfiles(),Default=win:GetProfile(),Pinnable=false,
            Callback=function(name)
                local ok,msg=win:LoadProfile(name)
                win:_refreshPreferences()
                report(win,ok,msg)
            end})
        local auto=self:Toggle({Title="자동 저장",Pinnable=false,Divider=false,Default=win:IsAutoSave(),
            Description=if win.ProfileStorage=="DataStore" then "다음 접속에도 설정을 유지합니다." else "현재 플레이 세션에만 저장됩니다.",
            Callback=function(value)
                local ok,msg=win:SetAutoSave(value)
                if not ok then editor:sync() report(win,false,msg) end
            end})
        local nameField=self:Input({Title="새 프로필",Placeholder="이름 입력",Pinnable=false})
        local function finish(ok,message)
            if win._dead then return end
            if ok then nameField:Set("",true) end
            win:_refreshPreferences()
            report(win,ok,message)
        end
        local bar=commandBar(self,"프로필 관리",{
            {"저장",function()
                local name=nameField:Get():match("^%s*(.-)%s*$")
                if name=="" then finish(win:SaveProfile())
                elseif table.find(win:ListProfiles(),name) then
                    win:Dialog({Title="프로필을 덮어쓸까요?",Description="‘"..name.."’의 저장값이 현재 설정으로 바뀝니다.",Confirm="덮어쓰기",
                        OnConfirm=function() finish(win:SaveProfile(name)) end})
                else finish(win:SaveProfile(name)) end
            end},
            {"다시 불러오기",function()
                win:Dialog({Title="저장한 설정으로 돌아갈까요?",Description="저장하지 않은 변경 사항은 사라집니다.",Confirm="불러오기",
                    OnConfirm=function() finish(win:LoadProfile(win:GetProfile())) end})
            end},
            {"삭제",function()
                local name=win:GetProfile()
                if #win:ListProfiles()==1 then return report(win,false,"프로필 하나는 남겨 두세요.") end
                win:Dialog({Title="프로필 삭제",Description="‘"..name.."’을 지우면 되돌릴 수 없습니다.",Type="Warning",
                    Confirm="삭제",OnConfirm=function() finish(win:DeleteProfile(name)) end})
            end,true},
        })
        function editor:sync()
            current:SetOptions(win:ListProfiles(),true)
            current:Set(win:GetProfile(),true)
            auto:Set(win:IsAutoSave(),true)
        end
        editor.Profile,editor.Auto,editor.Name,editor.Actions=current,auto,nameField,bar
        win._profileUI=editor
        return editor
    end
end

-- Transient surfaces live beside the window, so hiding or moving it does not
-- move a notification. Their springs share the window's existing render loop.
do
    local textService=game:GetService("TextService")
    local guiService=game:GetService("GuiService")
    local glyphs={Info="Bell",Success="Check",Warning="Shield",Error="Bolt"}

    local function surface(win,parent,name,w,h,r)
        local color=win._color:Lerp(ink,0.42)
        local transparency=if name=="Dialog" then 0.085 else math.clamp(1-win._tint,0.10,0.19)
        local body=frame(parent,name,off(w,h),nil,color,transparency,r)
        body.Active=true
        shadow(body,rgb(3,13,34),20,8,0.32)
        local sheen=frame(body,"Light",full,nil,white,0.91,r)
        put("UIGradient",sheen,{Rotation=75,Transparency=seq({{0,0},{0.45,0.95},{1,0.7}})})
        return body
    end

    local function attachOverlay(win,body)
        if win._mode=="Flat" or (win._power==0 and win._blur==0) then return nil end
        local lens=Glass.attach(body,{
            Renderer=win._mode,Power=win._power*0.7,Blur=win._blur,BlurMode=win.BlurMode,
        })
        lens._overlay=true
        return lens
    end

    local function textHeight(text,w,size,bold)
        local font=if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium
        return math.max(size+4,textService:GetTextSize(text,size,font,vec(w-2,10000)).Y+4)
    end

    local function paragraph(parent,name,text,x,y,w,h,size,bold)
        local t=label(parent,name,text,off(w,h),off(x,y),size-2,bold)
        t.TextWrapped=true
        t.TextTransparency=if bold then 0 else 0.13
        t.TextYAlignment=Enum.TextYAlignment.Top
        return t
    end

    -- Button connections belong to the transient instance, never to win._events.
    local function actionButton(body,name,text,x,y,w,h,color,opacity,callback)
        local b=hit(body,name,off(w,h),off(x,y))
        b.BackgroundColor3,b.BackgroundTransparency=color,opacity
        round(b,math.min(14,h/2))
        if text then
            label(b,"Text",text,off(w-12,h),off(6,0),14,true,Enum.TextXAlignment.Center)
        end
        b.MouseEnter:Connect(function() b.BackgroundTransparency=math.max(0,opacity-0.10) end)
        b.MouseLeave:Connect(function() b.BackgroundTransparency=opacity end)
        b.Activated:Connect(callback)
        return b
    end

    local toastWidth=344
    local function placeToasts(win)
        local stack=win._toasts
        if not stack or #stack==0 or win._dead then return end
        local viewport=win.Gui.AbsoluteSize
        local height=-10
        for _,n in stack do height+=n._height+10 end
        local k=math.clamp(math.min((viewport.X-32)/toastWidth,(viewport.Y-64)/height),0.05,1)
        local y=18
        for i=#stack,1,-1 do
            local n=stack[i]
            n._zoom.Scale=k
            n._rise:to(y)
            y+=(n._height+10)*k
        end
    end

    function Window:Notify(o)
        if self._dead then return nil end
        local win=self
        if type(o)=="string" then o={Title=o} end
        local title=tostring(o.Title or "알림")
        local desc=tostring(o.Description or "")
        local duration=math.max(0,tonumber(o.Duration) or 3.5)
        local action=if o.Action and o.OnAction then tostring(o.Action) else nil
        local w=toastWidth
        local th=math.min(46,textHeight(title,w-95,18,true))
        local dh=if desc=="" then 0 else math.min(64,textHeight(desc,w-72,16,false))
        local h=math.max(56,28+th+dh+(if action then 39 else 0))
        local stack=self._toasts or {}
        self._toasts=stack
        if #stack>=3 then stack[1]:Dismiss() end
        if not self._toastResize then
            self._toastResize=self.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                placeToasts(win)
            end)
        end
        local body=surface(self,self.Gui,"Notification",w,h,23)
        body.AnchorPoint,body.ZIndex=vec(1,1),70
        local n={Root=body,_height=h,_zoom=put("UIScale",body,{Scale=1})}
        local x=16
        n._rise=spring(self,8,25,0.83,function(y)
            body.Position=UDim2.new(1,-x,1,-y)
        end)
        n._slide=spring(self,if self._reduced then 16 else -24,24,0.82,function(v)
            x=v
            body.Position=UDim2.new(1,-x,1,-n._rise.x)
        end)
        table.insert(stack,n)
        placeToasts(self)
        n._slide:to(16)
        symbol(body,o.Icon or glyphs[o.Type] or "Bell",off(26,26),white,21)
        paragraph(body,"Title",title,49,15,w-95,th,18,true)
        if dh>0 then paragraph(body,"Description",desc,49,15+th,w-72,dh,16,false) end

        function n:Dismiss()
            if self._closed then return false end
            self._closed=true
            if self._timer then task.cancel(self._timer) self._timer=nil end
            win._moving[self._rise],win._moving[self._slide]=nil,nil
            if self._lens then self._lens:Destroy() self._lens=nil end
            body:Destroy()
            table.remove(stack,table.find(stack,self))
            if #stack==0 then
                win._toastResize:Disconnect()
                win._toastResize=nil
            else
                placeToasts(win)
            end
            return true
        end

        function n:Act()
            if not action or win._dead or win._modal or not self:Dismiss() then return false end
            win:_cue("Tap")
            o.OnAction(self)
            return true
        end
        local close=actionButton(body,"Dismiss",nil,w-42,8,34,34,white,1,function()
            if not win._modal then n:Dismiss() end
        end)
        symbol(close,"Close",nil,white,15)
        if action then
            local length=textService:GetTextSize(action,16,Enum.Font.BuilderSansBold,vec(4000,100)).X
            actionButton(body,"Action",action,47,h-45,math.clamp(length+30,70,w-70),34,white,0.86,
                function() n:Act() end)
        end
        n._lens=attachOverlay(win,body)
        if duration>0 then
            n._timer=task.delay(duration,function()
                n._timer=nil
                if n._closed or win._dead then return end
                if win._reduced then n:Dismiss() return end
                n._slide:to(-w*n._zoom.Scale-32)
                n._timer=task.delay(0.19,function() n._timer=nil n:Dismiss() end)
            end)
        end
        return n
    end

    function Window:Dialog(o)
        if self._dead or self._modal then return nil end
        local win=self
        self:_cancelCapture()
        self:_release()
        local focus=Input:GetFocusedTextBox()
        if focus then focus:ReleaseFocus(false) end
        if self._dead or self._modal then return nil end
        local title=tostring(o.Title or "확인")
        local desc=tostring(o.Description or "")
        local w=370
        local th=math.min(58,textHeight(title,w-84,22,true))
        local dh=if desc=="" then 0 else textHeight(desc,w-56,17,false)
        local visibleHeight=math.min(142,dh)
        local h=24+th+(if dh>0 then visibleHeight+8 else 0)+88
        local shield=hit(self.Gui,"Modal")
        shield.ZIndex,shield.Selectable,shield.Modal=90,false,true
        shield.BackgroundColor3=rgb(3,10,22)
        local body=surface(self,shield,"Dialog",w,h,27)
        body.AnchorPoint,body.Position=center,scale(0.5,0.5)
        local modal={Root=body}
        local previous=guiService.SelectedObject
        local interactive=self.Root.Interactable
        self._modal=modal
        self.Root.Interactable=false
        local size=put("UIScale",body,{Scale=1})
        local function draw(t)
            local screen=win.Gui.AbsoluteSize
            local k=math.clamp(math.min((screen.X-32)/w,(screen.Y-42)/h),0.05,1)
            size.Scale=k*(0.91+0.09*t)
            shield.BackgroundTransparency=1-0.48*math.clamp(t,0,1)
        end
        local open=spring(self,if self._reduced then 1 else 0,25,0.76,draw)
        local resize=self.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() draw(open.x) end)
        open:to(1)
        symbol(body,o.Icon or glyphs[o.Type] or "Bell",off(35,37),white,23)
        paragraph(body,"Title",title,57,24,w-84,th,22,true)
        if dh>0 then
            if dh>visibleHeight then
                local list=scrolling(body,"Body",off(w-46,visibleHeight),off(24,32+th))
                list.CanvasSize=off(0,dh)
                paragraph(list,"Description",desc,0,0,w-56,dh,17,false)
            else
                paragraph(body,"Description",desc,24,32+th,w-56,dh,17,false)
            end
        end

        local lens=attachOverlay(self,body)
        local escape
        local function finish(result)
            if win._modal~=modal then return false end
            win._modal=nil
            win._moving[open]=nil
            escape:Disconnect()
            resize:Disconnect()
            if lens then lens:Destroy() end
            if not win._dead then win.Root.Interactable=interactive end
            local selected=guiService.SelectedObject
            if selected and selected:IsDescendantOf(shield) then
                guiService.SelectedObject=if not win._dead and previous and previous.Parent then previous else nil
            end
            shield:Destroy()
            if result~=nil and not win._dead then
                win:_cue("Tap")
                local callback=if result then o.OnConfirm else o.OnCancel
                if callback then callback(modal) end
            end
            return true
        end
        function modal:Confirm() return finish(true) end
        function modal:Cancel() return finish(false) end
        function modal:_dispose() return finish(nil) end
        escape=Input.InputBegan:Connect(function(io)
            if io.KeyCode==Enum.KeyCode.Escape or io.KeyCode==Enum.KeyCode.ButtonB then modal:Cancel() end
        end)
        local bw=(w-52)/2
        local cancel=actionButton(body,"Cancel",o.Cancel or "취소",21,h-65,bw,44,white,0.86,
            function() modal:Cancel() end)
        local warning=o.Type=="Warning" or o.Type=="Error"
        local color=if warning then rgb(190,56,52) else self.SliderColor:Lerp(ink,0.2)
        local confirm=actionButton(body,"Confirm",o.Confirm or "확인",31+bw,h-65,bw,44,color,0.09,
            function() modal:Confirm() end)
        body.SelectionGroup=true
        body.SelectionBehaviorUp,body.SelectionBehaviorDown=Enum.SelectionBehavior.Stop,Enum.SelectionBehavior.Stop
        body.SelectionBehaviorLeft,body.SelectionBehaviorRight=Enum.SelectionBehavior.Stop,Enum.SelectionBehavior.Stop
        cancel.NextSelectionRight,confirm.NextSelectionLeft=confirm,cancel
        if previous or Input:GetLastInputType().Name:match("^Gamepad") then guiService.SelectedObject=cancel end
        return modal
    end

    function Window:_clearOverlays()
        if self._modal then self._modal:_dispose() end
        local stack=self._toasts
        if stack then
            while #stack>0 do stack[#stack]:Dismiss() end
        end
    end
end

-- Clients send only named UI preferences. No instances, callbacks or bindings are serialized.
do
    local session = {}
    local maxBytes = 128*1024
    local function profileName(name)
        if type(name)~="string" or #name>96 or name:find("%c") then return nil end
        name=name:match("^%s*(.-)%s*$")
        local length=utf8.len(name)
        if length and length>0 and length<=24 then return name end
        return nil
    end

    local function encodeValue(value)
        if type(value)~="table" then return value end
        if typeof(value.Color)=="Color3" then
            return {Color=value.Color:ToHex(),Transparency=value.Transparency or 0}
        end
        return table.clone(value)
    end
    local function unit(value)
        return type(value)=="number" and value>=0 and value<=1
    end
    local function decodeColor(hex)
        assert(type(hex)=="string" and #hex==6 and hex:match("^%x+$"),"invalid color")
        return Color3.fromHex(hex)
    end
    local function decodeValue(c,value)
        if c.Kind=="ColorPicker" then
            assert(type(value)=="table" and unit(value.Transparency))
            value={Color=decodeColor(value.Color),Transparency=value.Transparency}
        elseif type(value)=="table" then
            assert(c.Kind=="MultiDropdown" or (c.Kind=="Dropdown" and type(c:Get())=="table"))
            value=table.clone(value)
            for i,v in value do
                assert(type(i)=="number" and i%1==0 and i>0 and i<=#value and type(v)=="string")
            end
        else
            assert(type(value)==type(c:Get()))
            if type(value)=="number" then assert(math.abs(value)<math.huge) end
        end
        if c._normalize then return c._normalize(value) end
        return value
    end
    local function included(c)
        return not c._noSave and (c._save or c.Kind=="Keybind" or c.Kind=="Button")
    end
    function Window:ExportConfig()
        local data={Version=1,Values={},Favorites={},Keys={},Theme=self:GetTheme(),Themes={}}
        for id,c in self._flags do
            if not included(c) then continue end
            if c._save and c._draw and c.Kind~="Keybind" then
                data.Values[id]=encodeValue(c:Get())
            end
            data.Favorites[id]=c._favorite==true
            data.Keys[id]=if c.Keybind then c.Keybind.Name else false
        end
        for name,palette in self._customThemes or {} do
            local saved={}
            for _,key in {"Color","Accent","SliderColor","Tint","Power","Blur"} do
                local v=palette[key]
                saved[key]=if typeof(v)=="Color3" then v:ToHex() else v
            end
            data.Themes[name]=saved
        end
        return data
    end

    -- Validate the entire plan before touching live controls. Apply in creation order so
    -- interactions between settings are deterministic. Clear old bindings before a swap.
    local function plan(win,data,defaults)
        assert(type(data)=="table" and data.Version==1 and type(data.Values)=="table")
        assert(data.Theme==nil or profileName(data.Theme)==data.Theme)
        assert(data.Themes==nil or type(data.Themes)=="table")
        local keys,favorites=data.Keys or {},data.Favorites or {}
        assert(type(keys)=="table" and type(favorites)=="table")
        local changes,themes,used={},{},{}
        local themeCount=0
        for name,palette in data.Themes or {} do
            themeCount+=1
            assert(themeCount<=24)
            assert(profileName(name)==name and type(palette)=="table")
            local decoded={}
            for _,key in {"Color","Accent","SliderColor"} do
                if palette[key]~=nil then decoded[key]=decodeColor(palette[key]) end
            end
            for _,key in {"Tint","Power","Blur"} do
                if palette[key]~=nil then assert(unit(palette[key])) decoded[key]=palette[key] end
            end
            themes[name]=decoded
        end
        for _,page in win._tabs do
            for _,c in page._rows do
                local id=c.Flag
                if not id or not included(c) then continue end
                local value,key,fav=data.Values[id],keys[id],favorites[id]
                if defaults then
                    if value==nil then value=defaults.Values[id] end
                    if key==nil then key=defaults.Keys[id] end
                    if fav==nil then fav=defaults.Favorites[id] end
                end
                if key~=nil and key~=false then
                    assert(type(key)=="string" and not used[key])
                    used[key]=true
                    key=assert(Enum.KeyCode[key])
                    assert(key~=Enum.KeyCode.Unknown)
                end
                assert(fav==nil or type(fav)=="boolean")
                local change={control=c,key=key,favorite=fav}
                if value~=nil and c._save and c._draw and c.Kind~="Keybind" then
                    change.value=decodeValue(c,value)
                end
                table.insert(changes,change)
            end
        end
        return {controls=changes,themes=themes,theme=data.Theme}
    end
    local function apply(win,changes)
        for name,theme in changes.themes do assert(win:RegisterTheme(name,theme)~=false) end
        if changes.theme then assert(win:SetTheme(changes.theme)~=false) end
        for _,item in changes.controls do
            local c=item.control
            if item.key~=nil and c.Keybind and item.key~=c.Keybind then
                assert(c:SetKeybind(nil)~=false)
            end
        end
        for _,item in changes.controls do
            local c=item.control
            if item.key and c.Keybind~=item.key then assert(c:SetKeybind(item.key)~=false) end
        end
        for _,item in changes.controls do
            local c=item.control
            if item.favorite~=nil and item.favorite~=(c._favorite==true) then c:SetFavorite(item.favorite) end
            if item.value~=nil then c:Set(item.value) end
        end
    end
    local function restore(win,data,defaults)
        if win._applyingConfig or win._dead then return false,"설정을 적용할 수 없어요." end
        local valid,nextState=pcall(plan,win,data,defaults)
        if not valid then return false,"프로필에 지금 사용할 수 없는 값이 있어요." end
        local current=win:ExportConfig()
        local previous=table.clone(win._customThemes or {})
        win._applyingConfig=true
        local ok=pcall(apply,win,nextState)
        if not ok then
            win._customThemes=previous
            local rolledBack=pcall(function() apply(win,plan(win,current)) end)
            if not rolledBack then warn("[LiquidGlass] Failed to restore a previous control value") end
        end
        win._applyingConfig=nil
        if not ok then return false,"테마나 단축키, 설정 동작을 확인해 주세요." end
        return true,"설정을 적용했어요."
    end
    function Window:ApplyConfig(data)
        local ok,message=restore(self,data)
        if ok then self:_profileChanged() end
        return ok,message
    end

    local function list(book)
        local names={}
        for name in book.Profiles do table.insert(names,name) end
        table.sort(names)
        return names
    end
    function Window:ListProfiles() return if self._profiles then list(self._profiles.book) else {} end
    function Window:GetProfile() return self._profiles and self._profiles.book.Active end
    function Window:IsAutoSave() return self._profiles~=nil and self._profiles.book.AutoSave end

    local function read(p)
        if not p.remote then
            return true,session[p.namespace],"Memory"
        end
        local ok,loaded,version,blob,mode=pcall(function()
            return p.remote:InvokeServer("Read",p.namespace)
        end)
        if not ok or not loaded then return false end
        p.revision=version
        return true,blob,mode
    end
    local function validBook(book)
        if type(book)~="table" or type(book.Profiles)~="table" or type(book.AutoSave)~="boolean"
            or not profileName(book.Active) or not book.Profiles[book.Active] then return false end
        local count=0
        for name,data in book.Profiles do
            count+=1
            if count>12 or profileName(name)~=name or type(data)~="table" or data.Version~=1
                or type(data.Values)~="table" or type(data.Keys)~="table" or type(data.Favorites)~="table"
                or type(data.Themes)~="table" or not profileName(data.Theme) then return false end
            local themes=0
            for title in data.Themes do
                themes+=1
                if themes>24 or profileName(title)~=title then return false end
            end
        end
        return true
    end
    local function write(p,book)
        if not validBook(book) then return false,"프로필 이름과 저장한 테마를 확인해 주세요." end
        local valid,blob=pcall(Http.JSONEncode,Http,book)
        if not valid or #blob>maxBytes then return false,"설정 용량이 너무 커요." end
        if p.remote then
            local ok,saved,version=pcall(function()
                return p.remote:InvokeServer("Write",p.namespace,p.revision,blob)
            end)
            if not ok or not saved then
                if version=="stale" then return false,"다른 창에서 변경한 프로필이에요. 다시 열어 주세요." end
                if version=="busy" then return false,"잠시 후 다시 저장해 주세요." end
                if version=="invalid" then return false,"서버에서 허용한 설정 형식과 길이를 확인해 주세요." end
                if version=="full" then return false,"사용할 수 있는 저장 공간이 남아 있지 않아요." end
                return false,"서버에 저장하지 못했어요."
            end
            p.revision=version
        else
            session[p.namespace]=blob
        end
        p.book=book
        return true,if p.mode=="DataStore" then "프로필을 저장했어요." else "이번 세션에 저장했어요."
    end
    local function copyBook(p,themes)
        local book=table.clone(p.book)
        -- Themes belong to the user's palette, not to an individual profile. Do not
        -- resurrect a removed theme from another snapshot or leave it selected.
        book.Profiles={}
        for name,original in p.book.Profiles do
            local data=table.clone(original)
            if data.Themes[data.Theme] and not themes[data.Theme] then data.Theme="기본" end
            data.Themes=themes
            book.Profiles[name]=data
        end
        return book
    end

    function Window:InitProfiles(options)
        if self._profiles then return false,"프로필이 이미 열려 있어요." end
        options=options or {}
        local namespace=profileName(options.Namespace or self.Gui.Name)
        local name=profileName(options.Default or "기본")
        if not name or not namespace then return false,"프로필과 저장 공간 이름은 1~24자로 지정하세요." end
        local remote=game:GetService("ReplicatedStorage"):FindFirstChild("LiquidGlassProfiles")
        if options.Remote==false or not (remote and remote:IsA("RemoteFunction")) then remote=nil end
        local defaults=self:ExportConfig()
        local p={
            namespace=namespace,remote=remote,defaults=defaults,busy=true,
            delay=math.clamp(options.Delay or 1.2,0.1,60),onError=options.OnError,
            book={Active=name,AutoSave=options.AutoSave==true,Profiles={[name]=defaults}},
        }
        self._profiles=p
        local ok,blob,mode=read(p)
        if self._dead then p.busy=false return false,"창이 닫혔어요." end
        if not ok then
            -- Never write a fresh snapshot over a profile that failed to load.
            mode="Offline"
            p.remote=nil
            blob=session[namespace]
        end
        p.mode,self.ProfileStorage=mode,mode
        if blob then
            local valid,book=pcall(Http.JSONDecode,Http,blob)
            if not valid or not validBook(book) then
                self._profiles=nil
                return false,"저장한 프로필의 형식을 확인해 주세요."
            end
            local applied,message=restore(self,book.Profiles[book.Active],defaults)
            if not applied then self._profiles=nil return false,message end
            p.book=book
        end
        p.busy=false
        if not ok then return false,"서버 연결에 실패해 이번 세션에서만 저장해요." end
        return true,if mode=="DataStore" then "서버 저장을 사용할 수 있어요." else "이번 세션에서만 저장해요."
    end

    local function operate(win,action,arg)
        local p=win._profiles
        if not p or win._dead then return false,"프로필이 열려 있지 않아요." end
        if p.busy or win._applyingConfig then return false,"처리 중이에요. 잠시 후 다시 시도하세요." end
        local snapshot=win:ExportConfig()
        local book=copyBook(p,snapshot.Themes)
        local entries,active=book.Profiles,book.Active
        local name=if action=="Auto" or arg==nil then active else profileName(arg)
        if not name then return false,"이름은 1~24자로 지정하세요." end
        local applyTarget=false
        if action=="Save" then
            if not entries[name] and #list(book)>=12 then return false,"프로필은 12개까지 저장할 수 있어요." end
            entries[name],book.Active=snapshot,name
        elseif action=="Auto" then
            book.AutoSave=arg==true
            if book.AutoSave or (p.dirty and p.book.AutoSave) then entries[active]=snapshot end
        elseif not entries[name] then
            return false,"저장된 프로필을 선택해 주세요."
        elseif action=="Delete" then
            if #list(book)==1 then return false,"프로필 하나는 남겨 두세요." end
            entries[name]=nil
            if active==name then
                book.Active=list(book)[1]
                applyTarget=true
            elseif p.dirty and book.AutoSave then entries[active]=snapshot end
        elseif action=="Load" then
            if active~=name and p.dirty and book.AutoSave then entries[active]=snapshot end
            book.Active=name
            applyTarget=true
        end
        p.busy=true
        if applyTarget then
            local ok,message=restore(win,entries[book.Active],p.defaults)
            if not ok then p.busy=false return false,message end
        end
        local dirty=p.dirty
        p.dirty=false
        local ok,message=write(p,book)
        if not ok then
            p.dirty=p.dirty or dirty
            if applyTarget and not win._dead then restore(win,snapshot) end
        end
        p.busy=false
        if not ok then return false,message end
        if win._profileUI and not win._dead and (action~="Save" or book.Active~=active) then
            win._profileUI:sync()
        end
        if action=="Load" then return true,"프로필을 불러왔어요." end
        if action=="Delete" then return true,"프로필을 삭제했어요." end
        return true,message
    end
    function Window:SaveProfile(name) return operate(self,"Save",name) end
    function Window:LoadProfile(name) return operate(self,"Load",name) end
    function Window:DeleteProfile(name) return operate(self,"Delete",name) end
    function Window:SetAutoSave(enabled) return operate(self,"Auto",enabled) end

    function Window:_profileChanged()
        local p=self._profiles
        if not p or self._dead or self._applyingConfig or not p.book.AutoSave then return end
        p.dirty=true
        p.due=os.clock()+p.delay
        if p.timer then return end
        local function flush()
            p.timer=nil
            if p.closed or not p.dirty or not p.book.AutoSave then return end
            local waitTime=p.due-os.clock()
            if p.busy or waitTime>0 then
                p.timer=task.delay(math.max(0.1,waitTime),flush)
                return
            end
            local ok,message=self:SaveProfile()
            if not ok and not p.closed then
                if p.onError then p.onError(message) else warn("[LiquidGlass] "..message) end
            end
        end
        p.timer=task.delay(p.delay,flush)
    end
    function Window:_closeProfiles()
        local p=self._profiles
        if not p then return end
        p.closed=true
        if p.timer then task.cancel(p.timer) end
        if not p.dirty or not p.book.AutoSave then return end
        local snapshot=self:ExportConfig()
        task.spawn(function()
            while p.busy do task.wait(0.1) end
            local book=copyBook(p,snapshot.Themes)
            book.Profiles[book.Active]=snapshot
            local ok,message=write(p,book)
            if not ok then warn("[LiquidGlass] "..message) end
        end)
    end
end

return Glass
