#!/bin/sh
# 동료의 맥에 설치하고 점검한다. 여러 번 실행해도 된다. ❌ 가 하나라도 있으면 종료 코드 1.
# 이 스크립트가 하지 않는 것(사람이 직접): 화면 공유 켜기, sudo 명령, 보안 프로그램 제거, Tailscale 로그인. CLAUDE.md 참고.
cd "$(dirname "$0")" || exit 1
DIR=$(pwd -P); PORT=${PORT:-6080}; LABEL=${LABEL:-com.duomac.server}; BAD=0
PL="$HOME/Library/LaunchAgents/$LABEL.plist"
ok(){ echo "✅ $1"; }; bad(){ echo "❌ $1"; BAD=1; }
limit(){ perl -e 'alarm shift; exec @ARGV' "$@"; }   # limit 초 명령…: macOS 에는 timeout 이 없다

echo "── 1. 맥 준비"
[ "$(uname)" = Darwin ] || { bad "맥에서만 됩니다"; exit 1; }
case "$DIR" in "$HOME/Desktop"*|"$HOME/Documents"*|"$HOME/Downloads"*)
  bad "이 폴더에서는 자동 실행이 막힙니다 → 폴더를 $HOME/duo-mac 으로 옮기세요"; exit 1;; esac
xcode-select -p >/dev/null 2>&1 && command -v python3 >/dev/null && ok "python3 있음" || { bad "python3 없음 → xcode-select --install 을 실행하고 뜨는 창에서 설치"; exit 1; }
nc -z -G 1 127.0.0.1 5900 2>/dev/null && ok "화면 공유 켜져 있음" || bad "화면 공유 꺼짐 → 시스템 설정 → 일반 → 공유 → 화면 공유 켜기"
[ "$(defaults read /Library/Preferences/com.apple.RemoteManagement VNCAlwaysStartOnConsole 2>/dev/null)" = 1 ] && ok "지금 쓰는 화면으로 접속" ||
  bad "잠금 창이 나올 수 있음 → sudo defaults write /Library/Preferences/com.apple.RemoteManagement VNCAlwaysStartOnConsole -bool true"
[ -d /Applications/raonsecure/TouchEnnxWeb ] && bad "TouchEn nxWeb 이 깔려 있음 (화면 공유를 10초마다 끈다) → 은행 업무에 쓰는지 본인에게 묻고 제거" || ok "충돌하는 보안 프로그램 없음"

echo "── 2. 앱 서버"
touch web/team.txt   # 이 파일이 있으면: 이 맥 안에서만 접속을 받고(start.sh), 폰에 암호를 기억하지 않는다(index.html)
[ -x .venv/bin/python3 ] && .venv/bin/python3 -c "import websockify" 2>/dev/null || { echo "   필요한 부품을 받습니다 (몇 분 걸릴 수 있음)"
  python3 -m venv .venv && .venv/bin/pip -q install --no-deps --prefer-binary -r requirements.txt || { bad "부품 설치 실패 → 인터넷 연결 확인"; exit 1; }; }
mkdir -p "$HOME/Library/LaunchAgents"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null; sleep 2
WHO=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | awk 'NR==2{print $1" "$2}')
[ -n "$WHO" ] && { bad "$PORT 번을 다른 프로그램이 쓰고 있음: $WHO"; exit 1; }
cat > "$PL" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/sh</string><string>$DIR/start.sh</string></array>
  <key>EnvironmentVariables</key><dict><key>PORT</key><string>$PORT</string></dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$DIR/server.log</string>
  <key>StandardErrorPath</key><string>$DIR/server.log</string>
</dict></plist>
P
launchctl bootstrap "gui/$(id -u)" "$PL" && ok "로그인하면 저절로 켜지게 등록" || bad "자동 실행 등록 실패"
i=0; until curl -sf -o /dev/null -m 2 "http://127.0.0.1:$PORT/manifest.json" || [ $i -ge 20 ]; do i=$((i+1)); sleep 1; done
[ $i -lt 20 ] && ok "서버 응답함" || { bad "서버 응답 없음 → server.log 확인"; tail -5 server.log; }
lsof -nP -iTCP:"$PORT" -sTCP:LISTEN | grep -q "TCP 127.0.0.1:" && ok "이 맥 안에서만 접속을 받음" || bad "서버가 바깥에 열려 있음 → 쓰지 말고 알리기"

echo "── 3. Tailscale"
TS=${TS:-/Applications/Tailscale.app/Contents/MacOS/Tailscale}; [ -x "$TS" ] || TS=$(command -v tailscale)
if [ -z "$TS" ]; then bad "Tailscale 없음 → https://tailscale.com/download 에서 설치하고 본인 계정으로 로그인 (회사 이메일 말고)"
elif ! limit 10 "$TS" status >/dev/null 2>&1; then bad "Tailscale 꺼짐 → 메뉴 막대의 Tailscale 에서 로그인하고 켜기"
else
  ok "Tailscale 켜져 있음"
  OUT=$(limit 20 "$TS" serve --bg "$PORT" 2>&1)
  URL=$("$TS" serve status 2>/dev/null | grep -m1 -o "https://[^ ]*")
  if [ -z "$URL" ]; then bad "https 주소를 못 만듦 → 아래에 주소가 나오면 본인이 열어 HTTPS 를 켜고 다시 실행:"; echo "$OUT" | head -10
  else   # 인증서를 처음 만들 때는 조금 걸린다
    i=0; until curl -sf -o /dev/null -m 10 "$URL/manifest.json" || [ $i -ge 5 ]; do i=$((i+1)); sleep 3; done
    [ $i -lt 5 ] && ok "https 주소 열림" || bad "https 주소가 응답하지 않음: $URL"
  fi
fi
echo
[ $BAD = 0 ] && echo "🎉 폰에서 이 주소를 여세요:  $URL" || echo "위의 ❌ 를 해결하고 다시 실행하세요: ./setup.sh"
exit $BAD
