# 심사 자료: 심사 메모, App Privacy, 연령 등급

## 심사 메모 (App Review Information > Notes)

심사관은 영어로 읽으니 아래 영어 글을 그대로 붙여 넣으세요. 로그인이 없으니 데모 계정은 "로그인 필요 없음"으로 두면 돼요. 연락처에는 실제로 연락받을 이름·전화·이메일을 넣으세요.

무엇을 설명하는지(한국어 요약):

- 카메라를 계속 켜 두는 이유: 자세가 이어지는지를 봐야 해서 실행 중에는 카메라가 켜져 있고, 메뉴바 앱이라 창을 닫아도 동작해요. 다른 앱이 카메라를 쓰는 동안은 카메라 설정을 건드리지 않고 판정을 쉬며 창에 그렇게 표시해요.
- 영상은 기기 안에서 Vision으로만 분석하고 저장·전송하지 않아요. 네트워크를 쓰지 않아요.
- 분석은 보통 1초에 한 번, 자리를 비우거나 저전력 모드면 2초에 한 번이에요. 화면이 잠기면 멈춰요.
- 처음 실행하면 카메라 권한을 묻고, 앱 창이 열려 보정을 안내해요.
- 로그인 시 실행은 사용자가 설정 화면에서 켤 때만 등록해요(지침 2.4.5(iii)).
- 설정 화면의 정보 카드에 건강 안내(진단·치료에 쓰지 말고, 통증이 있으면 의사와 상담)와 원작(MantisShrimp, MIT) 출처를 밝혀요.
- 시험 방법: 보정 → 고개를 앞으로 내밀기 → 메뉴바 아이콘 변화와 배너 확인. 기다리기 어려우면 알림 화면에서 '알림까지'를 30초로.

```
Eokkae is a menu bar app (no Dock icon) that watches the user's posture through the Mac's camera and alerts them when they keep slouching or craning their neck toward the screen.

Camera use
- The camera stays on while monitoring is running, because the app has to see whether a poor posture continues over time. The user can pause it with the switch at the bottom of the window's sidebar or from the menu bar icon's right-click menu (일시정지 = Pause), and it pauses by itself while the screen is locked or asleep. While another app (a video call, for example) uses the camera, Eokkae does not change the camera's format or frame rate and stops judging posture until that app is done; the window says so (다른 앱이 카메라를 쓰고 있어요 = Another app is using the camera).
- Frames are analysed on the device only, with Apple's Vision framework (body and face landmarks), normally once per second (once every two seconds when nobody is in view or in Low Power Mode). No image or video is ever saved or transmitted. The app makes no network connections at all and collects no data.

First launch
1. macOS asks for camera access, and the app window opens on its first pane, 지금 자세 (Posture now), with the live camera.
2. Sit up straight in front of the camera with your shoulders in view and click 보정 시작 (Start calibration) on the camera picture. Hold still for 5 seconds. This saves the reference posture.
3. The window can be closed; Eokkae keeps running in the menu bar. A click on the menu bar icon opens the window again, and a right click shows a short menu (open, pause, quit).

How to test
1. After calibrating, lean your head forward toward the screen. The menu bar icon turns from a green upright figure to an orange forward-leaning one.
2. To see the alert banner sooner, open the window's 알림 (Alerts) pane and set 알림까지 (Alert after) to 30초 (30 seconds). Keep the poor posture for about 40 seconds (a posture counts as poor after 10 seconds, then 30 seconds of it trigger the alert); a banner with the live camera image and a hint appears at the top of the screen, and an alert sound plays (chosen under 거북목 알림음 in the same pane; clicking a sound plays it).
3. Sit up again: the banner turns green and says 잘하셨어요! (Well done!).
4. The 통계 (Statistics) pane shows the posture history kept on the device; 초기화… there deletes it.
5. The 설정 (Settings) pane shows the credits and the health notice under 정보 (About); 개인정보 처리방침 (Privacy Policy) there opens the privacy policy in the browser. Eokkae 종료 (Quit Eokkae) is at the bottom of that pane.

Other notes
- 로그인 시 실행 (Launch at Login) is off by default and is registered with SMAppService only when the user turns it on in the 설정 (Settings) pane.
- Eokkae is an everyday tool for posture habits and makes no diagnostic or treatment claims. The 설정 (Settings) pane and the description tell users to keep it out of diagnosis and treatment and to see a doctor for pain.
- Eokkae is based on the open-source app MantisShrimp by Vitalii Elenhaupt (MIT License), credited in the 설정 (Settings) pane. The source code is public: https://github.com/Jonghakseo/eokkae
- The user interface is in Korean.
```

