import javax.microedition.midlet.*;
import javax.microedition.lcdui.*;
import javax.microedition.io.*;
import javax.microedition.rms.*;
import java.io.*;
import java.util.Vector;

/* OldChat Messenger J2ME (MIDP 2.0): configura servidor (IP/porta/http-https), login por email, contatos online e conversa estilo MSN. */
public class OldChatMidlet extends MIDlet implements CommandListener {

    private Display display;

    // Configuração (persistida em RMS)
    private String host = "192.168.2.192";
    private String port = "8000";
    private String proto = "http";
    private String email = "";

    // Comandos
    private final Command cmdContinuar = new Command("Continuar", Command.OK, 1);
    private final Command cmdSairCfg = new Command("Sair", Command.EXIT, 2);
    private final Command cmdEntrar = new Command("Entrar", Command.OK, 1);
    private final Command cmdServidor = new Command("Servidor", Command.BACK, 2);
    private final Command cmdAtualizar = new Command("Atualizar", Command.SCREEN, 1);
    private final Command cmdConfig = new Command("Config.", Command.SCREEN, 2);
    private final Command cmdSair = new Command("Sair", Command.EXIT, 3);

    // Telas
    private Form cfgForm;
    private Form loginForm;
    private List contactsList;
    private TextField tfHost;
    private TextField tfPort;
    private ChoiceGroup cgProto;
    private TextField tfEmail;

    private final Vector contactEmails = new Vector();
    private volatile boolean loggedIn = false;
    private volatile boolean loginBusy = false;
    private volatile int contactsGen = 0;
    private Thread hbThread = null;

    public void startApp() {
        display = Display.getDisplay(this);
        loadCfg();
        buildCfg();
        display.setCurrent(cfgForm);
    }

    public void pauseApp() {
    }

    public void destroyApp(boolean unconditional) {
        loggedIn = false;
    }

    private void exit() {
        loggedIn = false;
        destroyApp(true);
        notifyDestroyed();
    }

    private String base() {
        return proto + "://" + host + ":" + port;
    }

    // ---------- Telas ----------

    private void buildCfg() {
        cfgForm = new Form("Old.Chat - Servidor");
        tfHost = new TextField("IP ou host:", host, 64, TextField.ANY);
        tfPort = new TextField("Porta:", port, 8, TextField.NUMERIC);
        cgProto = new ChoiceGroup("Protocolo:", ChoiceGroup.EXCLUSIVE);
        cgProto.append("http", null);
        cgProto.append("https", null);
        cgProto.setSelectedIndex("https".equals(proto) ? 1 : 0, true);
        cfgForm.append(tfHost);
        cfgForm.append(tfPort);
        cfgForm.append(cgProto);
        cfgForm.append("\nEx.: 192.168.2.192  porta 8000\nNo PC rode: python3 server.py");
        cfgForm.addCommand(cmdContinuar);
        cfgForm.addCommand(cmdSairCfg);
        cfgForm.setCommandListener(this);
    }

    private void buildLogin() {
        loginForm = new Form("Old.Chat - Entrar");
        tfEmail = new TextField("Seu email:", email, 64, TextField.EMAILADDR);
        loginForm.append(tfEmail);
        loginForm.append("\nDigite seu email para ver quem esta online.");
        loginForm.addCommand(cmdEntrar);
        loginForm.addCommand(cmdServidor);
        loginForm.setCommandListener(this);
    }

    private void buildContacts() {
        contactsList = new List("Pessoas Online", List.IMPLICIT);
        contactsList.addCommand(cmdAtualizar);
        contactsList.addCommand(cmdConfig);
        contactsList.addCommand(cmdSair);
        contactsList.setCommandListener(this);
    }

    private void showLogin() {
        if (loginForm == null) buildLogin();
        else tfEmail.setString(email);
        display.setCurrent(loginForm);
    }

    private void showCfg() {
        if (cfgForm == null) {
            buildCfg();
        } else {
            tfHost.setString(host);
            tfPort.setString(port);
            cgProto.setSelectedIndex("https".equals(proto) ? 1 : 0, true);
        }
        display.setCurrent(cfgForm);
    }

    private void alert(String title, String msg, Displayable back) {
        Alert a = new Alert(title, msg, null, AlertType.ERROR);
        a.setTimeout(15000);
        display.setCurrent(a, back);
    }

    // ---------- Comandos ----------

