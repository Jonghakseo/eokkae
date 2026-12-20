# Mac App Store 제출 체크리스트

Apple Developer Program에 가입한 뒤 이 순서대로 하면 돼요. 빌드와 패키징은 `make appstore`가 하고, 올리는 일과 심사 제출은 사람이 해요.

## 0. 가입 전에 끝내 둘 것

- [ ] 이 브랜치(앱스토어판 준비)를 main에 합치고 GitHub에 올리기. 앱의 설정 화면과 App Store Connect가 가리키는 `https://github.com/Jonghakseo/eokkae/blob/main/docs/privacy.md`가 열려야 해요.
- [ ] `DRY_RUN=1 make appstore`가 이 Mac에서 끝까지 되는지 확인.
- [ ] 스크린샷 준비([screenshots.md](screenshots.md)).

## 1. Apple Developer Program 가입

- [ ] https://developer.apple.com/programs/enroll/ 에서 개인(Individual)으로 가입(연 99달러). 승인까지 하루~이틀 걸릴 수 있어요.
- [ ] App Store Connect > 비즈니스에서 **유료 앱 계약**을 맺기(계정 소유자). 유료 앱이라 필요해요. 한국에 사는 개발자는 다음을 준비해요.
  - 법인 정보 업데이트(휴대폰 인증) 뒤 계약 동의
  - 은행 계좌, 미국 세금 양식(W-8BEN)
  - 한국 세금 양식: 사업자등록번호와 90일 안에 뗄 영문 사업자등록증명
- [ ] 비즈니스 > 규정 준수 두 가지. Apple의 규정 준수 검토는 평일에만 진행돼요.
  - **EU 디지털서비스법**: 유료 앱은 거래자(trader)로 신고해요. 주소·전화·이메일이 EU 앱스토어에 공개되고, 이메일·전화 인증과 서류 제출도 해야 해요.
  - **대한민국 전자상거래법**: 한국 앱스토어에 공개할 연락 이메일을 인증하고, 사업자등록번호를 넣어요.
