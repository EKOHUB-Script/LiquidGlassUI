[Liquid Glass UI](../README.md) · [한국어 안내](ko/README.md) · [API](api.md)

# Icon reference · 아이콘 64개

Pick a drawing, then copy the name beside it. The same name works on a tab, a button or a Frame. The library draws all 64 locally. English names ignore capitalization.

그림 옆의 이름을 복사해 탭, 버튼, 직접 만든 Frame에 넣으세요. 별도 이미지 업로드가 필요 없습니다. [Studio 체험판](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI.rbxlx)의 **체험실 → 아이콘 종류**에서 직접 골라 볼 수 있습니다.

```luau
local home = window:Tab("Home", "House")
local gear = window:Tab("Gear", "Sword")
gear:SetIcon("Shield")

gear:Button({
    Title = "Back home", Icon = "House",
    Callback = function() window:SelectTab(home) end,
})
```

Use the `window` from the [first example](../README.md#load-the-library). In Korean, `window:Tab("장비", "칼")` selects the same drawing as `"Sword"`.

## Game · 게임

![Game icons, in the order returned by Glass.GameIcons](media/game-icons.svg)

| Name | 한글 | Name | 한글 | Name | 한글 | Name | 한글 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `House` | 집 | `Sword` | 칼 | `Shield` | 방패 | `Swords` | 쌍검 |
| `Axe` | 도끼 | `Bow` | 활 | `Helmet` | 투구 | `Target` | 과녁 |
| `Crosshair` | 조준점 | `Wand` | 마법봉 | `Flame` | 불꽃 | `Bolt` | 번개 |
| `Potion` | 물약 | `Skull` | 해골 | `ShieldCheck` | 방패체크 | `Castle` | 성 |
| `Backpack` | 배낭 | `Chest` | 보물상자 | `Coin` | 동전 | `Gem` | 보석 |
| `Crown` | 왕관 | `Trophy` | 트로피 | `Medal` | 메달 | `Shop` | 상점 |
| `Gift` | 선물 | `Map` | 지도 | `Compass` | 나침반 | `Flag` | 깃발 |
| `Users` | 친구 | `Chat` | 채팅 | `Key` | 열쇠 | `Lock` | 자물쇠 |

## Interface · 인터페이스

![Interface icons from Arrow to Sun](media/interface-icons.svg)

```text
Arrow       Audio          Bell       Camera
Check       ChevronRight   Close      Cube
Down        Expand         Eye        Gamepad
Grid        Heart          Home       Keyboard
Layers      Minus          Monitor    Moon
Orbit       Palette        Panel      Person
Pin         Reset          Search     Settings
Sliders     Sparkles       Star       Sun
```

`Home` is a simple outline. `House` has a chimney. `ChevronRight` and `Arrow` share a drawing. Unknown names use `Grid`. The window logo `"Mark"` is separate from the 64 names.

`Home`은 단순한 집 모양이고 `House`에는 굴뚝이 있습니다. `ChevronRight`와 `Arrow`는 같은 그림을 씁니다. 잘못 쓴 이름에는 `Grid`를 표시합니다. 창 로고 `"Mark"`는 64개 이름과 별도입니다.

## A single icon · 원하는 곳에 배치하기

```luau
local badge = Glass.icon(window.Root, "Crown", {
    Size = 22,
    Color = Color3.fromRGB(255, 255, 255),
    Position = UDim2.new(0, 22, 1, -22),
})
print(badge:GetAttribute("IconName"))
-- badge:Destroy()  -- Remove it when done.
```

`Position` locates the center of the returned Frame. For a custom image, pass a Roblox asset ID or an `rbxassetid://` string your experience can use. `Glass.Icons` lists every built-in name. `Glass.GameIcons` lists the 32 game icons above.

`Position`은 아이콘 중심의 위치입니다. 나중에 `badge:Destroy()`로 지웁니다. 허용된 Roblox 이미지 ID도 쓸 수 있습니다. 전체 이름은 `Glass.Icons`, 게임용 32개는 `Glass.GameIcons`에서 읽습니다.
