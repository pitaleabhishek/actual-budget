#!/usr/bin/env python3
import subprocess, json, os, time, threading, re
from http.server import HTTPServer, BaseHTTPRequestHandler
from urllib.parse import parse_qs, unquote_plus

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROVISION_SCRIPT = os.path.join(SCRIPT_DIR, 'provision.sh')
STATUS_DIR = '/tmp/actual-provision-status'
os.makedirs(STATUS_DIR, exist_ok=True)
_provision_lock = threading.Lock()

def status_file(email):
    return os.path.join(STATUS_DIR, email.replace('@', '_').replace('/', '_'))

def run_provision(name, email):
    global _provision_lock
    with _provision_lock:
        fname = status_file(email)
        proc = subprocess.Popen(
            ['sh', PROVISION_SCRIPT, name, email],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
        )
        steps = []
        url = None
        error = None
        for line in proc.stdout:
            line = line.strip()
            if not line:
                continue
            if line.startswith('PROGRESS:'):
                steps.append(line[len('PROGRESS:'):].strip())
            elif line.startswith('{'):
                try:
                    data = json.loads(line)
                    if 'error' in data:
                        error = data['error']
                    if 'url' in data:
                        url = data['url']
                except json.JSONDecodeError:
                    pass
            status = {'steps': steps, 'url': url, 'done': False}
            if error:
                status['error'] = error
            with open(fname + '.tmp', 'w') as f:
                json.dump(status, f)
            os.rename(fname + '.tmp', fname)
        proc.wait()
        status = {'steps': steps, 'url': url, 'done': error is None}
        if error:
            status['error'] = error
        with open(fname + '.tmp', 'w') as f:
            json.dump(status, f)
        os.rename(fname + '.tmp', fname)

