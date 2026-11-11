#!/bin/sh
# 맥에서 실행: 웹페이지를 내보내고, 맥 내장 화면 공유(5900)를 웹소켓으로 중계한다.
cd "$(dirname "$0")" || exit 1
PORT=${PORT:-6080}
nc -z -G 1 127.0.0.1 5900 2>/dev/null || echo "⚠️  화면 공유가 꺼져 있습니다: 시스템 설정 → 일반 → 공유 → 화면 공유를 켜세요."
IP=$(ipconfig getifaddr en0 || ipconfig getifaddr en1)
echo "아이폰 사파리에서 열기:  http://$IP:$PORT/   (또는 http://$(scutil --get LocalHostName).local:$PORT/)"
TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
[ -x "$TS" ] && TSIP=$("$TS" ip -4 2>/dev/null | head -1) && [ -n "$TSIP" ] && echo "밖에서(Tailscale) 열기:   http://$TSIP:$PORT/"
# tailscale serve 가 켜져 있으면 https 주소도 알려 준다 (암호 저장·클립보드는 https 주소에서만 된다)
[ -x "$TS" ] && "$TS" serve status 2>/dev/null | grep -m1 -o "https://[^ ]*" | sed "s/^/https 주소:              /"
# caffeinate: 서버가 도는 동안 맥이 스스로 잠들지 않게 한다 (전원 연결 시). 덮개를 닫으면 그래도 잠든다.
# .venv이 없으면 새로 만든다. python3 -m 으로 부르므로 폴더를 옮겨도 동작한다.
[ -x .venv/bin/python3 ] && .venv/bin/python3 -c "import websockify" 2>/dev/null || { python3 -m venv .venv && .venv/bin/pip -q install websockify; } || exit 1
# 모니터 배치를 20초마다 다시 읽어 둔다 (모니터를 꽂거나 빼도 따라간다). 서버가 끝나면 함께 끝난다.
[ -x displays ] || swiftc -O displays.swift -o displays
if [ -x displays ]; then
  ( while kill -0 $$ 2>/dev/null; do ./displays > web/displays.tmp 2>/dev/null && mv web/displays.tmp web/displays.json; sleep 20; done ) &
fi
exec caffeinate -is .venv/bin/python3 server.py --web web "$PORT" 127.0.0.1:5900
