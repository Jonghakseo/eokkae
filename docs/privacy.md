# Eokkae 개인정보 처리방침

시행일: 2026년 12월 19일

Eokkae(어깨)는 Mac 카메라로 자세를 살펴 거북목이나 구부정한 자세가 이어지면 알려 주는 macOS 메뉴바 앱이에요. 이 문서는 앱이 어떤 정보를 다루고, 어디에 두고, 어떻게 지울 수 있는지 설명해요. Mac App Store판과 GitHub에서 받는 DMG판 모두에 해당하고, 두 판이 다른 부분은 따로 적었어요.

## 한눈에 보기

- 카메라 영상은 이 Mac 안에서만 분석하고, 저장하거나 어디로도 보내지 않아요.
- 개발자를 포함해 누구도 앱을 통해 사용자의 정보를 받지 않아요. 계정, 광고, 분석(애널리틱스), 충돌 보고 도구가 없어요.
- 앱이 저장하는 것은 설정, 기준 자세 좌표, 1분 단위 자세 기록뿐이고 모두 이 Mac 안에 있어요.
- Mac App Store판은 네트워크를 전혀 쓰지 않아요. DMG판은 업데이트를 확인할 때만 GitHub에 접속해요.

## 카메라

- 카메라는 자세를 살피는 데만 써요. macOS가 처음에 카메라 접근 허용 여부를 묻고, 시스템 설정 > 개인정보 보호 및 보안 > 카메라에서 언제든 끌 수 있어요.
- 영상은 Apple의 Vision 프레임워크로 이 Mac에서만 분석해요. 보통 1초에 한 번 어깨·눈·코·귀의 위치를 찾고, 그 위치로 자세를 판정해요.
- 영상과 사진은 파일로 저장하지 않고, 네트워크로 보내지도 않아요. 앱 창이나 경고 배너에 나오는 화면은 그 순간에만 보여 주고 바로 버려요.
- Vision으로는 몸의 몇몇 지점 위치만 찾아요. 얼굴을 알아보거나 사람을 식별하는 기능은 쓰지 않아요.
- 다른 앱(화상 회의 등)이 카메라를 쓰는 동안은 그 앱의 카메라 설정을 바꾸지 않고 자세 판정을 쉬어요. 앱 창의 **지금 자세** 화면에 그렇게 표시해요.

## 저장하는 정보

모두 이 Mac 안에만 저장하고, 앱 밖으로 내보내지 않아요.

| 무엇을 | 내용 |
| --- | --- |
| 설정 | 판정 기준, 알림까지 걸리는 시간, 알림음, 배너 크기, 카메라 화면(세로·가로), 창의 카메라 화면을 가릴지 |
| 기준 자세 | 보정할 때 저장한 어깨·눈·코·귀의 화면 속 위치(비율 좌표)와, 그로부터 계산한 자세 수치. 모두 숫자예요. 프리셋마다 하나씩, 직접 지은 이름과 함께 저장해요. |
| 자세 기록 | 1분마다 한 줄씩: 그 1분 동안 바른 자세, 문제 자세(종류별), 부재중, 판정할 수 없었던 시간이 각각 몇 초였는지. **통계** 화면이 이 기록으로 그래프를 그려요. |

저장 위치는 판마다 달라요.

| | 설정·기준 자세 | 자세 기록 |
| --- | --- | --- |
| DMG판 | `~/Library/Preferences/dev.nookpi.eokkae.plist` (`defaults read dev.nookpi.eokkae`) | `~/Library/Application Support/Eokkae/history/` |
| Mac App Store판 | `~/Library/Containers/dev.nookpi.eokkae/Data/Library/Preferences/dev.nookpi.eokkae.plist` | `~/Library/Containers/dev.nookpi.eokkae/Data/Library/Application Support/Eokkae/history/` |

Mac App Store판은 macOS의 앱 샌드박스 안에서 실행돼서 자기 컨테이너 폴더에만 저장해요. 그래서 두 판은 설정과 기록을 서로 공유하지 않아요.

그 밖에 macOS가 관리하는 정보로, **로그인 시 실행**을 켜면 그 설정이 macOS의 로그인 항목에 등록되고, DMG판은 업데이트를 마지막으로 확인한 시각 같은 업데이트 설정을 위 설정 파일에 함께 저장해요.

**통계** 화면에서 **통계 복사**를 누르면 통계를 표로 만들어 클립보드에 담아요. 누를 때만 그렇게 하고, 붙여 넣을 곳은 사용자가 정해요.

## 네트워크와 제3자 제공

