<div align="center">
  <img src="docs/icon.png" width="128" alt="Eokkae 아이콘">
  <h1>Eokkae (어깨)</h1>
  <p><strong>거북목 자세가 이어지면, 어깨가 먼저 알려 줘요.</strong></p>
  <p>Mac 카메라로 자세를 지켜보다가 거북목이나 구부정한 자세가 이어지면 소리와 배너로 알려 주는 메뉴바 앱이에요.</p>
  <p>모든 분석은 이 Mac 안에서만 하고, 영상은 저장하거나 어디로도 보내지 않아요.</p>
  <p>macOS 14 이상, Apple silicon Mac 전용이에요.</p>
</div>

> Eokkae는 자세 습관을 돕는 생활 도구예요. 질병의 진단·치료·예방에는 쓰지 말고, 통증이 있으면 전문가와 상담하세요.

## 무엇을 알려 주나요

처음에 저장한 **내 바른 자세(기준 자세)**와 비교해서 판정해요. 길이는 어깨 폭에 대한 비율로 재서, 카메라와의 거리가 달라도 결과가 같아요.

- **거북목 (머리 앞으로)**: 얼굴이 기준보다 화면에 가까워지거나 고개가 숙여졌어요.
- **구부정함 (머리 처짐)**: 머리가 어깨 쪽으로 내려앉았어요.
- **고개 기울어짐**: 고개가 왼쪽이나 오른쪽으로 기울었어요.
- **어깨 올라감**: 한쪽 어깨가 다른 쪽보다 올라갔어요.
- **화면 쪽으로 기울어짐**: 상반신 전체가 화면으로 다가갔어요.

카메라는 정면이든, 조금 옆이든, 낮은 곳이든 괜찮아요. 둔 자리에서 보정하면 그 각도가 기준이 돼요.

## 이렇게 알려 줘요

<p align="center"><img src="docs/figures.png" width="200" alt="메뉴바 아이콘: 바른 자세(초록)와 거북목(주황)"></p>

- **메뉴바 아이콘**: 바른 자세면 곧은 실루엣(초록), 문제가 있으면 머리가 앞으로 나온 실루엣(주황), 사람이 안 보이면 흑백이에요.
- **경고 배너**: 문제 자세가 10초 넘게 이어지면 문제로 세고, 정해 둔 시간(기본 1분)만큼 쌓이면 화면 위에 배너가 떠요.
  - 실시간 카메라 화면 위에 지금 자세를 점과 선으로, 보정할 때 자세를 흰 점선으로 겹쳐 보여 줘요.
  - "머리가 기준보다 18% 화면에 가까워요 · 턱을 당기고 머리를 뒤로 빼세요"처럼 무엇이 얼마나 벗어났는지 알려 줘요.
  - 배너를 클릭하면 알림을 잠시 꺼요. 자세 경고는 5분, 오래 앉음 경고는 10분 동안이에요.
- **거북목 알림음**: 거북목이나 구부정함 경고가 뜨면 고른 효과음이 울리고, 이어지면 1분마다 다시 울려요.
- **칭찬**: 경고 중에 자세를 고치면 배너가 초록으로 바뀌며 "잘하셨어요!"를 보여 주고 사라져요.
- **오래 앉아 있을 때**: 2분 넘게 쉬지 않고 50분 앉아 있으면 일어나라고 알려 줘요.
- **다른 앱이 카메라를 쓸 때**: 화상 회의처럼 다른 앱이 카메라를 쓰는 동안은 카메라 설정을 건드리지 않고 판정을 쉬어요. 메뉴의 상태 줄에 그렇게 표시돼요.

## 설치

Apple silicon(M1 이상) Mac 전용이에요. 앱은 arm64로만 빌드해서 Intel Mac에서는 실행되지 않아요.

