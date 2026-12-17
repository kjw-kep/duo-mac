# Duo Mac

폰을 **자기 맥의 화면·키보드·트랙패드**로 쓰는 원격 조작 웹앱(PWA). 아이폰 듀오는 90도로 접어 위아래로, 일반 폰은 세로·가로 모두 쓴다.
맥에 내장된 화면 공유를 웹소켓으로 중계해 아이폰 사파리에서 연다. 앱스토어 설치가 필요 없다.
화면 공유의 Apple 전용 기능(가벼운 압축, 모니터 선택, 실제 커서, 클립보드)은 noVNC-ARD 패치로 쓴다.

## 동료용: 처음 설치하기

1. 받은 폴더를 `~/duo-mac` 에 두고, 그 폴더에서 Claude Code 를 연다.
2. **"설치해줘"** 라고 말한다. 클로드가 `CLAUDE.md` 를 읽고 진행한다.
3. 중간에 화면 공유 켜기, 맥 암호 입력, Tailscale 로그인은 직접 한다. **맥 암호는 대화창에 적지 않는다.**

필요한 것: 맥(윈도우는 안 된다), 아이폰이나 안드로이드 폰, 본인 Tailscale 계정.

## Tailscale: 각자 자기 계정으로

- 각자 **본인 계정**으로 맥과 폰에 깐다. 계정이 서로 다르므로 동료끼리는 서로의 맥에 닿지 않는다.
- 회사 이메일로 가입하지 않는다. 같은 회사 도메인은 한 네트워크로 묶일 수 있고, 그러면 기본값으로 서로의 맥에 닿는다.
- 무료 요금제는 공식 안내상 비상업용이다. 업무에 쓸 때의 요금제는 각자 확인한다.
- 폰을 잃어버리면 바로 Tailscale 관리 화면에서 그 폰을 지우고 맥 암호를 바꾼다.
- 한 네트워크로 묶어 쓰게 되면 Access controls 를 이렇게 바꿔 각자 자기 기기에만 닿게 한다:
  ```json
  {"grants": [{"src": ["autogroup:member"], "dst": ["autogroup:self"], "ip": ["*"]}]}
  ```

## 구조

```
아이폰 (홈 화면 앱)  ──  웹소켓  ──  맥: server.py (websockify)  ──  화면 공유 (5900)
web/index.html                       start.sh 가 띄운다
```