POLL_HTML = '''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Setting up your budget...</title>
<style>
*{margin:0;padding:0;box-sizing:border-box}
body{font-family:-apple-system,system-ui,sans-serif;background:linear-gradient(135deg,#f5f7fa,#e4e9f0);display:flex;align-items:center;justify-content:center;min-height:100vh;padding:20px}
.card{background:#fff;border-radius:14px;padding:32px;max-width:400px;width:100%;box-shadow:0 1px 3px rgba(0,0,0,0.06);text-align:center}
h1{font-size:18px;margin-bottom:20px}
.step{display:flex;align-items:center;padding:8px 0;color:#adb5bd;font-size:13px;border-bottom:1px solid #f1f3f5}
.step:last-child{border-bottom:0}
.step .icon{width:20px;height:20px;border-radius:50%;margin-right:10px;flex-shrink:0;display:flex;align-items:center;justify-content:center;font-size:10px;border:2px solid #dee2e6;color:#adb5bd}
.step.done{color:#212529}
.step.done .icon{border-color:#2e7d32;color:#2e7d32;background:#e8f5e9}
.step.active{color:#212529}
.step.active .icon{border-color:#5d3fd3;color:#5d3fd3;animation:pulse 1s infinite}
.step.error{color:#c62828}
.step.error .icon{border-color:#c62828;color:#c62828;background:#ffebee}
@keyframes pulse{0%,100%{transform:scale(1)}50%{transform:scale(1.1)}}
.result{text-align:center;display:none}
.result .box{background:#e8f5e9;border-radius:10px;padding:20px;margin:16px 0}
.result .box .url{font-family:monospace;font-size:14px;word-break:break-all;color:#1b5e20;font-weight:600}
.result .box .label{font-size:11px;color:#2e7d32;margin-bottom:6px}
.result a{display:inline-block;padding:12px 24px;background:#5d3fd3;color:#fff;border-radius:8px;text-decoration:none;font-size:14px;font-weight:600}
.result a:hover{background:#4c32b0}
.result .hint{font-size:12px;color:#6c757d;margin-top:10px}
.spinner{display:inline-block;width:12px;height:12px;border:2px solid #5d3fd3;border-top-color:transparent;border-radius:50%;animation:spin .6s linear infinite;vertical-align:middle;margin-left:6px}
@keyframes spin{to{transform:rotate(360deg)}}
</style>
</head>
<body>
<div class="card">
<h1>Setting up your instance</h1>
<div id="steps"><div class="step active"><span class="icon">&#9702;</span><span>Starting setup<span class="spinner"></span></span></div></div>
<div class="result" id="result">
<div class="box"><div class="label">Your instance is ready</div><div class="url" id="result-url"></div></div>
<a id="result-link" href="#">Open Budget</a><p class="hint">Bookmark this URL — you'll need it to log in.</p>
</div>
</div>
<script>
var EMAIL="__EMAIL__",seen=0;
function p(){fetch("/provision-status?email="+encodeURIComponent(EMAIL))
.then(function(r){return r.json()}).then(function(d){
var s=document.getElementById("steps");
if(d.error==="name_taken"){s.innerHTML="<div class=\"step error\"><span class=\"icon\">!</span><span>Name taken — try a different one.</span></div>";return}
if(d.steps&&d.steps.length>seen||seen===0){s.innerHTML="";
for(var i=0;i<d.steps.length;i++){var e=document.createElement("div");
if(i<d.steps.length-1||d.done){e.className="step done";e.innerHTML="<span class=\"icon\">&#10003;</span><span>"+d.steps[i]+"</span>"}
else{e.className="step active";e.innerHTML="<span class=\"icon\">&#9702;</span><span>"+d.steps[i]+"<span class=\"spinner\"></span></span>"}
s.appendChild(e)}seen=d.steps.length}
if(d.done&&d.url){document.getElementById("result-url").textContent=d.url;
document.getElementById("result-link").href=d.url;
document.getElementById("result").style.display="block";return}
setTimeout(p,800)}).catch(function(){setTimeout(p,1500)})}p();
</script>
</body>
</html>'''


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if not self.path.startswith('/provision'):
            self.send_error(404)
            return
        length = int(self.headers.get('Content-Length', 0))
        body = self.rfile.read(length).decode()
        params = parse_qs(body)
        name = params.get('name', [None])[0]
        if not name or not re.match(r'^[A-Za-z][A-Za-z0-9 -]*[A-Za-z0-9]$', name):
            self.send_error(400)
            return
        # Internal email for tracking/status
        email = re.sub(r'[^a-z0-9]', '', name.lower()) + '@internal'
        # Check for duplicate before provisioning
        slug = re.sub(r'[^a-z0-9]', '-', name.lower())
        slug = re.sub(r'--+', '-', slug).strip('-')
        if os.path.exists(os.path.join('/opt/actual-budget/users', slug)):
            html = POLL_HTML.replace('__EMAIL__', email)
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Content-Length', str(len(html.encode())))
            self.end_headers()
            self.wfile.write(html.encode())
            # Write error to status file for the poll to pick up
            fname = status_file(email)
            with open(fname + '.tmp', 'w') as f:
                json.dump({'steps': [], 'url': None, 'done': False, 'error': 'name_taken'}, f)
            os.rename(fname + '.tmp', fname)
            return
        threading.Thread(target=run_provision, args=(name, email), daemon=True).start()
        html = POLL_HTML.replace('__EMAIL__', email)
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(html.encode())))
        self.end_headers()
        self.wfile.write(html.encode())

    def do_GET(self):
        if self.path.startswith('/provision-status'):
            qs = self.path.split('?', 1)[1] if '?' in self.path else ''
            params = parse_qs(qs)
            email = params.get('email', [None])[0]
            if not email:
                self._json({'error': 'no email'})
                return
            fname = status_file(email)
            try:
                with open(fname) as f:
                    self._json(json.load(f))
            except FileNotFoundError:
                self._json({'steps': ['Starting setup...'], 'url': None, 'done': False})

    def _json(self, data, status=200):
        body = json.dumps(data)
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, format, *args):
        pass


if __name__ == '__main__':
    HTTPServer(('0.0.0.0', 8080), Handler).serve_forever()