- 앱이 수집한 정보를 제3자에게 제공하거나 판매하지 않아요. 애초에 개발자에게도 보내지 않아요.
- **Mac App Store판**: 네트워크를 쓰지 않아요. 업데이트는 Mac App Store가 해요. **설정** 화면의 **개인정보 처리방침**, **라이선스**, **MantisShrimp** 링크를 누르면 그 페이지를 기본 브라우저로 열어요(브라우저가 GitHub에 접속해요).
- **DMG판**: 새 버전 확인에 [Sparkle](https://sparkle-project.org)을 써요. 하루에 한 번(또는 **설정** 화면에서 **업데이트 확인** 버튼을 누를 때) GitHub에서 버전 목록(`appcast.xml`)을 받고, 새 버전을 설치하기로 하면 그 파일을 GitHub에서 내려받아요. 이때 GitHub로 가는 정보는 여느 웹 요청에나 담기는 IP 주소와, 앱 이름·버전이 담긴 요청 헤더(User-Agent)예요. 영상, 자세 기록, 설정은 보내지 않고, Sparkle의 시스템 정보 전송(system profiling)도 쓰지 않아요. **설정** 화면에서 **업데이트 자동 확인**을 끄면 직접 확인할 때만 접속해요. GitHub가 이 요청을 어떻게 다루는지는 [GitHub 개인정보 처리방침](https://docs.github.com/site-policy/privacy-policies/github-general-privacy-statement)을 따라요.

## 지우는 방법

- **자세 기록**: **통계** 화면에서 **초기화** 버튼을 누르면 모든 기록을 지워요.
- **기준 자세**: 다시 **보정**하면 새 자세로 바뀌고, **지금 자세** 화면의 프리셋 메뉴에서 프리셋을 하나씩 지울 수 있어요(마지막 하나는 남아요).
- **전부**: 앱을 지우면 돼요.
  - Mac App Store판: 앱을 휴지통으로 옮긴 뒤, 위 표의 `~/Library/Containers/dev.nookpi.eokkae` 폴더(설정과 기록이 모두 여기 있어요)를 지우세요. macOS가 앱을 지울 때 이 폴더를 함께 지우지 않을 수 있어요.
  - DMG판: 앱을 휴지통으로 옮긴 뒤, 위 표의 설정 파일과 `~/Library/Application Support/Eokkae` 폴더를 지우세요. 터미널에서는 `defaults delete dev.nookpi.eokkae`와 `rm -rf ~/Library/Application\ Support/Eokkae`로 지울 수 있어요.

## 어린이

Eokkae는 누구의 개인정보도 수집하지 않으며, 만 14세 미만 어린이의 정보도 마찬가지예요.

## 바뀔 때

이 방침이 바뀌면 이 문서를 고치고 맨 위의 시행일을 바꿔요. 변경 내역은 이 저장소의 커밋 기록에서 볼 수 있어요.

## 문의

궁금한 점은 [GitHub 이슈](https://github.com/Jonghakseo/eokkae/issues)로 남겨 주세요.

---

## English summary

Effective December 19, 2026.

- **Camera**: video is analysed on this Mac only, with Apple's Vision framework, about once a second, to find the positions of the shoulders, eyes, nose and ears. Video and images are never saved or sent anywhere. No faces are recognised and no one is identified. While another app (a video call, say) uses the camera, Eokkae leaves the camera's settings alone and pauses judging posture.
- **Stored on this Mac only**: settings, the calibrated posture (landmark coordinates and the measurements derived from them, all numbers) and a per-minute posture log (seconds of good posture, of each posture issue, of absence). The DMG build keeps them in `~/Library/Preferences/dev.nookpi.eokkae.plist` and `~/Library/Application Support/Eokkae/`; the Mac App Store build, which runs in the App Sandbox, keeps them in `~/Library/Containers/dev.nookpi.eokkae/`. The two builds do not share them.
- **No collection, no sharing**: no accounts, ads, analytics or crash reporting. Nothing is sent to the developer or to any third party.
- **Network**: the Mac App Store build uses none. The DMG build contacts GitHub only to check for and download updates through Sparkle, sending only what any web request carries (IP address, a User-Agent with the app's name and version); Sparkle's system profiling is off. Turning off automatic update checks limits this to manual checks.
- **Deleting**: Statistics > 초기화… (Reset) deletes the posture log; to remove everything, delete the app and then the files listed above (`~/Library/Containers/dev.nookpi.eokkae` for the Mac App Store build), which macOS may leave behind.
- **Contact**: [GitHub issues](https://github.com/Jonghakseo/eokkae/issues).
