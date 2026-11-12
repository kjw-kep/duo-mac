# Duo Mac

아이폰 듀오를 90도로 접어 **위 화면은 맥 화면, 아래 화면은 키보드·트랙패드**로 쓰는 맥 원격 조작 웹앱(PWA).
맥에 내장된 화면 공유(VNC)를 웹소켓으로 중계해 아이폰 사파리에서 연다. 앱스토어 설치가 필요 없다.

## 구조

```
아이폰 (홈 화면 앱)  ──  웹소켓  ──  맥: server.py (websockify)  ──  화면 공유 (5900)
web/index.html                       start.sh 가 띄운다
```

| 파일 | 역할 |
|---|---|
| `web/index.html` | 앱 전체 (화면·키보드·트랙패드·한글 조합·연결). 파일 하나다 |
| `web/novnc/` | noVNC 1.6.0 의 `core`·`vendor` 만 (MPL 2.0, `LICENSE.txt` 참고) |
| `start.sh` | 서버 시작. 접속 주소를 알려 주고, 모니터 배치를 20초마다 `web/displays.json` 에 적는다 |
| `server.py` | websockify 에 진단 기록(`diag.log`)만 덧붙인 것 |
| `displays.swift` | 모니터 배치를 읽는 작은 프로그램 (`start.sh` 가 처음 한 번 빌드) |

## 설치 (맥)

1. 시스템 설정 → 일반 → 공유 → **화면 공유** 켜기. ⓘ → "VNC 사용자가 암호로 화면을 제어할 수 있음" 을 켜고 암호를 정한다.
2. 잠금 창 대신 지금 쓰는 화면이 보이게 한다 (한 번만):
   ```bash
   sudo defaults write /Library/Preferences/com.apple.RemoteManagement VNCAlwaysStartOnConsole -bool true
   ```
3. `./start.sh` — 처음에는 필요한 것을 스스로 설치한다 (Xcode 명령줄 도구 필요).
4. 로그인할 때 자동 실행: `~/Library/LaunchAgents/com.duomac.server.plist` 에 `start.sh` 를 등록한다.
   다시 시작: `launchctl kickstart -k gui/$(id -u)/com.duomac.server`
5. 밖에서 쓰려면 맥과 아이폰에 Tailscale 을 깔고 `tailscale serve --bg 6080` 로 https 주소를 만든다.

## 아이폰

사파리에서 `start.sh` 가 알려 준 주소를 열고 공유 → **홈 화면에 추가**. 처음 한 번 VNC 암호를 넣는다.
https 주소로 열어야 암호 기억, 클립보드 가져오기, 화면 꺼짐 방지가 된다.

## 조정값 (주소 뒤에 붙인다)

| 값 | 뜻 |
|---|---|
| `?split=52` | 접힌 선 위치(%) |
| `?speed=1.2` | 트랙패드 속도 |
| `?top=30` | 맥 화면 위쪽 여백(px) |
| `?yoff=5` | 키 판정 위치 보정(px) |
| `?debug` | 화면에 상태 줄 표시 + 기기 수치를 `diag.log` 에 기록 |
| `?selftest` | 자체 점검 (맥 연결 없이 로직 확인). `통과 ✓…` 가 나와야 한다 |
| `?demo` | 맥 없이 가짜 화면으로 배치·트랙패드 시험 |

## 기기에서 확인한 제약 (다시 시도하지 말 것)

- **맥 계정 로그인 방식(30번)은 쓰지 않는다.** http 에서는 브라우저가 막고, 써도 잠금 창을 피하지 못한다. VNC 암호 방식(2번)만 쓴다.
- **맥은 받은 글자를 한글 입력기에 넣지 않는다.** 그래서 아이폰 쪽에서 두벌식을 조합해 완성된 글자를 보낸다.
- **맥 커서는 화면 그림에 들어오지 않는다.** 흰 점을 직접 그린다.
- **시계 줄(위 82pt)의 터치는 웹앱에 오지 않는다.** 그 자리에는 보기만 하는 연결 상태를 둔다.
- **높이는 `innerHeight` 로 잡는다.** `black-translucent` 에서 CSS 100% 는 상태 줄만큼 짧다 (869 vs 951).
- **커버 화면의 왼쪽 빈칸(466 중 84)은 웹앱이 쓸 수 없다.** iOS 가 여백으로 알려 주지도 않는다.
- **아이폰은 이 로그인 창의 암호 저장을 제안하지 않는다.** 그래서 앱 저장소(localStorage)에 둔다 (https 에서만).
- **macOS 의 개인정보 허용 창은 원격 클릭을 받지 않는 것으로 보인다** (추정). 맥에서 직접 누른다.
- noVNC 의 비공개 기능(`rfb._sock`, `RFB.messages.*`, `_isSupportedSecurityType`)을 쓴다. noVNC 를 올릴 때 확인한다.

## 보안

- 화면 공유 암호가 유일한 문이다. `http://…:6080` 은 같은 와이파이 안에서 열린다. 남에게 나눠 줄 때는 Tailscale 로만 열리게 바꾼다.
- 기억한 암호는 아이폰의 앱 저장소에 평문으로 있다. 홈 화면 아이콘을 지우면 함께 지워진다.