    public void commandAction(Command c, Displayable d) {
        if (d == cfgForm) {
            if (c == cmdContinuar) {
                String h = tfHost.getString();
                h = h == null ? "" : h.trim();
                if (h.startsWith("http://")) h = h.substring(7);
                else if (h.startsWith("https://")) h = h.substring(8);
                while (h.endsWith("/")) h = h.substring(0, h.length() - 1);
                if (h.length() > 0) host = h;
                String p = tfPort.getString();
                p = p == null ? "" : p.trim();
                if (p.length() > 0) port = p;
                proto = cgProto.getSelectedIndex() == 1 ? "https" : "http";
                saveCfg();
                showLogin();
            } else if (c == cmdSairCfg) {
                exit();
            }
            return;
        }
        if (d == loginForm) {
            if (c == cmdEntrar) {
                String em = tfEmail.getString();
                em = em == null ? "" : em.trim();
                if (em.length() == 0) {
                    alert("Old.Chat", "Digite seu email.", loginForm);
                    return;
                }
                email = em;
                saveCfg();
                doLogin();
            } else if (c == cmdServidor) {
                showCfg();
            }
            return;
        }
        if (d == contactsList) {
            if (c == List.SELECT_COMMAND) {
                openSelected();
            } else if (c == cmdAtualizar) {
                refreshContacts();
            } else if (c == cmdConfig) {
                showCfg();
            } else if (c == cmdSair) {
                exit();
            }
        }
    }

    private void openSelected() {
        int idx = contactsList.getSelectedIndex();
        if (idx < 0 || idx >= contactEmails.size()) return;
        String other = (String) contactEmails.elementAt(idx);
        if (other == null || other.length() == 0) {
            alert("Old.Chat", "Ninguem online ainda. Toque em Atualizar.", contactsList);
            return;
        }
        ChatCanvas cc = new ChatCanvas(display, contactsList, email, other, base());
        display.setCurrent(cc);
    }

    // ---------- RMS (lembrar IP/porta/protocolo/email) ----------

    private void loadCfg() {
        RecordStore rs = null;
        try {
            rs = RecordStore.openRecordStore("oldchat", true);
            if (rs.getNumRecords() > 0) {
                byte[] data = rs.getRecord(1);
                String s = new String(data, "UTF-8");
                int i1 = s.indexOf('|');
                int i2 = i1 < 0 ? -1 : s.indexOf('|', i1 + 1);
                int i3 = i2 < 0 ? -1 : s.indexOf('|', i2 + 1);
                if (i3 > 0) {
                    host = s.substring(0, i1);
                    port = s.substring(i1 + 1, i2);
                    proto = s.substring(i2 + 1, i3);
                    email = s.substring(i3 + 1);
                }
            }
        } catch (Exception e) {
            // sem config salva: usa padrões
        } finally {
            closeQuietly(rs);
        }
    }

    private void saveCfg() {
        RecordStore rs = null;
        try {
            rs = RecordStore.openRecordStore("oldchat", true);
            String s = host + "|" + port + "|" + proto + "|" + email;
            byte[] data = s.getBytes("UTF-8");
            if (rs.getNumRecords() > 0) rs.setRecord(1, data, 0, data.length);
            else rs.addRecord(data, 0, data.length);
        } catch (Exception e) {
            // RMS é opcional
        } finally {
            closeQuietly(rs);
        }
    }

    private static void closeQuietly(RecordStore rs) {
        if (rs != null) {
            try { rs.closeRecordStore(); } catch (Exception e) { }
        }
    }

    // ---------- Login, contatos e heartbeat ----------

    private void doLogin() {
        if (loginBusy) return;
        loginBusy = true;
        new Thread(new Runnable() {
            public void run() {
                try {
                    httpPostJson(base() + "/api/login",
                            "{\"email\":\"" + jsonEsc(email) + "\"}");
                    loggedIn = true;
                    loginBusy = false;
                    startHeartbeat();
                    refreshContacts();
                } catch (final Exception e) {
                    display.callSerially(new Runnable() {
                        public void run() {
                            loginBusy = false;
                            alert("Old.Chat", "Erro ao conectar:\n" + (e.getMessage() == null ? "sem detalhes" : e.getMessage())
                                    + "\n\nConfira IP/porta http-https na tela Servidor.", loginForm);
                        }
                    });
                }
            }
        }).start();
    }

