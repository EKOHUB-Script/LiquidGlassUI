[Liquid Glass UI](../README.md) · [한국어 빌드 방법](#직접-빌드하기) · [Release files](https://github.com/EKOHUB-Script/LiquidGlassUI/releases/tag/v5.2.0)

# Build the Studio files

Run the following from the repository root with Node.js 20 or newer. The build uses only built-in modules. It reads local files and writes to `dist/`. It does not contact the loader URL.

```sh
node tools/build.cjs
```

| Output | Use |
| --- | --- |
| `LiquidGlassUI.rbxlx` | Open this place in Studio and press Play. Includes both demos, two languages and the icon browser. |
| `LiquidGlass.rbxmx` | Insert into ReplicatedStorage. The ModuleScript is named `LiquidGlass`. |
| `LiquidGlass.luau` | Plain source of the same ModuleScript. |
| `en/` and `ko/` | Each contains two LocalScripts that require the module, plus a self-contained `QuickStart.client.luau`. Run one example at a time. |
| `GlassProfiles.server.luau` | Optional [server storage](api.md#profiles). The demo place does not install it. |
| `Smoke.client.luau` | [Installation test](../tests/Smoke.client.luau) for the local ModuleScript. |
| `SHA256SUMS` | SHA-256 for the other package files. Where available, run `sha256sum -c SHA256SUMS` inside `dist/`. |

The repository's [notification example](../examples/Example.luau) starts with a hosted import. The build replaces that line with a local `require` and checks the generated scripts and Roblox XML for remote loaders. A build error leaves previous output in place. Only use the files after a successful build.

## Check the installation

1. In a blank Studio place, insert `LiquidGlass.rbxmx` into `ReplicatedStorage`.
2. Paste `Smoke.client.luau` into a LocalScript in `StarterPlayer → StarterPlayerScripts`. Press **Play**. The Output window should show `Liquid Glass UI 5.2.0 | Smoke test passed`. Remove the test when finished.
3. For a visual check, open `LiquidGlassUI.rbxlx`, press **Play** and move the window over the blue ring. Compare **Background blur** at 0% and 90%. Check the star, **K**, the language selector and the second example. Press **N** to preview a notification there.

The automated test uses flat rendering and in-memory profiles. Test refraction on your target devices and check persistence in your own published experience separately.

---

# 직접 빌드하기

Node.js 20 이상에서 저장소의 최상위 폴더를 열고 아래 명령을 실행하세요. 별도 패키지 설치나 로그인 없이 로컬 파일로 `dist/`를 만듭니다.

```sh
node tools/build.cjs
```

- **맵 열기** — `LiquidGlassUI.rbxlx`를 Studio에서 열고 플레이를 누르세요. 파란 고리 위로 창을 옮겨 배경 흐림 0%와 90%를 비교하세요. 별 버튼과 **K** 키를 눌러 보고 체험실에서 예제를 바꾼 뒤 **N**으로 알림을 띄워 보세요.
- **모듈 설치** — 빈 맵의 `ReplicatedStorage`에 `LiquidGlass.rbxmx`를 가져오세요. `LiquidGlass.luau`는 같은 모듈의 소스입니다. `ko/` 또는 `en/`에서 설정 창과 알림 예제 중 하나를 골라 `StarterPlayer → StarterPlayerScripts`의 LocalScript에 붙여 넣습니다. `QuickStart.client.luau`는 모듈을 따로 설치할 필요가 없습니다.
- **설치 확인** — 모듈이 있는 빈 맵에서 예제 대신 [Smoke.client.luau](../tests/Smoke.client.luau)를 실행하세요. 출력에 `Liquid Glass UI 5.2.0 | Smoke test passed`가 보이면 검사에 성공한 것입니다. 검사를 마치면 테스트 스크립트를 제거하세요.
- **저장과 화면 확인** — 자동 검사는 평면 모드와 메모리 저장으로 동작합니다. 굴절은 실제 대상 기기에서 확인하세요. 맵에 [서버 저장](ko/api.md#프로필) 스크립트는 설치되어 있지 않습니다. 재접속 후 복원 여부는 게시한 게임에서 따로 확인하세요.

빌드할 때 [알림 예제](../examples/ko/Example.luau)의 첫 줄을 로컬 `require`로 바꾸고, 만들어진 Luau 파일과 Roblox XML에 원격 로더가 남지 않았는지 검사합니다. 파일별 SHA-256은 `SHA256SUMS`에 있습니다. 빌드 오류가 나면 이전 파일이 남을 수 있으니 성공 메시지를 확인한 뒤 사용하세요.