| 파일 | 역할 |
|---|---|
| `web/index.html` | 앱 전체 (화면·키보드·트랙패드·한글 조합·연결). 파일 하나다 |
| `web/noVNC/` | noVNC 1.6.0 의 `core`·`vendor` 만 (MPL 2.0). noVNC-ARD 가 쓰는 판 그대로다 |
| `web/ard/` | [noVNC-ARD](https://github.com/peetinc/noVNC-ARD) 1.1.2 의 패치 층 (MPL 2.0, 소리 디코더는 LGPL). 고치지 않고 그대로 둔다 |
| `web/icon.svg`, `web/favicon.svg` | 앱 아이콘 원본(홈 화면용)과 단순 판(브라우저 탭용). `icon-*.png` 는 `qlmanage -t -s 1024 -o /tmp web/icon.svg` 로 뽑아 `sips -z` 로 줄인 것 |
| `setup.sh` | 동료 맥에 설치하고 점검한다. 여러 번 실행해도 된다. `web/team.txt` 를 만든다 |
| `web/team.txt` | 있으면 이 맥 안에서만 접속을 받고(밖에서는 Tailscale https 로만), 폰에 암호를 기억하지 않는다. 커밋하지 않는다 |
| `CLAUDE.md` | 동료의 클로드가 읽는 설치·문제 해결 안내 |
| `start.sh` | 서버 시작. 접속 주소를 알려 준다 |
| `server.py` | websockify 에 진단 기록(`diag.log`)만 덧붙인 것 |

## 손으로 설치 (맥)

1. 시스템 설정 → 일반 → 공유 → **화면 공유** 켜기. 로그인은 맥 계정 이름과 맥 로그인 암호로 한다.
2. 잠금 창 대신 지금 쓰는 화면이 보이게 한다 (한 번만):
   ```bash
   sudo defaults write /Library/Preferences/com.apple.RemoteManagement VNCAlwaysStartOnConsole -bool true
   ```
3. `./start.sh` — 처음에는 필요한 것을 스스로 설치한다 (python3 필요).
4. 로그인할 때 자동 실행: `~/Library/LaunchAgents/com.duomac.server.plist` 에 `start.sh` 를 등록한다.
   다시 시작: `launchctl kickstart -k gui/$(id -u)/com.duomac.server`
5. 밖에서 쓰려면 맥과 아이폰에 Tailscale 을 깔고 `tailscale serve --bg 6080` 로 https 주소를 만든다.

## 아이폰

사파리에서 `start.sh` 가 알려 준 주소를 열고 공유 → **홈 화면에 추가**. 맥 계정 이름과 맥 로그인 암호로 들어간다.
https 주소로 열어야 암호 기억(로그인 창에서 켰을 때만), 클립보드 가져오기, 화면 꺼짐 방지가 된다.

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

- **항상 "지금 떠 있는 화면"(Share Display)으로 들어간다.** 가상 화면(Virtual Display)을 고르면 잠금 창이 나온다.
- **맥은 받은 글자를 한글 입력기에 넣지 않는다.** 그래서 아이폰 쪽에서 두벌식을 조합해 완성된 글자를 보낸다.
- **맥 커서는 화면 그림에 들어오지 않는다.** 맥이 보내 준 커서 모양을 우리 좌표에 그리고, 못 받았으면 흰 점을 그린다.
- **시계 줄(위 82pt)의 터치는 웹앱에 오지 않는다.** 그 자리에는 보기만 하는 연결 상태를 둔다.
- **높이는 `innerHeight` 로 잡는다.** `black-translucent` 에서 CSS 100% 는 상태 줄만큼 짧다 (869 vs 951).
- **커버 화면의 왼쪽 빈칸(466 중 84)은 웹앱이 쓸 수 없다.** iOS 가 여백으로 알려 주지도 않는다.
- **아이폰은 이 로그인 창의 암호 저장을 제안하지 않는다.** 그래서 앱 저장소(localStorage)에 둔다 (https 에서만).
- **macOS 의 개인정보 허용 창은 원격 클릭을 받지 않는 것으로 보인다** (추정). 맥에서 직접 누른다.
- **은행 보안 프로그램 TouchEn nxWeb(라온시큐어)이 깔려 있으면 접속이 10초마다 끊긴다.** 화면 공유를 켜질 때마다 0.6초 만에 끈다. 확인: `/usr/bin/log show --last 2m --predicate 'process == "launchd" AND eventMessage CONTAINS "sent by"'` 에 `TouchEN_TEWeb_Agent` 가 나온다. 제거: `/Applications/raonsecure/TouchEnnxWeb/TEWebUNInstall.pkg`.
- **맥을 다시 켜면 Tailscale 이 꺼져 있을 수 있다.** `tailscale up` 으로 켠다.
- **폰에서 "서버를 찾을 수 없음"이면 폰의 Tailscale 이 꺼진 것이다.** iOS 가 꺼 두는 일이 있다.
- **`pip install websockify` 를 그대로 쓰지 않는다.** 쓰지 않는 cryptography 를 맥에서 직접 빌드하려다 오래 걸리거나 실패한다. `requirements.txt` 와 `--no-deps` 로 받는다.
- 끊기면 이유와 연결 과정 마지막 몇 줄이 `diag.log` 에 남는다 (`fail`, `disc`, `ard`).
- noVNC 는 포인터 좌표를 화면 배율로 나눠 보내고(`_sendMouse`), 커서 그림은 왼쪽 위를 기준으로 놓는다(`Cursor.move`). 둘 다 `index.html` 에서 보정한다.
- noVNC·패치의 비공개 기능(`rfb._sendMouse`, `_handleWheel`, `_cursor`, `_updateCursor`, `_ardVirtualLogin`, `_ardAutoSelectDisplay`, `_fail`, `_display.scale`)을 쓴다. 올릴 때 확인한다.

## 보안

- 맥 계정 암호가 유일한 문이다. `http://…:6080` 은 같은 와이파이 안에서 열린다. `setup.sh` 로 설치하면 이 주소는 닫히고 Tailscale 로만 열린다.
- 암호 기억을 켜면 맥 로그인 암호가 아이폰의 앱 저장소에 평문으로 있다. 홈 화면 아이콘을 지우면 함께 지워진다.
