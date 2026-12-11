#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""OldChat Messenger - servidor na porta 8000, otimizado para celulares antigos.
Paginas renderizadas no servidor (funcionam mesmo sem JavaScript) + melhorias
progressivas via XMLHttpRequest/polling quando disponivel.
Compativel com Python 2 e 3, sem dependencias externas."""

import json
import os
import threading
import time

try:
    from http.server import BaseHTTPRequestHandler, HTTPServer, ThreadingHTTPServer
    from urllib.parse import urlparse, parse_qs, quote_plus
except ImportError:
    from BaseHTTPServer import BaseHTTPRequestHandler, HTTPServer
    from urlparse import urlparse, parse_qs
    from urllib import quote_plus
    ThreadingHTTPServer = HTTPServer

try:
    import html as _html

    def esc(s):
        return _html.escape(s or '', quote=True)
except ImportError:
    def esc(s):
        s = s or ''
        return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;').replace('"', '&quot;')

PORT = int(os.environ.get('PORT', '8000'))
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE_DIR, 'data')
USERS_FILE = os.path.join(DATA_DIR, 'online.json')
MSGS_FILE = os.path.join(DATA_DIR, 'messages.json')

ONLINE = {}
ONLINE_LOCK = threading.Lock()
MESSAGES = []
MSGS_LOCK = threading.Lock()
COND = threading.Condition()
HEARTBEAT_TIMEOUT = 90
MAX_BODY = 65536
MAX_TEXT = 2000
SEQ = [0]
PERSIST_LOCK = threading.Lock()


def norm(s):
    return (s or '').strip().lower() if isinstance(s, str) else ''


def field_str(d, k):
    v = d.get(k) if isinstance(d, dict) else None
    return v.strip() if isinstance(v, str) else ''


def load_json(path, default):
    if os.path.exists(path):
        try:
            with open(path, 'r') as f:
                return json.load(f)
        except (ValueError, IOError):
            return default
    return default


def save_json(path, data):
    if not os.path.exists(DATA_DIR):
        os.makedirs(DATA_DIR)
    tmp = path + '.tmp'
    with open(tmp, 'w') as f:
        json.dump(data, f)
    try:
        os.replace(tmp, path)
    except AttributeError:
        os.rename(tmp, path)


def persist_now():
    with PERSIST_LOCK:
        with ONLINE_LOCK:
            save_json(USERS_FILE, ONLINE)
        with MSGS_LOCK:
            save_json(MSGS_FILE, MESSAGES)


def touch_user(email):
    email = norm(email)
    if not email:
        return
    now = time.time()
    with ONLINE_LOCK:
        ONLINE[email] = {'name': email, 'last_seen': now}


def cleanup_offline():
    now = time.time()
    with ONLINE_LOCK:
        dead = [e for e, v in ONLINE.items() if now - v.get('last_seen', 0) > HEARTBEAT_TIMEOUT]
        for e in dead:
            del ONLINE[e]


def messages_between(a, b):
    a, b = norm(a), norm(b)
    with MSGS_LOCK:
        return [dict((k, v) for k, v in m.items() if k != '_seq') for m in MESSAGES
                if (norm(m.get('from')) == a and norm(m.get('to')) == b)
                or (norm(m.get('from')) == b and norm(m.get('to')) == a)]


def sanitize_loaded(online, msgs):
    clean_online = {}
    if isinstance(online, dict):
        for k, v in online.items():
            if not isinstance(k, str) or not norm(k) or not isinstance(v, dict):
                continue
            try:
                seen = float(v.get('last_seen', 0))
            except (TypeError, ValueError):
                seen = 0
            clean_online[norm(k)] = {'name': norm(k), 'last_seen': seen}
    clean_msgs = []
    if isinstance(msgs, list):
        for m in msgs:
            if isinstance(m, dict) and isinstance(m.get('from'), str) \
                    and isinstance(m.get('to'), str) and isinstance(m.get('text'), str):
                clean_msgs.append({'from': m['from'].strip(), 'to': m['to'].strip(),
                                   'text': m['text'][:MAX_TEXT],
                                   'time': m.get('time') if isinstance(m.get('time'), str) else ''})
            if len(clean_msgs) >= 500:
                break
    return clean_online, clean_msgs


def esc_js(s):
    s = s or ''
    return (s.replace('\\', '\\\\').replace("'", "\\'").replace('<', '\\x3c')
             .replace('\r', '\\r').replace('\n', '\\n')
             .replace('\u2028', '\\u2028').replace('\u2029', '\\u2029'))


CSS = """
body{margin:0;padding:0;background:#ffffe0;font-family:Tahoma,Verdana,Arial,sans-serif;font-size:15px;color:#000}
#wrap{max-width:480px;margin:0 auto;background:#fff}
#header{background:#1e8c1e;color:#fff;padding:10px 12px}
#header .logo{font-weight:bold;font-size:18px;letter-spacing:1px}
#header .dot{color:#ffe873}
#header .sub{font-size:12px;color:#e0f2cf;margin-top:2px}
.section{padding:12px}
h1{font-size:16px;color:#14662a;margin:0 0 10px 0}
.note{font-size:13px;color:#555;line-height:1.4}
label.f{display:block;font-size:13px;color:#333;margin-bottom:6px}
.in{width:97%;padding:10px;font-size:15px;border:1px solid #9db99a;-webkit-box-sizing:border-box;box-sizing:border-box}
.btn{display:block;width:97%;padding:12px;font-size:15px;background:#1e8c1e;color:#fff;border:1px solid #14662a;text-align:center;margin-top:10px;-webkit-box-sizing:border-box;box-sizing:border-box;cursor:pointer}
a.btn{text-decoration:none}
ul.contacts{list-style:none;margin:0;padding:0}
ul.contacts li{border-bottom:1px solid #e6ecca}
ul.contacts a{display:block;padding:14px 10px;color:#000;text-decoration:none}
ul.contacts a:active{background:#fffacd}
.on{color:#1e8c1e;font-weight:bold}
.empty{padding:14px 10px;color:#666;font-size:13px}
.actions{border-top:1px solid #e6ecca;padding:10px 12px;font-size:13px}
.actions a{color:#14662a}
.who{font-size:13px;color:#14662a;margin-bottom:8px}
.back{display:inline-block;padding:8px 12px;background:#fffacd;border:1px solid #9db99a;color:#14662a;text-decoration:none;margin-bottom:10px;font-size:14px}
.msg{margin:6px 0;padding:8px 10px;border:1px solid #9db99a;border-radius:8px;max-width:82%}
.msg.me{margin-left:auto;background:#1e8c1e;color:#fff;border-color:#14662a}
.msg .meta{display:block;font-size:11px;color:#777;margin-top:3px}
.msg.me .meta{color:#d9f2d9}
.sendbox{border-top:1px solid #9db99a;padding:10px 12px;background:#fffacd}
textarea.in{resize:none}
.hint{font-size:11px;color:#888;margin-top:6px}
"""

LOGO_ICON = '''<svg width="44" height="34" viewBox="40 30 360 275" xmlns="http://www.w3.org/2000/svg" style="vertical-align:-7px"><path d="M90 40 H350 A30 30 0 0 1 380 70 V200 A30 30 0 0 1 350 230 H180 L105 292 V230 H90 A30 30 0 0 1 60 200 V70 A30 30 0 0 1 90 40 Z" fill="#1e8c1e" stroke="#0d4d0d" stroke-width="14" stroke-linejoin="round"/><circle cx="145" cy="138" r="20" fill="#ffffe0"/><circle cx="220" cy="138" r="20" fill="#ffe873"/><circle cx="295" cy="138" r="20" fill="#ffffe0"/></svg>'''

LOGO_FULL = '''<svg width="220" height="161" viewBox="0 0 520 380" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="bubL" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2fae2f"/><stop offset="1" stop-color="#1e8c1e"/></linearGradient></defs><path d="M90 40 H350 A30 30 0 0 1 380 70 V200 A30 30 0 0 1 350 230 H180 L105 292 V230 H90 A30 30 0 0 1 60 200 V70 A30 30 0 0 1 90 40 Z" fill="url(#bubL)" stroke="#14662a" stroke-width="6" stroke-linejoin="round"/><ellipse cx="165" cy="82" rx="115" ry="26" fill="#ffffff" opacity="0.18"/><circle cx="145" cy="138" r="20" fill="#ffffe0"/><circle cx="220" cy="138" r="20" fill="#ffe873"/><circle cx="295" cy="138" r="20" fill="#ffffe0"/><circle cx="352" cy="72" r="14" fill="#ffe873" stroke="#14662a" stroke-width="5"/><text x="260" y="352" text-anchor="middle" font-family="Tahoma,Verdana,Arial,sans-serif" font-size="62" font-weight="bold" fill="#14662a">Old<tspan fill="#c19a00">.</tspan>Chat</text></svg>'''


def page_head(title, extra_js=''):
    return ('<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN">\n'
            '<html><head><title>' + esc(title) + '</title>\n'
            '<meta http-equiv="Content-Type" content="text/html; charset=utf-8">\n'
            '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
            '<style>' + CSS + '</style>' + extra_js + '</head><body>\n'
            '<div id="wrap"><div id="header"><span class="logo">' + LOGO_ICON + ' Old<span class="dot">.</span>Chat</span>'
            '<div class="sub">Mensageiro leve para celulares antigos</div></div>\n')


def page_foot():
    return '</div></body></html>\n'


def render_login():
    html = page_head('Old.Chat - Entrar')
    html += '<div class="section"><div style="text-align:center;">' + LOGO_FULL + '</div><h1>Entrar no Old.Chat</h1>'
    html += '<p class="note">Digite seu email para ver quem est&aacute; online e come&ccedil;ar a conversar. Funciona em Nokia, BlackBerry, iOS antigo e qualquer navegador simples.</p>'
    html += '<form method="post" action="/login">'
    html += '<label class="f" for="email">Seu email:</label>'
    html += '<input class="in" type="text" id="email" name="email" placeholder="voce@email.com">'
    html += '<input class="btn" type="submit" value="Entrar">'
    html += '</form>'
    html += '<p class="hint">Sem senha: seu email &eacute; sua identidade na conversa.</p>'
    html += '</div>'
    html += page_foot()
    return html


JS_COMMON = """
function xh(){try{return new XMLHttpRequest();}catch(e){try{return new ActiveXObject('Microsoft.XMLHTTP');}catch(e2){return null;}}}
function esc2(s){if(!s)return'';var m={'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',String.fromCharCode(39):'&#39;'};return s.replace(/[&<>"']/g,function(c){return m[c];});}
function canAjax(){return (window.XMLHttpRequest||window.ActiveXObject)&&window.JSON&&JSON.stringify;}
"""


def contacts_js(email):
    js = '<script>\nvar ME=\'' + esc_js(email) + '\';\n' + JS_COMMON
    js += """
function hb(){if(!canAjax())return;var x=xh();if(!x)return;x.open('POST','/api/heartbeat',true);x.setRequestHeader('Content-Type','application/json');x.send(JSON.stringify({email:ME}));}
var listBusy=false;function loadList(){if(listBusy||!canAjax())return;var x=xh();if(!x)return;listBusy=true;x.open('GET','/api/online',true);x.onreadystatechange=function(){if(x.readyState==4){listBusy=false;}if(x.readyState==4&&x.status==200){var d;try{d=JSON.parse(x.responseText);}catch(e){return;}var h='',u=d.online||[];for(var i=0;i<u.length;i++){if(u[i].email===ME)continue;h+='<li><a href="/conv?email='+encodeURIComponent(ME)+'&with='+encodeURIComponent(u[i].email)+'"><span class="on">(online)</span> '+esc2(u[i].email)+'</a></li>';}if(!h)h='<li class="empty">Ninguem online ainda. Peca para a pessoa digitar o email dela e entrar.</li>';var el=document.getElementById('userlist');if(el)el.innerHTML=h;}};x.send(null);}
window.onload=function(){loadList();hb();setInterval(loadList,3000);setInterval(hb,10000);};
</script>"""
    return js


def render_contacts(email):
    email = norm(email)
    cleanup_offline()
    touch_user(email)
    with ONLINE_LOCK:
        others = [e for e in ONLINE.keys() if e != email]
    html = page_head('Old.Chat - Pessoas Online', contacts_js(email))
    html += '<div class="section">'
    html += '<div class="who">Voc&ecirc;: <b>' + esc(email) + '</b></div>'
    html += '<h1>Pessoas Online (' + str(len(others)) + ')</h1>'
    html += '<ul class="contacts" id="userlist">'
    if others:
        for e in sorted(others):
            url = '/conv?email=' + quote_plus(email) + '&with=' + quote_plus(e)
            html += '<li><a href="' + url + '"><span class="on">(online)</span> ' + esc(e) + '</a></li>'
    else:
        html += '<li class="empty">Ninguem online ainda. Peca para a pessoa digitar o email dela e entrar.</li>'
    html += '</ul></div>'
    html += '<div class="actions"><a href="/chat?email=' + quote_plus(email) + '">Atualizar lista</a> &nbsp;|&nbsp; <a href="/logout?email=' + quote_plus(email) + '">Sair</a></div>'
    html += page_foot()
    return html


def conv_js(email, other):
    js = ('<script>\nvar ME=\'' + esc_js(email) + '\';\nvar WITHE=\'' + esc_js(other) + '\';\n' + JS_COMMON)
    js += """
function hb(){if(!canAjax())return;var x=xh();if(!x)return;x.open('POST','/api/heartbeat',true);x.setRequestHeader('Content-Type','application/json');x.send(JSON.stringify({email:ME}));}
var lastSig='';function renderMsgs(list){var sig=list.length+':'+(list.length?list[list.length-1].from+list[list.length-1].text+list[list.length-1].time:'');if(sig===lastSig)return;lastSig=sig;var box=document.getElementById('messages');if(!box)return;var h='';for(var i=0;i<list.length;i++){var m=list[i];var me=(m.from===ME);h+='<div class="msg '+(me?'me':'them')+'"><b>'+(me?'Voce':esc2(m.from))+'</b><br>'+esc2(m.text)+'<span class="meta">'+esc2(m.time)+'</span></div>';}if(!list.length)h='<div class="empty">Nenhuma mensagem ainda. Envie a primeira!</div>';box.innerHTML=h;window.scrollTo(0,document.body.scrollHeight);}
var pollBusy=false;function loadMsgs(){if(pollBusy||!canAjax())return;var x=xh();if(!x)return;pollBusy=true;x.open('GET','/api/messages?with='+encodeURIComponent(WITHE)+'&me='+encodeURIComponent(ME)+'&wait=1',true);x.onreadystatechange=function(){if(x.readyState==4){pollBusy=false;if(x.status==200){try{var d=JSON.parse(x.responseText);renderMsgs(d.messages||[]);}catch(e){}setTimeout(loadMsgs,300);}else{setTimeout(loadMsgs,2000);}}};x.send(null);}
window.onload=function(){loadMsgs();hb();setInterval(hb,10000);var f=document.getElementById('sendform');if(f){f.onsubmit=function(){if(!canAjax())return true;var t=document.getElementById('txt');var v=t.value.replace(/^\\s+|\\s+$/g,'');if(!v)return false;var x=xh();if(!x)return true;x.open('POST','/api/message',true);x.setRequestHeader('Content-Type','application/json');x.onreadystatechange=function(){if(x.readyState==4&&x.status==200){t.value='';loadMsgs();}};x.send(JSON.stringify({from:ME,to:WITHE,text:v}));return false;};}};
</script>"""
    return js


def render_conversation(email, other):
    email, other = norm(email), norm(other)
    touch_user(email)
    cleanup_offline()
    msgs = messages_between(email, other)
    html = page_head('Old.Chat - Conversa', conv_js(email, other))
    html += '<div class="section">'
    html += '<a class="back" href="/chat?email=' + quote_plus(email) + '">&lt;&lt; Voltar para contatos</a>'
    html += '<h1>Conversa com ' + esc(other) + '</h1>'
    html += '<div id="messages">'
    if msgs:
        for m in msgs:
            me = (m['from'] == email)
            cls = 'msg me' if me else 'msg them'
            who = 'Voc&ecirc;' if me else esc(m['from'])
            html += ('<div class="' + cls + '"><b>' + who + '</b><br>' + esc(m['text']) +
                     '<span class="meta">' + esc(m['time']) + '</span></div>')
    else:
        html += '<div class="empty">Nenhuma mensagem ainda. Envie a primeira!</div>'
    html += '</div></div>'
    html += '<div class="sendbox"><form id="sendform" method="post" action="/send">'
    html += '<input type="hidden" name="email" value="' + esc(email) + '">'
    html += '<input type="hidden" name="with" value="' + esc(other) + '">'
    html += '<textarea class="in" id="txt" name="text" rows="2" placeholder="Escreva sua mensagem..."></textarea>'
    html += '<input class="btn" type="submit" value="Enviar">'
    html += '</form></div>'
    html += page_foot()
    return html


class OldChatHandler(BaseHTTPRequestHandler):
    timeout = 35

    def log_message(self, fmt, *args):
        pass

    def send_html(self, html_text, status=200):
        data = html_text.encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Pragma', 'no-cache')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        try:
            self.wfile.write(data)
        except (IOError, OSError):
            pass

    def send_json(self, obj, status=200):
        data = json.dumps(obj, ensure_ascii=False).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Pragma', 'no-cache')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        try:
            self.wfile.write(data)
        except (IOError, OSError):
            pass

    def redirect(self, location):
        self.send_response(302)
        self.send_header('Location', location)
        self.send_header('Content-Length', '0')
        self.end_headers()

    def read_body(self):
        try:
            length = int(self.headers.get('Content-Length', 0))
        except AttributeError:
            length = int(self.headers.getheader('Content-Length', 0))
        if length > MAX_BODY:
            return ''
        if length > 0:
            body = self.rfile.read(length)
            try:
                return body.decode('utf-8')
            except AttributeError:
                return body
        return ''

    def read_form(self):
        parsed = parse_qs(self.read_body(), keep_blank_values=True)
        out = {}
        for k, v in parsed.items():
            out[k] = v[0] if v else ''
        return out

    def read_json(self):
        body = self.read_body()
        try:
            d = json.loads(body) if body else {}
            return d if isinstance(d, dict) else {}
        except ValueError:
            return {}

    def do_GET(self):
        parsed = urlparse(self.path)
        path = parsed.path
        params = parse_qs(parsed.query)

        def q(name):
            vals = params.get(name, [None])
            return vals[0] if vals else None

        # Tela de login
        if path in ('/', '/login'):
            self.send_html(render_login())
            return

        # Lista de pessoas online
        if path == '/chat':
            email = norm(q('email'))
            if not email:
                self.redirect('/')
                return
            self.send_html(render_contacts(email))
            return

        # Conversa com um contato
        if path == '/conv':
            email = norm(q('email'))
            other = norm(q('with'))
            if not email:
                self.redirect('/')
                return
            if not other:
                self.redirect('/chat?email=' + quote_plus(email))
                return
            self.send_html(render_conversation(email, other))
            return

        # Sair
        if path == '/logout':
            email = norm(q('email'))
            if email:
                with ONLINE_LOCK:
                    ONLINE.pop(email, None)
                persist_now()
            self.redirect('/')
            return

        # API: online
        if path == '/api/online':
            cleanup_offline()
            with ONLINE_LOCK:
                lista = [{'email': e, 'name': v.get('name', e)} for e, v in sorted(ONLINE.items())]
            self.send_json({'online': lista})
            return

        # API: mensagens
        if path == '/api/messages':
            other = norm(q('with'))
            me = norm(q('me'))
            if q('wait'):
                with MSGS_LOCK:
                    seq0 = SEQ[0]

                def _chg():
                    with MSGS_LOCK:
                        for m in MESSAGES:
                            if m.get('_seq', 0) <= seq0:
                                continue
                            if me and other:
                                if (norm(m.get('from')) == me and norm(m.get('to')) == other) or \
                                        (norm(m.get('from')) == other and norm(m.get('to')) == me):
                                    return True
                            elif m.get('_seq', 0) > seq0:
                                return True
                        return False

                with COND:
                    COND.wait_for(_chg, timeout=20)
            if me and other:
                msgs = messages_between(me, other)
            else:
                with MSGS_LOCK:
                    msgs = [dict((k, v) for k, v in m.items() if k != '_seq') for m in MESSAGES
                            if other and (norm(m.get('from')) == other or norm(m.get('to')) == other)]
            self.send_json({'messages': msgs})
            return

        # App J2ME para baixar pelo navegador do celular (instalacao OTA)
        if path in ('/OldChat.jar', '/OldChat.jad'):
            fname = 'OldChat.jar' if path.endswith('.jar') else 'OldChat.jad'
            fpath = os.path.join(BASE_DIR, 'j2me', fname)
            ctype = ('application/java-archive' if fname.endswith('.jar')
                     else 'text/vnd.sun.j2me.app-descriptor')
            try:
                f = open(fpath, 'rb')
                data = f.read()
                f.close()
            except IOError:
                self.send_error(404, 'Arquivo nao encontrado')
                return
            self.send_response(200)
            self.send_header('Content-Type', ctype)
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Length', str(len(data)))
            self.end_headers()
            if getattr(self, '_head_only', False):
                return
            try:
                self.wfile.write(data)
            except (IOError, OSError):
                pass
            return

        if path == '/favicon.ico':
            self.send_response(204)
            self.send_header('Content-Length', '0')
            self.end_headers()
            return

        self.send_error(404, 'Rota nao encontrada')

    def do_HEAD(self):
        if urlparse(self.path).path in ('/OldChat.jar', '/OldChat.jad'):
            self._head_only = True
            try:
                self.do_GET()
            finally:
                self._head_only = False
        else:
            self.send_response(404)
            self.send_header('Content-Length', '0')
            self.end_headers()

    def do_POST(self):
        parsed = urlparse(self.path)
        path = parsed.path

        # Login via formulario (sem JavaScript)
        if path == '/login':
            form = self.read_form()
            email = norm(form.get('email'))
            if email:
                touch_user(email)
                persist_now()
                self.redirect('/chat?email=' + quote_plus(email))
            else:
                self.redirect('/')
            return

        # Enviar mensagem via formulario (sem JavaScript)
        if path == '/send':
            form = self.read_form()
            frm = norm(form.get('email'))
            to = norm(form.get('with'))
            text = (form.get('text') or '').strip()[:MAX_TEXT]
            if frm and to and text:
                touch_user(frm)
                self._save_message(frm, to, text)
                self.redirect('/conv?email=' + quote_plus(frm) + '&with=' + quote_plus(to))
            else:
                self.redirect('/chat?email=' + quote_plus(frm))
            return

        # API JSON: login
        if path == '/api/login':
            data = self.read_json()
            email = norm(field_str(data, 'email'))
            if not email:
                self.send_json({'error': 'email obrigatorio'}, 400)
                return
            touch_user(email)
            persist_now()
            self.send_json({'ok': True, 'email': email})
            return

        # API JSON: heartbeat
        if path == '/api/heartbeat':
            data = self.read_json()
            email = norm(field_str(data, 'email'))
            if email:
                touch_user(email)
            self.send_json({'ok': True})
            return

        # API JSON: mensagem
        if path == '/api/message':
            data = self.read_json()
            frm = norm(field_str(data, 'from'))
            to = norm(field_str(data, 'to'))
            text = field_str(data, 'text')[:MAX_TEXT]
            if not frm or not to or not text:
                self.send_json({'error': 'campos obrigatorios'}, 400)
                return
            touch_user(frm)
            self._save_message(frm, to, text)
            self.send_json({'ok': True})
            return

        self.send_error(404, 'Rota nao encontrada')

    def _save_message(self, frm, to, text):
        with MSGS_LOCK:
            SEQ[0] += 1
            seq = SEQ[0]
        msg = {'from': frm, 'to': to, 'text': text, 'time': time.strftime('%H:%M:%S'), '_seq': seq}
        with MSGS_LOCK:
            MESSAGES.append(msg)
            if len(MESSAGES) > 500:
                del MESSAGES[:len(MESSAGES) - 500]
        with COND:
            COND.notify_all()
        persist_now()


def main():
    global ONLINE, MESSAGES
    ONLINE, MESSAGES = sanitize_loaded(load_json(USERS_FILE, {}), load_json(MSGS_FILE, []))
    for i, m in enumerate(MESSAGES):
        m['_seq'] = i + 1
    SEQ[0] = len(MESSAGES)
    server = ThreadingHTTPServer(('', PORT), OldChatHandler)
    print('Old.Chat Messenger rodando em http://localhost:%d' % PORT)
    print('Celulares antigos na mesma rede: http://<IP-desta-maquina>:8000')
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print('\nEncerrando servidor...')
        server.server_close()


if __name__ == '__main__':
    main()
