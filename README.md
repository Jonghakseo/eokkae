<div align="center">
  <img src="docs/icon.png" width="128" alt="Eokkae 아이콘">
  <h1>Eokkae (어깨)</h1>
  <p>거북목이 이어지면 소리로 알려 주는 Mac 메뉴바 앱</p>
</div>

Mac 카메라로 자세를 보고, 처음에 저장한 바른 자세에서 벗어난 채로 오래 있으면 배너와 소리로 알려 줘요. 분석은 Mac 안에서만 하고, 영상은 저장하지도 보내지도 않아요.

<p align="center"><img src="docs/figures.png" width="200" alt="메뉴바 아이콘: 바른 자세(초록)와 거북목(주황)"></p>

- 거북목, 구부정함, 고개 기울어짐, 한쪽 어깨 올라감, 화면 쪽으로 다가감을 잡아내요.
- 경고 배너에 지금 자세와 기준 자세를 겹쳐 보여 주고, 무엇을 고치면 되는지 알려 줘요.
- 50분 넘게 앉아 있으면 일어나라고 알려 줘요.
- 하루 동안 바른 자세였던 시간을 통계로 보여 줘요.
- 화상 회의 중처럼 다른 앱이 카메라를 쓰면 그동안 쉬어요.

자세 습관용 도구예요. 통증이 있으면 전문가와 상담하세요.

## 설치

macOS 14 이상, Apple silicon(M1 이상) Mac에서 돌아가요.

1. [최신 릴리스](../../releases/latest)에서 `Eokkae-버전.dmg`를 받아 Eokkae를 Applications 폴더로 옮겨요.
2. 앱을 열고 카메라 접근을 허용해요.
3. 바르게 앉아 **보정**을 누르고 5초간 그대로 있어요.

새 버전이 나오면 앱이 알려 줘요. 메뉴에서 **업데이트 확인** 항목을 눌러 바로 확인할 수도 있어요. Mac App Store판도 준비 중이에요.

## 개인정보

- 저장하는 것은 설정, 기준 자세(어깨·눈·코·귀 위치), 1분 단위 자세 기록뿐이고 모두 Mac 안에 있어요. 통계 창에서 **초기화** 버튼으로 지울 수 있어요.
- 네트워크는 GitHub에서 새 버전을 확인할 때만 써요.

자세한 내용은 [개인정보 처리방침](docs/privacy.md)에 있어요.

## 직접 빌드

명령줄 도구(Swift 5.10 이상)만 있으면 돼요.

```sh
make install   # 빌드해서 ~/Applications에 넣고 실행
make test
```

배포와 앱스토어 빌드는 [docs/development.md](docs/development.md)를 보세요.

## 라이선스

Vitalii Elenhaupt의 [MantisShrimp](https://github.com/veelenga/mantis-shrimp)를 바탕으로 만들었어요. [MIT 라이선스](LICENSE)