    private void refreshContacts() {
        final int myGen;
        synchronized (this) { myGen = ++contactsGen; }
        new Thread(new Runnable() {
            public void run() {
                try {
                    String json = httpGet(base() + "/api/online");
                    final Vector all = parseOnline(json);
                    display.callSerially(new Runnable() {
                        public void run() {
                            if (myGen != contactsGen) return;
                            if (contactsList == null) buildContacts();
                            contactsList.deleteAll();
                            contactEmails.removeAllElements();
                            for (int i = 0; i < all.size(); i++) {
                                String em = (String) all.elementAt(i);
                                if (em.equalsIgnoreCase(email)) continue;
                                contactsList.append(em, null);
                                contactEmails.addElement(em);
                            }
                            if (contactEmails.isEmpty()) {
                                contactsList.append("(ninguem online)", null);
                                contactEmails.addElement("");
                            }
                            display.setCurrent(contactsList);
                        }
                    });
                } catch (final Exception e) {
                    display.callSerially(new Runnable() {
                        public void run() {
                            if (myGen != contactsGen) return;
                            alert("Old.Chat", "Erro ao buscar contatos:\n" + (e.getMessage() == null ? "sem detalhes" : e.getMessage()),
                                    contactsList != null ? (Displayable) contactsList : (Displayable) loginForm);
                        }
                    });
                }
            }
        }).start();
    }

    private void startHeartbeat() {
        if (hbThread != null && hbThread.isAlive()) return;
        hbThread = new Thread(new Runnable() {
            public void run() {
                while (loggedIn) {
                    try {
                        httpPostJson(base() + "/api/heartbeat",
                                "{\"email\":\"" + jsonEsc(email) + "\"}");
                    } catch (Exception e) {
                    }
                    try {
                        Thread.sleep(20000);
                    } catch (InterruptedException e) {
                        break;
                    }
                }
                synchronized (OldChatMidlet.this) {
                    if (hbThread == Thread.currentThread()) hbThread = null;
                }
            }
        });
        hbThread.start();
    }

    // ---------- Rede (HTTP/HTTPS via HttpConnection) ----------

    static String httpGet(String url) throws Exception {
        HttpConnection conn = null;
        InputStream is = null;
        try {
            conn = (HttpConnection) Connector.open(url);
            conn.setRequestMethod(HttpConnection.GET);
            conn.setRequestProperty("User-Agent", "OldChat-J2ME/1.0");
            conn.setRequestProperty("Cache-Control", "no-cache");
            conn.setRequestProperty("Pragma", "no-cache");
            int code = conn.getResponseCode();
            if (code < 200 || code >= 300) throw new Exception("HTTP " + code);
            is = conn.openInputStream();
            return readAll(is);
        } finally {
            closeQuietly(is);
            closeQuietly(conn);
        }
    }

    static String httpPostJson(String url, String body) throws Exception {
        HttpConnection conn = null;
        InputStream is = null;
        OutputStream os = null;
        try {
            conn = (HttpConnection) Connector.open(url);
            conn.setRequestMethod(HttpConnection.POST);
            conn.setRequestProperty("Content-Type", "application/json; charset=utf-8");
            conn.setRequestProperty("User-Agent", "OldChat-J2ME/1.0");
            conn.setRequestProperty("Cache-Control", "no-cache");
            conn.setRequestProperty("Pragma", "no-cache");
            byte[] data = body.getBytes("UTF-8");
            os = conn.openOutputStream();
            os.write(data);
            os.flush();
            os.close();
            os = null;
            int code = conn.getResponseCode();
            if (code < 200 || code >= 300) throw new Exception("HTTP " + code);
            is = conn.openInputStream();
            return readAll(is);
        } finally {
            closeQuietly(os);
            closeQuietly(is);
            closeQuietly(conn);
        }
    }

    private static String readAll(InputStream is) throws Exception {
        ByteArrayOutputStream baos = new ByteArrayOutputStream();
        byte[] buf = new byte[512];
        int n;
        while ((n = is.read(buf)) != -1) {
            baos.write(buf, 0, n);
        }
        return new String(baos.toByteArray(), "UTF-8");
    }

    private static void closeQuietly(InputStream is) {
        if (is != null) {
            try { is.close(); } catch (Exception e) { }
        }
    }

    private static void closeQuietly(OutputStream os) {
        if (os != null) {
            try { os.close(); } catch (Exception e) { }
        }
    }

    private static void closeQuietly(HttpConnection c) {
        if (c != null) {
            try { c.close(); } catch (Exception e) { }
        }
    }

    // ---------- Utilidades de texto/JSON ----------