## App Privacy (앱 개인정보 보호)

App Store Connect > 앱 개인정보 보호에서 **데이터를 수집하지 않음(Data Not Collected)** 항목을 고르세요.

근거(Apple 정의로 "수집"은 앱 밖, 즉 개발자나 제3자가 데이터에 접근할 수 있게 기기 밖으로 보내는 것을 뜻해요):

| 질문 | 답 | 이유 |
| --- | --- | --- |
| 이 앱에서 데이터를 수집합니까? | 아니요 | 카메라 영상·자세 기록·설정은 모두 기기 안에서만 처리·저장하고, 앱스토어판은 네트워크를 쓰지 않아요. |
| 추적(Tracking) | 하지 않음 | 광고·분석 SDK가 없어요. |
| 개인정보 처리방침 URL | `https://github.com/Jonghakseo/eokkae/blob/main/docs/privacy.md` | |

앱에 서드파티 SDK가 없어요(앱스토어판에는 Sparkle도 없어요). 앱 자체의 개인정보 보호 매니페스트 `scripts/PrivacyInfo.xcprivacy`를 두 판 모두 `Contents/Resources/`에 넣어요: 추적 안 함, 추적 도메인 없음, 수집 데이터 없음, 그리고 이유를 밝혀야 하는 API(required reason API) 두 가지예요.

| API 범주 | 이유 코드 | 쓰는 곳 |
| --- | --- | --- |
| UserDefaults (`NSPrivacyAccessedAPICategoryUserDefaults`) | `CA92.1` 앱 자신의 설정 읽고 쓰기 | 설정과 기준 자세(`SettingsStore`) |
| 시스템 부팅 후 시간 (`NSPrivacyAccessedAPICategorySystemBootTime`) | `35F9.1` 앱 안 사건 사이의 시간 재기·타이머 | `ProcessInfo.systemUptime`으로 분석 간격, 알림음 반복, 카메라 설정 재적용 간격을 재요 |

파일 타임스탬프, 디스크 공간, 활성 키보드 API는 쓰지 않아요. 코드나 SDK가 바뀌면 이 표와 매니페스트를 함께 고치세요.

수출 규정(암호화): Info.plist에 `ITSAppUsesNonExemptEncryption = false`를 넣었으니 업로드할 때 따로 묻지 않아요. 앱은 암호화를 쓰지 않아요.

## 연령 등급 (Age Rating)

등급: **9+**(한국은 전체 이용가). App Store Connect의 질문지에 아래처럼 답했어요(질문 이름은 바뀔 수 있으니 실제 화면과 맞춰 보세요).

| 질문 | 답 |
| --- | --- |
| 폭력(만화·실사·사실적 폭력, 장기간 노출), 성적 콘텐츠·노출, 비속어·저속한 유머, 공포·호러 | 없음 |
| 알코올·담배·약물 사용 또는 언급, 도박·모의 도박, 경연·콘테스트 | 없음 |
| 의료 또는 치료 정보 | 없음 — 앱의 안내는 "턱을 당기세요" 같은 일반적인 자세 안내예요. |
| 건강·웰니스 주제 | 예 — 자세 습관을 다뤄요. 이 답 때문에 등급이 9+(한국은 전체 이용가)가 돼요. |
| 무제한 웹 접근(앱 안 웹 브라우저) | 아니요 — 개인정보 처리방침 링크는 앱 밖의 기본 브라우저로 열어요. |
| 사용자 생성 콘텐츠, 메시지·채팅, 광고 | 없음 |
| 자녀 보호 기능, 연령 확인 | 없음 |
| 어린이 카테고리(Made for Kids) | 아니요 |