- [ ] (권장) [App Store Small Business Program](https://developer.apple.com/app-store/small-business-program/) 가입: 수수료가 30%에서 15%로 내려가요. 유료 앱 계약을 맺은 뒤 계정 소유자가 신청해요.
- [ ] 계정 > 멤버십 세부 정보에서 **팀 ID**(10자) 확인 → `APP_STORE_TEAM_ID`.

## 2. 인증서·식별자·프로필 (developer.apple.com/account > Certificates, Identifiers & Profiles)

- [ ] **App ID**: Identifiers > + > App IDs > App. 설명 `Eokkae`, 번들 ID **Explicit** `dev.nookpi.eokkae`. Capabilities는 아무것도 켜지 않아요(샌드박스·카메라는 entitlements로 충분해요).
- [ ] **Apple Distribution 인증서**: Certificates > + > Apple Distribution. 키체인 접근 > 인증 기관에서 인증서 요청(CSR)을 만들어 올리고, 받은 `.cer`를 더블클릭해 설치. Xcode > Settings > Accounts > Manage Certificates에서 만들어도 돼요.
  - 이름 확인: `security find-identity -v -p codesigning` → `"Apple Distribution: 이름 (팀 ID)"` → `APP_STORE_SIGN_IDENTITY`
- [ ] **Mac Installer Distribution 인증서**: Certificates > + > Mac Installer Distribution. 같은 방법으로 설치.
  - 이름 확인: `security find-identity -v` → `"3rd Party Mac Developer Installer: 이름 (팀 ID)"` 또는 `"Mac Installer Distribution: …"` → `APP_STORE_INSTALLER_IDENTITY`
- [ ] **프로비저닝 프로필**: Profiles > + > Distribution > **Mac App Store Connect**. App ID `dev.nookpi.eokkae`, 위 Apple Distribution 인증서를 골라 만들고 내려받기 → 그 경로가 `APP_STORE_PROFILE`.

## 3. App Store Connect에 앱 만들기

- [ ] 앱 > + > 신규 앱: 플랫폼 macOS, 이름·기본 언어(한국어)·번들 ID(`dev.nookpi.eokkae`)·SKU는 [metadata.md](metadata.md)대로.
- [ ] 앱 정보: 부제, 카테고리, 개인정보 처리방침 URL, 규제 대상 의료기기 아님.
- [ ] 앱 개인정보 보호: "데이터를 수집하지 않음"([review.md](review.md)).
- [ ] 연령 등급 질문지([review.md](review.md)).
- [ ] 가격 및 사용 가능 여부: $2.99(미국 기준). 판매 국가는 중국 본토를 빼고 전부예요. 중국 본토는 ICP 등 별도 인허가가 필요해요.

## 4. 빌드하고 패키지 만들기

```sh
git tag -a v1.0.0 -m "Eokkae 1.0.0"      # 아직 태그가 없다면. DMG 릴리스와 같은 태그를 써요.
APP_STORE_TEAM_ID=ABCDE12345 \
APP_STORE_SIGN_IDENTITY="Apple Distribution: 이름 (ABCDE12345)" \
APP_STORE_INSTALLER_IDENTITY="3rd Party Mac Developer Installer: 이름 (ABCDE12345)" \
APP_STORE_PROFILE=~/Downloads/Eokkae_Mac_App_Store.provisionprofile \
make appstore
```

- [ ] `build/appstore/Eokkae-버전.pkg`가 생겼는지 확인. 스크립트가 Sparkle이 없는지, 샌드박스·카메라·App ID entitlements, 프로필, 아이콘, 버전, 설치 서명까지 검사해요.
- 버전은 태그(`vX.Y.Z`)에서, 빌드 번호는 커밋 수에서 정해요. App Store Connect는 같은 버전에 같은 빌드 번호를 두 번 받지 않으니, 고쳐서 다시 올릴 때는 고친 커밋에 새 버전(예: `v1.0.1`)을 태그하세요. 이미 낸 태그는 옮기지 마세요.

## 5. 올리기

둘 중 하나로 올려요(Apple 문서 "Upload builds"가 안내하는 방법이에요).

- [ ] **Transporter**(Mac App Store에서 무료): 개발자 Apple ID로 로그인 → pkg를 끌어다 놓기 → 전송(Deliver).
- [ ] 또는 **altool + App Store Connect API 키**: App Store Connect > 사용자 및 액세스 > 통합 > App Store Connect API에서 키를 만들고 `AuthKey_<키 ID>.p8`를 `~/.appstoreconnect/private_keys/`에 두기.

  ```sh
  xcrun altool --validate-app -f build/appstore/Eokkae-1.0.0.pkg -t macos --apiKey <키 ID> --apiIssuer <발급자 ID>
  xcrun altool --upload-app   -f build/appstore/Eokkae-1.0.0.pkg -t macos --apiKey <키 ID> --apiIssuer <발급자 ID>
  ```

- [ ] 처리 완료 메일을 기다리기(보통 수십 분). 문제가 있으면 메일로 ITMS 오류가 와요.

## 6. (권장) TestFlight로 시험

- [ ] App Store Connect > TestFlight에서 내부 테스터(본인)를 추가하고, Mac의 TestFlight 앱으로 설치.
- [ ] 샌드박스판에서 확인: 카메라 권한 창 → 보정 → 경고 배너·알림음 → 통계·초기화 → 로그인 시 실행 켜고 재로그인 → 화면 잠금 후 일시정지·재개 → 설정 화면의 정보·개인정보 처리방침.
- 주의: 앱스토어판은 DMG판과 설정·기록을 공유하지 않아서 처음부터 다시 보정해야 해요. 둘을 동시에 켜면 카메라를 나눠 써요.

## 7. 심사 제출

- [ ] 앱 > macOS 앱 > 버전: 스크린샷, 프로모션 텍스트, 설명, 키워드, 지원 URL, 저작권([metadata.md](metadata.md)).
- [ ] 빌드 선택(올린 빌드).
- [ ] 앱 심사 정보: 로그인 필요 없음, 연락처, 메모([review.md](review.md)의 영어 글).
- [ ] 출시 방법: 수동 출시를 권장(승인 뒤 직접 출시).
- [ ] 심사에 제출.
- [ ] 출시 기념 무료 이벤트: 가격 및 사용 가능 여부 > 가격 일정 > + > **임시 가격 변경**으로 기간을 정해 무료를 골라요(최대 1년). 끝나면 원래 가격으로 돌아가요. 유료 앱 계약을 맺고 심사에 낸 뒤에 예약할 수 있어요.

## 거절됐을 때 먼저 볼 곳

- 2.4.5: 샌드박스·자체 업데이트 — 앱스토어판에 Sparkle 흔적이 없는지 `make appstore`의 검사 결과를 보세요.
- 5.1.1: 개인정보 처리방침 링크가 열리는지(main에 `docs/privacy.md`가 있는지).
- 1.4.1: 설명·스크린샷 문구에 의료 효과를 약속하는 표현이 없는지.
- 4.1: 원작 출처 표기(앱 정보 창, 설명).
- 2.3.x: 스크린샷이 실제 화면인지, 이름·설명이 앱과 맞는지.