    static String urlEnc(String s) {
        if (s == null) return "";
        StringBuffer b = new StringBuffer();
        String hex = "0123456789ABCDEF";
        try {
            byte[] bs = s.getBytes("UTF-8");
            for (int i = 0; i < bs.length; i++) {
                int v = bs[i] & 0xFF;
                char ch = (char) v;
                if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9')
                        || ch == '-' || ch == '.' || ch == '_' || ch == '~') {
                    b.append(ch);
                } else {
                    b.append('%');
                    b.append(hex.charAt((v >> 4) & 0xF));
                    b.append(hex.charAt(v & 0xF));
                }
            }
        } catch (Exception e) {
            return s;
        }
        return b.toString();
    }

    static String jsonEsc(String s) {
        if (s == null) return "";
        StringBuffer b = new StringBuffer();
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            if (ch == '"') b.append("\\\"");
            else if (ch == '\\') b.append("\\\\");
            else if (ch == '\n') b.append("\\n");
            else if (ch == '\r') b.append("\\r");
            else if (ch == '\t') b.append("\\t");
            else if (ch < 0x20) b.append(' ');
            else b.append(ch);
        }
        return b.toString();
    }

    static Vector parseOnline(String j) {
        Vector out = new Vector();
        int i = 0;
        while (true) {
            int k = j.indexOf("\"email\"", i);
            if (k < 0) break;
            String v = field(j, k, "email");
            if (v != null) out.addElement(v);
            i = k + 7;
        }
        return out;
    }

    static void parseMessages(String j, Vector froms, Vector texts, Vector times) {
        int depth = 0;
        int objStart = -1;
        boolean inStr = false, esc = false;
        for (int i = 0; i < j.length(); i++) {
            char ch = j.charAt(i);
            if (inStr) {
                if (esc) esc = false;
                else if (ch == '\\') esc = true;
                else if (ch == '"') inStr = false;
                continue;
            }
            if (ch == '"') { inStr = true; continue; }
            if (ch == '{' || ch == '[') {
                depth++;
                if (ch == '{' && depth == 3) objStart = i;
            } else if (ch == '}' || ch == ']') {
                if (ch == '}' && depth == 3 && objStart >= 0) {
                    String obj = j.substring(objStart, i + 1);
                    String fr = field(obj, 0, "from");
                    String tx = field(obj, 0, "text");
                    String tm = field(obj, 0, "time");
                    if (fr != null && tx != null) {
                        froms.addElement(fr);
                        texts.addElement(tx);
                        times.addElement(tm == null ? "" : tm);
                    }
                    objStart = -1;
                }
                if (depth > 0) depth--;
            }
        }
    }

    // Lê o valor string da chave a partir da posição 'from' (assume 'from' no início do objeto).
    private static String field(String s, int from, String key) {
        String pat = "\"" + key + "\"";
        int k = s.indexOf(pat, from);
        if (k < 0) return null;
        int c = s.indexOf(':', k + pat.length());
        if (c < 0) return null;
        int q1 = s.indexOf('"', c + 1);
        if (q1 < 0) return null;
        int q2 = scanQuoteEnd(s, q1 + 1);
        return unescape(s.substring(q1 + 1, q2));
    }

    private static int scanQuoteEnd(String s, int from) {
        boolean esc = false;
        for (int i = from; i < s.length(); i++) {
            char ch = s.charAt(i);
            if (esc) {
                esc = false;
                continue;
            }
            if (ch == '\\') {
                esc = true;
                continue;
            }
            if (ch == '"') return i;
        }
        return s.length();
    }

    private static String unescape(String s) {
        StringBuffer b = new StringBuffer();
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            if (ch == '\\' && i + 1 < s.length()) {
                char n = s.charAt(++i);
                if (n == 'n') b.append('\n');
                else if (n == 't') b.append('\t');
                else if (n == 'r') b.append('\r');
                else if (n == 'b') b.append('\b');
                else if (n == 'f') b.append('\f');
                else if (n == 'u' && i + 4 < s.length()) {
                    int v = 0;
                    boolean ok = true;
                    for (int k = 1; k <= 4; k++) {
                        int d = Character.digit(s.charAt(i + k), 16);
                        if (d < 0) { ok = false; break; }
                        v = (v << 4) + d;
                    }
                    if (ok) { b.append((char) v); i += 4; }
                    else b.append('u');
                }
                else b.append(n);
            } else {
                b.append(ch);
            }
        }
        return b.toString();
    }
}
