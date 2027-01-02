# 설치

macOS 14 이상, Apple silicon(M1 이상) Mac에서 돌아가요.

1. [최신 릴리스](https://github.com/Jonghakseo/eokkae/releases/latest)에서 `Eokkae-버전.dmg`를 받아 Eokkae를 Applications 폴더로 옮겨요.
2. 앱을 열고 카메라 접근을 허용해요. Eokkae 창이 열려요.
3. 바르게 앉아 **보정 시작**을 누르고 5초간 그대로 있어요.

카메라를 옮기면 다시 보정하세요. 책상이나 의자를 바꿔 가며 쓴다면 **지금 자세** 화면 오른쪽 위의 프리셋 메뉴에서 자리마다 기준 자세를 만들어 이름을 붙이고 골라 쓸 수 있어요.

카메라 화면은 흐리게 가려져 있고, **보기**를 누르면 또렷하게 보여요. 마지막에 고른 대로 유지되고, 오른쪽 위 **가리기**로 다시 가릴 수 있어요.

창을 닫아도 Eokkae는 계속 자세를 봐요. 메뉴바의 Eokkae 아이콘을 누르면 창이 다시 열리고, 오른쪽 버튼으로 누르면 일시정지와 종료가 있는 메뉴가 나와요.

## 업데이트

새 버전이 나오면 앱이 알려 줘요. 창의 **설정** 화면에서 **업데이트 확인** 버튼을 눌러 바로 확인할 수도 있어요. 업데이트해도 카메라 권한과 설정은 그대로예요.

DMG에서 바로 열면 Eokkae가 응용 프로그램 폴더로 옮길지 물어요. 옮겨야 업데이트를 받을 수 있어요.

0.2.1 이하에서 'Eokkae 이(가) 다운로드된 위치에서 실행 중인 경우에는 업데이트할 수 없습니다'가 뜨면, Eokkae를 종료하고 터미널에서 아래 명령을 실행한 뒤 다시 열어요.

```sh
xattr -dr com.apple.quarantine /Applications/Eokkae.app
```

## 지우기

Applications 폴더에서 Eokkae를 지워요. 설정과 기록까지 지우려면 아래 두 곳도 지워요.

- `~/Library/Preferences/dev.nookpi.eokkae.plist`
- `~/Library/Application Support/Eokkae/`

## 직접 빌드

명령줄 도구(Swift 5.10 이상)만 있으면 돼요.

```sh
make install   # 빌드해서 ~/Applications에 넣고 실행
make test
```

배포와 앱스토어 빌드는 [개발과 배포](development.md)를 보세요.