Mac App Store판도 준비하고 있어요. 나오면 App Store에서 설치하고 업데이트할 수 있어요(아래 [앱스토어판](#앱스토어판)).

### 앱 파일(DMG)로 설치

1. [최신 릴리스](../../releases/latest)에서 `Eokkae-버전.dmg`를 내려받아 열고, Eokkae를 Applications 폴더로 끌어다 놓으세요.
2. Applications 폴더에서 Eokkae를 열어요. Developer ID로 서명하고 Apple 공증을 받은 앱이라, 처음 열 때 뜨는 '인터넷에서 다운로드한 앱' 확인 창에서 **열기**를 누르면 돼요.
3. 카메라 접근을 허용하면 카메라 창이 열려요. 카메라를 둘 자리에 놓고, 바르게 앉아 **보정**을 누른 뒤 5초간 그대로 있으세요.

### 소스에서 빌드

macOS 14 이상과 Swift 5.10 이상의 명령줄 도구가 필요해요(`make test`는 Swift Testing을 쓰므로 Swift 6 이상). Xcode는 없어도 돼요.

```sh
git clone <이 저장소 주소> eokkae
cd eokkae
make install   # 빌드해서 ~/Applications에 복사하고 실행해요
```

키체인에 Apple Development 인증서가 있으면 그걸로 서명해서, 다시 빌드해도 카메라 권한을 다시 묻지 않아요. 인증서가 없으면 임시(ad hoc) 서명이라 빌드할 때마다 권한을 다시 물어요.

## 메뉴

| 항목 | 하는 일 |
| --- | --- |
| 보정 (5초간 바른 자세 유지) | 지금 자세를 기준 자세로 저장해요. 카메라를 옮기면 다시 보정하세요. |
| 일시정지 / 다시 시작 | 감시를 멈추거나 다시 시작해요. |
| 판정 기준 | 느슨하게 / 보통(기본) / 엄격하게 중에서 얼마나 깐깐하게 볼지 정해요. |
| 알림까지 | 끄기 / 30초 / 1분(기본) / 2분 / 5분. 그 세 배 시간 안에 문제 자세가 이만큼 쌓이면 알려요. |
| 거북목 알림음 | macOS 기본 효과음 중에 고르거나 꺼요. 고르면 미리 들려줘요. |
| 배너 크기 | 작게 / 보통(기본) / 크게. 고르면 3초간 미리 보여 줘요. |
| 카메라 화면 | 세로(아래까지 보임, 기본) / 가로(넓게). 화면마다 기준 자세를 따로 저장해요. |
| 카메라… | 실시간 화면과 측정값, 한도를 보여 줘요. |
| 통계… | 오늘·7일·30일 동안 바른 자세 / 안 좋은 자세 / 부재중 시간을 보여 줘요. |
| Eokkae 정보 | 버전, 원작(MantisShrimp) 출처, 라이선스, 건강 안내를 보여 줘요. |
| 개인정보 처리방침 | [개인정보 처리방침](docs/privacy.md)을 브라우저로 열어요. |
| 업데이트 확인… | 새 버전이 있는지 지금 확인해요(DMG판만). |
| 업데이트 자동 확인 | 하루 한 번 새 버전을 확인할지 정해요(기본 켜짐, DMG판만). |
| 로그인 시 실행 | 로그인할 때 앱을 켜요. |

## 통계

하루를 5분 칸으로 나눠 바른 자세(초록), 안 좋은 자세(주황), 부재중(회색)으로 칠한 타임라인과, 누적 막대, 문제 자세별 시간을 보여 줘요. 누적 막대는 '오늘'이면 시간대별, 7일·30일이면 날짜별이에요. 부재중은 자리를 비웠거나 어깨가 화면에 안 보인 시간이에요. **통계 복사**를 누르면 같은 내용을 Markdown 표로 클립보드에 담아요.

## 업데이트

DMG판 이야기예요. 앱스토어판은 Mac App Store가 업데이트해요.

- 하루에 한 번 새 버전이 있는지 확인하고, 있으면 설치할지 물어본 뒤 고르면 설치해요.
- 다른 앱을 쓰는 중이면 창을 띄우지 않고, 메뉴 맨 위에 **새 버전 X.Y.Z 설치…**를 보여 주고 메뉴바 아이콘 오른쪽 위에 점을 찍어요. 그 항목을 누르면 설치 창이 떠요.
- 메뉴의 **업데이트 확인…**으로 바로 확인할 수 있고, **업데이트 자동 확인**을 끄면 하루 한 번 확인도 멈춰요.
- 배포하는 앱은 Developer ID로 서명하고 Apple 공증을 받아요. 그래서 업데이트한 뒤에도 카메라 권한과 **로그인 시 실행** 설정이 그대로 이어져요.

## 개인정보

자세한 내용은 [개인정보 처리방침](docs/privacy.md)에 있어요.

- 카메라 영상은 Apple Vision으로 이 Mac에서만 분석하고, 저장하거나 전송하지 않아요.
- DMG판은 업데이트를 확인할 때만 네트워크를 써요. GitHub에서 버전 목록(`appcast.xml`)을 받고, 새 버전을 설치할 때 그 파일을 내려받아요. 영상이나 자세 기록은 보내지 않고, Sparkle의 시스템 정보 전송(system profiling)도 쓰지 않아요. 메뉴에서 **업데이트 자동 확인**을 끄면 직접 확인할 때만 접속해요. 앱스토어판은 네트워크를 쓰지 않아요.
- 저장하는 것은 두 가지뿐이고 모두 이 Mac 안에 있어요.
  - 설정과 기준 자세(어깨·눈·코·귀의 위치 비율): `defaults read dev.nookpi.eokkae`
  - 1분마다 한 줄씩 쌓는 자세 기록: `~/Library/Application Support/Eokkae/history/`
  - 앱스토어판은 샌드박스 안에서 실행돼서 둘 다 `~/Library/Containers/dev.nookpi.eokkae/Data/Library/` 아래(`Preferences/`, `Application Support/Eokkae/history/`)에 있어요.
- 통계 창의 **초기화…**로 기록을 지울 수 있어요.

## 배터리

카메라는 가장 낮은 프레임 속도로 켜 두고, 자세는 1초에 한 번 확인해요. 1분 넘게 사람이 없거나 저전력 모드면 2초에 한 번 확인해요. 경고 배너가 떠 있는 동안은 썸네일이 부드럽도록 0.5초에 한 번(저전력 모드면 1초) 확인해요. 화면이 잠기거나 잠들면 멈춰요.

## 개발

```sh
make build
make test
make install   # 빌드해서 ~/Applications에 복사하고 실행
make dmg       # 배포용 DMG를 build/에 만들어요(임시 서명)
make appstore  # 앱스토어 제출용 pkg를 build/appstore/에 만들어요(아래 앱스토어판)
```

- `open ~/Applications/Eokkae.app --args --preview-alert`: 판정과 상관없이 경고 배너와 칭찬을 소리 없이 시연해요.
- `EOKKAE_HISTORY_DIR=/tmp/check build/Eokkae.app/Contents/MacOS/Eokkae`: 다른 기록 폴더와 별도 설정으로 실행해서, 실제 기록과 설정을 건드리지 않고 확인할 수 있어요.
- Eokkae는 한 번에 하나만 실행돼요. 위 두 명령은 설치된 앱이 켜져 있으면 무시되거나 바로 끝나니, 메뉴의 **종료**로 먼저 끄고 실행하세요.

### 배포

배포는 이 Mac에서 `make release`로 해요. 버전 태그를 단 커밋에서 실행하면 `build/release/`에 다음을 만들어요. 이때는 아무것도 올리지 않아요.

- `Eokkae-버전.dmg`: 처음 설치하는 사람용
- `Eokkae-버전.zip`: 앱이 업데이트할 때 내려받는 파일. 서명 키로 서명해요.
- `appcast.xml`: 앱이 새 버전을 확인하는 목록. 앱은 GitHub의 최신 릴리스에 올라간 이 파일을 읽어요.
- 각 파일의 `.sha256` 체크섬

```sh
# docs/releases/v0.2.1.md에 릴리스 노트(설치 방법, 바뀐 점)를 써서 커밋한 뒤
git tag -a v0.2.1 -m "Eokkae 0.2.1"
export CODESIGN_IDENTITY="Developer ID Application: 이름 (팀 ID)" NOTARY_PROFILE=eokkae-notary
make release             # 만들기만 해요
PUBLISH=1 make release   # 태그를 push하고, 위 파일로 GitHub 릴리스를 만들어요
```

- `PUBLISH=1`은 공증받은 빌드만 올려요(아래 Developer ID 서명과 공증). 그래야 내려받은 사람이 바로 열 수 있어요.
- 릴리스 페이지 본문은 태그 커밋의 `docs/releases/<태그>.md`를 써요. 파일이 없으면 GitHub가 커밋 목록으로 만들어요.

앱의 버전은 태그에서, 빌드 번호는 커밋 수(`git rev-list --count HEAD`)에서 정해요. 태그가 없는 커밋에서 빌드하면 `0.2.0-dev`처럼 표시돼요.

- 빌드 번호가 커밋 수라서, **main 기록을 squash나 rebase로 다시 쓰지 않아요.** 커밋 수가 줄면 빌드 번호도 줄고, Sparkle은 번호가 더 큰 빌드만 업데이트로 보여 줘서 아무도 새 버전을 받지 못해요.
- 그래서 `make release`는 빌드한 뒤 GitHub에 올라간 `appcast.xml`의 빌드 번호와 비교해, 새 번호가 그보다 크지 않으면 멈춰요. 아직 릴리스가 없으면(404) 통과해요. GitHub에 접속하지 못하면 멈추는데, 번호가 더 큰 게 확실할 때만 `SKIP_BUILD_NUMBER_CHECK=1`로 건너뛰세요.
- `PUBLISH=1`은 태그 커밋이 `origin/main`에 있어야 하고(앱의 개인정보 처리방침 링크가 main의 문서를 열어요), 같은 태그의 릴리스가 이미 있으면 멈춰요.

#### 업데이트 서명 키

업데이트 파일은 EdDSA 키로 서명하고, 앱은 그 키로 서명된 업데이트만 설치해요. 개인키는 이 Mac의 로그인 키체인에 `eokkae` 계정으로만 있고(같은 Mac의 다른 앱 키와 따로), 공개키는 `scripts/sparkle-public-key.txt`에 있어요.

**개인키를 잃으면 이미 설치한 사람들에게 더는 업데이트를 보낼 수 없어요.** 꼭 백업해 두세요.

```sh
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account eokkae -x eokkae-sparkle-key   # 개인키를 파일로 내보내요
# 파일을 비밀번호 관리자 같은 안전한 곳에 보관한 뒤 지우세요
rm eokkae-sparkle-key
# 다른 Mac에서 쓰려면: generate_keys --account eokkae -f eokkae-sparkle-key
```

#### Developer ID 서명과 공증

릴리스는 Apple Developer Program의 Developer ID 인증서로 서명하고 Apple 공증을 받아요. 그래서 처음부터 Gatekeeper를 통과해 바로 열리고, 업데이트해도 카메라 권한이 그대로예요. 인증서를 키체인에 넣고 공증 자격 증명을 한 번 저장해 두면, `make release`가 앱과 Sparkle 구성요소를 서명하고 ZIP과 DMG를 공증·스테이플까지 해요.

```sh
# App Store Connect API 팀 키로 저장(사용자 및 액세스 > 통합 > App Store Connect API)
xcrun notarytool store-credentials eokkae-notary --key <AuthKey_키ID.p8 경로> --key-id <키 ID> --issuer <발급자 ID>
# 또는 Apple ID와 앱 암호로 저장
xcrun notarytool store-credentials eokkae-notary --apple-id <Apple ID> --team-id <팀 ID>

CODESIGN_IDENTITY="Developer ID Application: 이름 (팀 ID)" NOTARY_PROFILE=eokkae-notary make release
```

만든 DMG는 이렇게 확인해요. `spctl`이 `accepted`와 `source=Notarized Developer ID`를, `stapler`가 `The validate action worked!`를 보여 주면 돼요.

```sh
spctl -a -vv -t open --context context:primary-signature build/release/Eokkae-버전.dmg
xcrun stapler validate build/release/Eokkae-버전.dmg
```

### 앱스토어판

DMG판과 같은 소스에서 빌드 변형으로 만들어요. 제출 순서와 스토어 자료는 [docs/appstore](docs/appstore/README.md)에 있어요.

| | DMG판 (`make app`, `make dmg`, `make release`) | 앱스토어판 (`APP_STORE=1 make app`, `make appstore`) |
| --- | --- | --- |
| 업데이트 | Sparkle로 GitHub에서 | Mac App Store가 해요. Sparkle 코드·프레임워크가 아예 없어요(심사 지침 2.4.5). |
| 메뉴 | 업데이트 확인·자동 확인 있음 | 업데이트 항목 없음 |
| 샌드박스 | 아님 | App Sandbox + 카메라 권한(`scripts/Eokkae-AppStore.entitlements`) |
| 설정·기록 위치 | `~/Library/Preferences`, `~/Library/Application Support/Eokkae` | `~/Library/Containers/dev.nookpi.eokkae/Data/Library/…` |
| 결과물 | `build/Eokkae.app`, DMG | `build/appstore/Eokkae.app`, `build/appstore/Eokkae-버전.pkg` |

번들 ID는 같지만 앱스토어판은 자기 컨테이너에만 저장하므로 **두 판의 설정과 기록은 공유되지 않아요.** 앱스토어판을 처음 켜면 다시 보정해야 해요. 둘이 동시에 실행될 수도 있어요(한 번에 하나만 실행하는 잠금 파일 위치가 달라서).

앱스토어판 빌드는 아이콘을 에셋 카탈로그(`Assets.car`)로도 넣어서 Xcode의 `actool`이 필요해요. DMG판은 지금처럼 명령줄 도구만 있으면 돼요.

```sh
APP_STORE=1 make app           # build/appstore/Eokkae.app: 이 Mac의 Apple Development 인증서로 서명해서 바로 실행돼요
DRY_RUN=1 make appstore        # 서명 정보 없이 pkg 구조만 만들어 검사해요(올리면 안 돼요)

# 가입 후, vX.Y.Z 태그를 단 깨끗한 커밋에서:
APP_STORE_TEAM_ID=<팀 ID> \
APP_STORE_SIGN_IDENTITY="Apple Distribution: 이름 (팀 ID)" \
APP_STORE_INSTALLER_IDENTITY="3rd Party Mac Developer Installer: 이름 (팀 ID)" \
APP_STORE_PROFILE=<내려받은 .provisionprofile 경로> \
make appstore
```

`make appstore`는 앱을 샌드박스·카메라·App ID entitlements로 서명하고 프로필을 넣은 뒤, `build/appstore/Eokkae-버전.pkg`를 만들어요. Sparkle 흔적, Info.plist, 서명, pkg 내용까지 검사해요. 업로드는 따로 하는데, 방법(Transporter 또는 `xcrun altool --upload-app`)은 스크립트가 끝에 알려 주고 [제출 체크리스트](docs/appstore/checklist.md)에도 있어요. 버전 규칙은 DMG 릴리스와 같아요(태그에서 버전, 커밋 수에서 빌드 번호).

## 만든 사람과 라이선스

Eokkae는 Vitalii Elenhaupt의 [MantisShrimp](https://github.com/veelenga/mantis-shrimp)를 바탕으로 만들었어요. 한국어 화면, 거북목 알림음, 카메라가 들어간 경고 배너와 칭찬, 하루 통계, 새 아이콘 등을 더했어요. 원작자와는 별도로 개발하는 프로젝트예요.

[MIT 라이선스](LICENSE)를 따라요.
