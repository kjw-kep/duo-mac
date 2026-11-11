# websockify를 그대로 띄우되, 주소에 ?diag= 가 붙은 요청의 값을 diag.log에 적는다 (아이폰이 보내는 진단 보고를 맥에서 읽기 위해).
import os, time, urllib.parse
import websockify.websocketproxy as wp
from websockify.websockifyserver import WebSockifyRequestHandler as H

LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'diag.log')
_get = H.do_GET
def do_GET(self):
    if 'diag=' in self.path:
        with open(LOG, 'a') as f:
            f.write(time.strftime('%H:%M:%S ') + urllib.parse.unquote(self.path.split('diag=', 1)[1])[:600] + '\n')
    return _get(self)
H.do_GET = do_GET

if __name__ == '__main__':   # 연결마다 새 프로세스가 이 파일을 다시 불러오므로, 서버 시작은 직접 실행했을 때만
    wp.websockify_init()
