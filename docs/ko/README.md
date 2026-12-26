<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="../media/cover.jpg">
  <img src="../media/preview.webp" alt="Roblox의 3D 장면 위에서 Liquid Glass 창의 탭을 전환하고 유리 색을 바꾸는 모습" width="100%">
</picture>

**[English](../../README.md)** · [Studio 체험판](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI.rbxlx) · [13초 영상](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/tag/v5.2.0) · [API 설명서](api.md) · [아이콘 64개](../icons.md)

# Liquid Glass UI

Roblox에서 쓰는 클라이언트용 Luau UI 라이브러리입니다. 창을 캐릭터 위로 끌어 보세요. 유리 뒤의 3D 장면에는 굴절과 흐림이 적용되고, 글자와 조작 버튼은 선명하게 남습니다.

**바로 체험하기** — [체험용 맵](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI.rbxlx)을 Studio에서 열고 **플레이**를 누르세요. 창을 옮기면서 **배경 흐림**을 0%와 90%로 바꿔 보세요. **체험실**에서 알림과 워터마크 예제를 열거나 그림을 눌러 아이콘의 이름을 확인할 수 있습니다. 영어 화면이면 **Playground → 한국어**를 고르세요.

## 라이브러리 불러오기

`game:HttpGet`과 `loadstring`을 모두 지원하는 클라이언트 환경에서는 다음 한 줄로 현재 버전을 불러옵니다.

```luau
local Glass = loadstring(game:HttpGet("https://ekoobf.xyz/LiquidGlassUI"))()
```

**Roblox Studio**에서는 [LiquidGlass.rbxmx](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlass.rbxmx)를 `ReplicatedStorage` 아래에 가져오세요. `StarterPlayer → StarterPlayerScripts`에 LocalScript를 만들고 아래 한 줄로 시작하세요.

```luau
local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))
```

두 방법 모두 `Glass`를 반환합니다. **선택한 한 줄 아래에 다음 코드를 붙이면 창이 열립니다.**

```luau
local window = Glass.new({ Title = "화면 설정", KeyCode = Enum.KeyCode.RightShift })
local view = window:Tab("화면", "Sun")

local blur = view:Slider({
    Title = "배경 흐림", Default = 90, Suffix = "%",
    Callback = function(value) window:SetBlur(value / 100) end,
})

view:Button({
    Title = "흐림 초기화", Icon = "Reset",
    Callback = function()
        blur:Set(90)
        window:Notify({ Title = "배경 흐림이 90%로 돌아왔어요.", Type = "Success" })
    end,
})
```

첫 번째 로더는 서버가 보내는 코드를 실행합니다. 같은 버전을 계속 쓰려면 [5.2.0 모듈](https://github.com/EKOHUB-Script/LiquidGlassUI/blob/v5.2.0/src/LiquidGlass.luau)이나 [Studio 패키지](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/download/v5.2.0/LiquidGlassUI-5.2.0.zip)를 사용하세요. Studio의 LocalScript는 `require`로 동작하며 [LoadStringEnabled](https://create.roblox.com/docs/reference/engine/classes/ServerScriptService)는 꺼 두면 됩니다.

## 필요한 예제 찾기

| 만들고 싶은 기능 | 참고할 파일 |
| --- | --- |
| 알림과 워터마크를 만드는 전체 예제 | [Example.luau](../../examples/ko/Example.luau) · [English](../../examples/Example.luau) |
| 영상에 나오는 설정 창 | [Settings.client.luau](../../examples/ko/Settings.client.luau) |
| 스위치, 색상 선택기, 검색 가능한 다중 선택 | [컨트롤과 콜백](api.md#컨트롤) |
| 즐겨찾기 고정과 단축키 변경 | [즐겨찾기와 단축키](api.md#즐겨찾기와-단축키) |
| 테마와 플레이어별 설정 저장 | [프로필](api.md#프로필) · [선택형 서버 스크립트](../../extras/GlassProfiles.server.luau) |
| 현재 쓰는 Frame에 유리 효과만 추가 | [렌즈 붙이기](api.md#렌즈-붙이기) |

유리 설정 예제는 **오른쪽 Shift**로 창을 엽니다. 알림 예제는 **왼쪽 Alt**로 창을 열고 **E**로 알림을 켜거나 끕니다. **N**은 알림 미리 보기, **K**는 두 예제에서 공통으로 쓰는 즐겨찾기 키입니다.

<details>
<summary>기기와 저장 범위</summary>

- 굴절은 3D 장면에 적용됩니다. 다른 ScreenGui는 휘지 않습니다. Roblox는 [모바일에서 Glass 굴절을 지원하지 않습니다](https://create.roblox.com/docs/reference/engine/enums/Material). `Renderer = "Flat"`으로 2D 모드를 고를 수 있습니다.
- 로고와 아이콘 도형, Roblox 내장 효과음 경로를 모듈에 포함했습니다. 체험용 맵에는 HTTP 권한이 필요 없습니다. [서버 저장](api.md#프로필)을 연결하기 전에는 같은 세션 안에서만 설정이 유지됩니다.
- 예제는 한국어와 영어로 제공됩니다. 5.2의 내장 관리자 문구와 기본 테마 이름, 일부 시스템 알림은 한국어입니다.

</details>

[직접 빌드 및 테스트](../build.md) · [버그 신고](https://github.com/EKOHUB-Script/LiquidGlassUI/issues/new?template=bug_report.yml) · [사용 조건](../../LICENSE)

라이브러리 원본을 프로젝트에 포함하고 공개 API를 통해 창과 콘텐츠를 꾸밀 수 있습니다. 재배포에 관한 내용은 [사용 조건](../../LICENSE)을 확인하세요.
