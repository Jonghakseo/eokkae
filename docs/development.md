# 개발과 배포

```sh
make build
make test
make test-appstore   # 같은 테스트를 앱스토어판(Sparkle 없음)으로 돌려요
make install   # 빌드해서 ~/Applications에 복사하고 실행
make dmg       # 배포용 DMG를 build/에 만들어요(임시 서명)
make appstore  # 앱스토어 제출용 pkg를 build/appstore/에 만들어요(아래 앱스토어판)
```

- `open ~/Applications/Eokkae.app --args --preview-alert`: 판정과 상관없이 경고 배너와 칭찬을 소리 없이 시연해요.
- `EOKKAE_HISTORY_DIR=/tmp/check build/Eokkae.app/Contents/MacOS/Eokkae`: 다른 기록 폴더와 별도 설정으로 실행해서, 실제 기록과 설정을 건드리지 않고 확인할 수 있어요.
- Eokkae는 한 번에 하나만 실행돼요. 위 두 명령은 설치된 앱이 켜져 있으면 무시되거나 바로 끝나니, 메뉴바 아이콘을 오른쪽 버튼으로 눌러 **종료**로 먼저 끄고 실행하세요.

## 배포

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

### 업데이트 서명 키

업데이트 파일은 EdDSA 키로 서명하고, 앱은 그 키로 서명된 업데이트만 설치해요. 개인키는 이 Mac의 로그인 키체인에 `eokkae` 계정으로만 있고(같은 Mac의 다른 앱 키와 따로), 공개키는 `scripts/sparkle-public-key.txt`에 있어요.

**개인키를 잃으면 이미 설치한 사람들에게 더는 업데이트를 보낼 수 없어요.** 꼭 백업해 두세요.

```sh
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account eokkae -x eokkae-sparkle-key   # 개인키를 파일로 내보내요
# 파일을 비밀번호 관리자 같은 안전한 곳에 보관한 뒤 지우세요
rm eokkae-sparkle-key
# 다른 Mac에서 쓰려면: generate_keys --account eokkae -f eokkae-sparkle-key
```

### Developer ID 서명과 공증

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

## 앱스토어판

DMG판과 같은 소스에서 빌드 변형으로 만들어요. 제출 순서와 스토어 자료는 [docs/appstore](appstore/README.md)에 있어요.

| | DMG판 (`make app`, `make dmg`, `make release`) | 앱스토어판 (`APP_STORE=1 make app`, `make appstore`) |
| --- | --- | --- |
| 업데이트 | Sparkle로 GitHub에서 | Mac App Store가 해요. Sparkle 코드·프레임워크가 아예 없어요(심사 지침 2.4.5). |
| 설정 화면 | 업데이트 확인·자동 확인 있음 | 업데이트 항목 없음 |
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

`make appstore`는 앱을 샌드박스·카메라·App ID entitlements로 서명하고 프로필을 넣은 뒤, `build/appstore/Eokkae-버전.pkg`를 만들어요. Sparkle 흔적, Info.plist, 서명, pkg 내용까지 검사해요. 업로드는 따로 하는데, 방법(Transporter 또는 `xcrun altool --upload-app`)은 스크립트가 끝에 알려 주고 [제출 체크리스트](appstore/checklist.md)에도 있어요. 버전 규칙은 DMG 릴리스와 같아요(태그에서 버전, 커밋 수에서 빌드 번호).
