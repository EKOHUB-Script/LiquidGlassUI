[Liquid Glass UI](README.md) · [English](../api.md) · [아이콘 이름](../icons.md) · [전체 예제](../../examples/ko/Example.luau)

# API 사용법

[불러오기](README.md#라이브러리-불러오기)에서 실행 환경에 맞는 **첫 줄 하나**를 고르세요. 그 아래에 이 문서의 예제를 순서대로 붙이면 화면, 소리, 테마, 프로필 탭이 있는 설정 창이 완성됩니다. 맨 끝의 [렌즈 붙이기](#렌즈-붙이기)만 별도 스크립트입니다.

[창](#창) · [컨트롤](#컨트롤) · [단축키](#즐겨찾기와-단축키) · [알림](#알림과-확인-창) · [테마](#색상과-테마) · [프로필](#프로필) · [굴절과 흐림](#굴절과-흐림)

## 창

```luau
local window = Glass.new({
    Title = "캠프", Name = "CampMenuKO", KeyCode = Enum.KeyCode.RightShift,
    SearchPlaceholder = "설정 검색", SearchTitle = "검색 결과", EmptySearch = "일치하는 설정이 없어요.",
    Power = 0.39, Blur = 0.90, Tint = 0.61,
})
local display = window:Tab("화면", "Sun", "환경 설정")
local audio = window:Tab("소리", "Audio", "환경 설정")
local styles = window:Tab("테마", "Palette", "환경 설정")
local profiles = window:Tab("프로필", "Person", "환경 설정")
```

`Glass.new`는 클라이언트에서 실행합니다. 플레이어의 PlayerGui에 ScreenGui를 만들고 첫 번째 탭을 엽니다. 설정을 표 형태로 넘기려면 `window:Channel({Title="화면", Icon="Sun", Group="환경 설정"})`을 써도 됩니다.

| 옵션 | 기본값과 사용법 |
| --- | --- |
| `Title`, `Name`, `Icon` | 창 제목, ScreenGui 이름, 좌측 상단 로고입니다. 로고의 기본값은 `"Mark"`입니다. [아이콘 모음](../icons.md) |
| `Width`, `Height`, `Radius` | 720 × 500, 모서리 반경 36입니다. 화면이 작으면 창도 줄어듭니다. |
| `Layout`, `SidebarWidth`, `Collapsed` | `"Sidebar"`를 쓰면 왼쪽에 폭 196의 목록이 생깁니다. `Collapsed=true`로 접으면 아이콘만 남습니다. `"Compact"`는 위쪽 가로 탭을 쓰며 검색과 즐겨찾기 보기가 없습니다. 폭 580 미만에서 사이드바를 쓰려면 `Layout="Sidebar"`를 지정하세요. |
| `Position`, `DisplayOrder` | 창의 중심은 `UDim2.fromScale(0.5, 0.5)`, 표시 순서는 30입니다. |
| `KeyCode`, `Launcher`, `Favorites` | 창을 여닫는 키는 기본으로 지정되어 있지 않습니다. 다시 여는 로고와 즐겨찾기 버튼은 켜져 있습니다. 로고를 끈다면 창을 다시 여는 수단을 남겨 두세요. |
| `Color`, `Accent`, `SliderColor` | 패널, 켜진 스위치, 슬라이더의 색입니다. Color3 값을 넘깁니다. |
| `Power`, `Blur`, `Tint` | 굴절 강도, 배경 흐림, 유리 농도입니다. 0~1 사이이며 기본값은 각각 0.39, 0.90, 0.61입니다. Compact의 기본 농도는 0.49입니다. |
| `Sounds`, `Volume`, `ReducedMotion` | 효과음 켜짐, 음량 0.6, 모션 줄이기 꺼짐입니다. 특정 스위치에는 `KeepMotion=true`로 누를 때의 탄성을 남길 수 있습니다. |

- `window:SelectTab(audio)` 또는 `window:SelectTab(2)`로 소리 탭을 엽니다. `audio:SetIcon("Bell")`은 탭 아이콘을 바꿉니다.
- `window:SetOpen(false)`는 창을 숨기고 `window:SetCollapsed(true)`는 사이드바만 접습니다. 상태는 `:IsOpen()`, `:IsCollapsed()`로 읽습니다.
- `window:SetTitle(text)`, `:SetPosition(udim2)`, `:SetReducedMotion(bool)`로 제목, 위치, 동작을 바꿉니다.
- `display:Section({Title="고급", Collapsed=true})` 다음에 추가한 항목은 같은 섹션에 들어갑니다. 다음 섹션을 만들거나 `display:EndSection()`을 호출하면 그룹이 끝납니다. 섹션은 `:SetCollapsed(bool)`, `:IsCollapsed()`, `:SetVisible(bool)`을 지원합니다.
- `window:Search("소리 음량")`은 그룹, 탭, 섹션, 제목, 설명, 검색어를 합쳐 두 단어가 모두 있는 항목을 찾습니다. `window:Reveal(control)`은 항목을 실행하지 않고 해당 위치를 보여 줍니다.
- 사용을 마치면 `window:Destroy()`를 호출하세요. UI와 렌즈, 입력 연결, 알림과 렌더링 작업을 정리합니다.

## 컨트롤

```luau
local volume = audio:Slider({
    Title = "음량", Flag = "sound.volume", Min = 0, Max = 100,
    Default = 60, Suffix = "%", Keywords = "크기 소리",
    Callback = function(n) window:SetVolume(n / 100) end,
})

local enabled = audio:Toggle({
    Title = "효과음", Flag = "sound.enabled", Default = true,
    Favorite = true, Keybind = Enum.KeyCode.F,
    Description = "메뉴를 조작할 때 소리가 납니다.",
    Callback = function(on)
        window:SetSounds(on)
        volume:SetEnabled(on, "효과음을 먼저 켜세요.")
    end,
})
```

각 컨트롤은 탭에 추가합니다. 화면에 보이는 이름은 `Title`로 지정합니다. 코드에서 다시 찾거나 저장할 항목에는 중복되지 않는 `Flag`를 지정하세요. `window:GetControl("sound.volume")`과 `window.Flags["sound.volume"]`은 위의 같은 슬라이더를 반환합니다.

| 메서드 | 주로 쓰는 옵션 | 값 |
| --- | --- | --- |
| `:Toggle` | `Default`, `Color`, `Divider`, `KeepMotion` | 참 또는 거짓 |
| `:Slider` | `Min`, `Max`, `Step`, `Suffix`, `Format`, `Compact`, `OnRelease` | 숫자 |
| `:Dropdown` | `Options`, `Default` | 문자열 |
| `:MultiDropdown` | `Options`, `Default`, `SearchPlaceholder`, `EmptySearch` | 문자열 배열 |
| `:Choices` | `Options`, `Columns`, `Height`, `Draw(button, index, name)` | 문자열 |
| `:Input` | `Placeholder`, `Live`, `OnSubmit` | 문자열 |
| `:Button` | `Icon`, `Primary`, `Color`, `Callback(control)` | `:Press()`로 실행 |
| `:Label` | `Text`, `Size`, `Height`, `Bold` | 문자열 |
| `:ColorPicker` | `Default`, `Transparency`, `TransparencyTitle`, `OnRelease` | `{Color, Transparency}` |
| `:Keybind` | `Default`, `Callback(key, control)` | Enum.KeyCode 또는 nil |

**값 변경** — `control:Get()`은 현재 값을 읽습니다. `control:Set(value)`로 값이 바뀌면 `Callback(value, control)`이 실행됩니다. 처음 지정한 `Default`에는 콜백이 실행되지 않습니다. `control:Set(value, true)`는 콜백과 자동 저장 예약을 건너뜁니다. 슬라이더와 색상 선택기에는 드래그가 끝날 때 실행할 `OnRelease`를 지정할 수 있습니다. Input은 기본적으로 포커스를 잃을 때 값을 반영하며 `Live=true`이면 타이핑 중에도 반영합니다. Enter를 누르면 `OnSubmit`도 실행됩니다.

**설명과 잠금** — `:SetDescription(text)`로 설명을 바꾸고 `:SetVisible(false)`로 항목을 숨깁니다. `:Lock(reason)` 또는 `:SetEnabled(false, reason)`은 조작을 막고 이유를 표시합니다. `:Unlock()`을 호출하면 기존 설명이 나타납니다. 잠긴 값도 코드로 바꿀 수 있으니 게임 내 권한은 서버에서 따로 확인하세요.

### 검색 가능한 다중 선택

```luau
local function filterSounds(items)
    local function has(name) return table.find(items, name) ~= nil end
    window:SetSoundFilter({
        Tap = has("버튼"), Tick = has("슬라이더"),
        On = has("스위치"), Off = has("스위치"),
    })
end

local events = audio:Dropdown({
    Title = "소리를 낼 항목", Flag = "sound.events", Multi = true,
    Options = {"버튼", "슬라이더", "스위치"}, Default = {"버튼", "스위치"},
    SearchPlaceholder = "항목 검색", Placeholder = "선택 안 함",
    Callback = filterSounds,
})
filterSounds(events:Get())
```

`Multi=true`로 `:MultiDropdown`을 만들 수 있습니다. 옵션마다 다른 문자열을 쓰세요. 결과는 원래 옵션 순서를 따르며 중복된 값은 한 번만 들어갑니다. `events:SetOptions(list)`는 새 목록에도 있는 선택을 유지합니다. `events:SetExpanded(true)`는 검색창을 엽니다. 단일 선택도 `:SetOptions(list)`를 지원합니다.

`window:SetSoundFilter(nil)`로 효과음 필터를 해제합니다. 효과음 이름은 `Tab`, `Tap`, `On`, `Off`, `Tick`, `Open`, `Close`입니다. `window:PlaySound("Tap")`으로 들어 보세요. 필터와 `:SetSounds(bool)`, `:SetVolume(0..1)`은 이 창의 소리에만 적용됩니다.

## 즐겨찾기와 단축키

![고정된 항목의 탭 경로와 단축키를 보여 주는 즐겨찾기 화면](../media/favorites.png)

창 상단의 별을 누르고 **편집**을 선택하세요. 각 행의 별로 항목을 고정하거나 해제합니다. 키 이름을 누른 뒤 새 키를 입력하세요. **Esc**는 입력 취소, **Backspace**는 지정 해제입니다. 이미 쓰는 키를 누르면 이전 설정을 유지합니다.

```luau
display:Keybind({
    Title = "즐겨찾기 열기와 닫기", Flag = "keys.favorites", Default = Enum.KeyCode.K,
    Callback = function()
        window:SetOpen(true)
        window:ShowFavorites(not window:IsShowingFavorites())
    end,
})
```

- `enabled:SetFavorite(true)`, `enabled:IsFavorite()`, `window:GetFavorites()`로 고정 상태를 관리합니다. `Pinnable=false`이면 고정할 수 없습니다.
- `enabled:SetKeybind(Enum.KeyCode.G)`는 성공 여부를 반환하고, 실패하면 이유도 알려 줍니다. `nil`로 해제합니다. `enabled:CaptureKey()`는 새 키 입력을 기다립니다.
- 버튼과 스위치에 지정한 키를 누르면 바로 실행됩니다. 다른 값 컨트롤은 해당 위치로 이동합니다. 글자 입력 중이거나 확인 창이 열려 있을 때, 숨겨졌거나 잠긴 항목에는 일반 단축키가 작동하지 않습니다.
- 같은 창에서 단축키를 중복할 수 없습니다. 창 여닫기 키와 Escape, Backspace는 비워 두세요.

## 알림과 확인 창

```luau
audio:Button({
    Title = "음량 초기화", Icon = "Reset", Flag = "sound.reset",
    Callback = function()
        window:Dialog({
            Title = "음량을 60%로 되돌릴까요?", Type = "Warning",
            Confirm = "초기화", Cancel = "취소",
            OnConfirm = function()
                local before = volume:Get()
                volume:Set(60)
                window:Notify({
                    Title = "음량을 60%로 바꿨어요.", Type = "Success",
                    Action = "되돌리기", OnAction = function() volume:Set(before) end,
                })
            end,
        })
    end,
})
```

`Notify`는 알림을 최대 세 개까지 표시합니다. `Duration`은 기본 3.5초입니다. 0으로 지정하면 직접 닫거나 새 알림이 밀어낼 때까지 남습니다. `:Dismiss()`로 닫고 `:Act()`로 지정한 작업을 실행합니다. 알림과 확인 창은 `Title`, `Description`, `Icon`, `Type`을 받습니다. 종류는 `Info`, `Success`, `Warning`, `Error`입니다.

`Dialog`가 열려 있으면 뒤쪽 UI를 조작할 수 없습니다. 두 번째 확인 창을 요청하면 nil을 반환합니다. `OnConfirm`과 `OnCancel`에 작업을 지정하고 반환된 객체의 `:Confirm()`과 `:Cancel()`로도 실행할 수 있습니다. Escape 또는 게임패드 B로 취소합니다.

## 색상과 테마

![Studio에서 색조, 채도, 밝기, 투명도와 HEX, RGB를 바꾸는 화면](../media/color-picker.png)

```luau
local blur = display:Slider({
    Title = "배경 흐림", Flag = "glass.blur", Default = 90, Suffix = "%",
    Callback = function(n) window:SetBlur(n / 100) end,
})
window:RegisterTheme("호수", {
    Color = Color3.fromRGB(20, 54, 85), Tint = 0.68,
    Accent = Color3.fromRGB(68, 210, 150), Blur = 0.8,
})
local editor = styles:ThemeManager({Blur = blur})
editor.Picker:Set({Color = Color3.fromRGB(20, 54, 113), Transparency = 0.39})
```

- 조명처럼 다른 대상의 색을 고르려면 `display:ColorPicker({Title="조명", Flag="light.color", Default=Color3.fromRGB(255,195,86), Transparency=0.2})`를 추가하세요. 콜백은 Color3 값인 `Color`와 투명도 `Transparency`가 들어 있는 표를 받습니다. 0은 불투명, 1은 완전 투명입니다. Color3만 지정하면 기존 투명도를 유지합니다.
- `ThemeManager`는 색상 선택기와 테마 관리 항목을 만듭니다. `Blur`, `Power`, `Tint`에 0~100 슬라이더를 연결할 수 있습니다. 농도와 투명도를 더하면 1입니다. 기본 색상 선택기의 Flag는 `ui.glassColor`입니다.
- `window:SetTheme("호수")`로 등록한 테마를 적용합니다. 기본 테마 이름은 `기본`, `잉크`, `빙하`, `솔잎`입니다.
- `:GetPalette()`는 `Color`, `Accent`, `SliderColor`, `Tint`, `Power`, `Blur`를 반환합니다. `:RegisterTheme(name, spec)`으로 새 테마를 정의하고 `:SaveTheme(name)`으로 현재 색과 효과를 저장합니다. `:GetTheme()`, `:ListThemes()`, `:DeleteTheme(name)`으로 조회하고 삭제합니다. 직접 만든 테마만 삭제할 수 있습니다.

## 프로필

저장할 컨트롤과 테마 편집기를 **먼저** 만든 뒤 `InitProfiles`를 호출하세요. 그 다음에 프로필 관리 화면을 붙입니다. 두 관리 화면은 필요에 따라 창마다 한 번씩만 추가하세요.

```luau
local ok, reason = window:InitProfiles({
    Namespace = "CampMenuKO", Default = "기본", AutoSave = true, Delay = 1.2,
    OnError = function(message) window:Notify({Title = message, Type = "Warning"}) end,
})
if not ok then window:Notify({Title = reason, Type = "Warning"}) end
if window:GetProfile() then profiles:ConfigManager() end
```

저장할 값, 버튼 단축키와 즐겨찾기에 고유한 `Flag`를 지정하세요. 임시 항목에는 `Save=false`를 지정합니다. 프로필은 값, 단축키, 고정 상태와 선택한 테마를 저장합니다. 같은 `Namespace` 안의 프로필은 사용자 테마를 공유합니다. 옵션 이름이 서로 다른 메뉴에는 별도의 저장 공간 이름을 쓰세요.

| 메서드 | 동작 |
| --- | --- |
| `window:SaveProfile("밤")` | 새 프로필을 만들거나 덮어쓰고 활성화합니다. 이름을 생략하면 현재 프로필에 저장합니다. |
| `:LoadProfile(name)`, `:DeleteProfile(name)` | 불러오거나 삭제합니다. 마지막 프로필은 삭제할 수 없습니다. 성공 여부와 메시지를 확인하세요. |
| `:GetProfile()`, `:ListProfiles()` | 현재 프로필 이름과 정렬된 목록을 각각 반환합니다. |
| `:SetAutoSave(true)`, `:IsAutoSave()` | 변경을 마친 뒤 잠시 기다렸다가 저장합니다. 중요한 변경은 나가기 전에 직접 저장하세요. |
| `:ExportConfig()`, `:ApplyConfig(data)` | 버전이 포함된 Luau 표로 설정을 내보내거나 불러옵니다. 별도 저장 시스템과 연결할 때 씁니다. |

**저장 범위** — 서버 스크립트가 없으면 `window.ProfileStorage`는 `Memory`입니다. 같은 클라이언트에서 같은 모듈 인스턴스를 쓰는 동안만 유지됩니다. URL에서 다시 불러오면 새 인스턴스가 생깁니다. 알림 예제는 의도적으로 `Remote=false`를 씁니다.

직접 운영하는 게임에서 재접속 후에도 저장하려면 [GlassProfiles.server.luau](../../extras/GlassProfiles.server.luau)를 `ServerScriptService`에 일반 Script로 넣으세요. `InitProfiles`를 호출하기 전에 `game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlassProfiles", 10)`로 서버 연결을 기다리고 시간 초과를 처리하세요. `Remote=false`는 빼고 실행 후 `window.ProfileStorage`를 확인합니다.

- `Studio`는 해당 테스트에서만 유지됩니다. `DataStore`는 게시한 게임에서 `LiquidGlass_UI_v1`을 씁니다. `Offline`이면 서버에서 불러오지 못해 이번 세션에서만 저장합니다.
- 이름은 1~24자입니다. 저장 공간 하나에는 프로필 12개와 사용자 테마 24개까지 넣을 수 있습니다. 서버에서는 플레이어 한 명당 저장 공간 6개, 각각 128KiB로 제한합니다.
- 개인 UI 설정만 저장하세요. 게임 화폐와 보유 아이템, 권한은 서버에서 별도로 관리하고 민감한 입력란은 저장하지 마세요. 분석용 데이터는 수집하지 않습니다.

## 굴절과 흐림

`window:SetPower(n)`, `:SetBlur(n)`, `:SetTint(n)`에 0~1의 값을 넘깁니다. 농도를 낮추면 뒤쪽이 더 잘 보입니다. 밝은 맵에서 흰 글자가 흐리게 보이면 농도를 올리거나 잉크 테마를 골라 보세요.

`Renderer="Auto"`는 곡면 메시, 일반 3D 형상, 평면 패널 순으로 시도합니다. `window.Renderer`에서 `Loading`, `Mesh`, `Solid`, `Flat` 중 현재 상태를 확인합니다. `"Solid"`는 메시 생성을 건너뛰고 `"Flat"`은 3D 렌즈를 끕니다. `TabGlass=false`는 선택한 탭의 작은 렌즈만 끕니다.

기본 흐림 효과는 카메라에 아주 가까운 물체까지 흐리게 만들 수 있습니다. 같은 모듈에서 만든 창은 활성화된 흐림 중 가장 강한 값을 공유합니다. 다른 ScreenGui는 굴절되지 않습니다. 그래픽 품질과 [모바일 Glass 지원 범위](https://create.roblox.com/docs/reference/engine/enums/Material)에 따라 결과가 달라집니다. `BlurMode="Native"`는 UIBlur를 지원하는 클라이언트에서만 쓸 수 있는 실험 옵션입니다.

## 렌즈 붙이기

ScreenGui 안의 반투명 Frame에 아래 코드를 **별도 LocalScript**로 넣으세요.

```luau
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
local panel = script.Parent
panel.BackgroundTransparency = 0.55
local lens = Glass.attach(panel, {Power = 0.35, Blur = 0.9})
script.Destroying:Connect(function() lens:Destroy() end)
```

`lens:SetPower(n)`과 `lens:SetBlur(n)`으로 효과를 바꿉니다. `lens:Destroy()`를 호출하면 원래 Frame은 남습니다. 렌즈는 위치와 크기 조절을 따라갑니다. 회전하지 않은 외곽 패널에 UICorner를 먼저 넣고 렌즈를 붙이세요. 종횡비나 모서리 반경을 크게 바꿀 때는 렌즈를 다시 만드세요. `Glass.new`가 만든 창에는 이미 렌즈가 붙어 있습니다.
