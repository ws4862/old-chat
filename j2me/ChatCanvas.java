import javax.microedition.lcdui.*;
import java.util.Vector;

/* Tela de conversa estilo MSN: baloes verde/amarelo claro, entrada pelo teclado (BlackBerry). */
public class ChatCanvas extends Canvas implements CommandListener, Runnable {

    private static final int GREEN = 0x1E8C1E;
    private static final int DGREEN = 0x14662A;
    private static final int LYELLOW = 0xFFFFE0;
    private static final int LEMON = 0xFFFACD;
    private static final int BORDER = 0x9DB99A;
    private static final int GRAY = 0x777777;
    private static final int MYMETA = 0xD9F2D9;

    private final Display display;
    private final Displayable backTo;
    private final String me;
    private final String other;
    private final String base;

    private final Command cmdSend = new Command("Enviar", Command.OK, 1);
    private final Command cmdBack = new Command("Voltar", Command.BACK, 1);
    private final Command cmdWrite = new Command("Escrever", Command.SCREEN, 1);
    private final Command cmdFormSend = new Command("Enviar", Command.OK, 1);
    private final Command cmdFormCancel = new Command("Cancelar", Command.BACK, 2);
    private Form inputForm;
    private TextField inputField;

    private final Vector froms = new Vector();
    private final Vector texts = new Vector();
    private final Vector times = new Vector();
    private Vector msgLines = null;
    private Vector msgHeights = null;
    private int lastLayoutW = -1;

    private String input = "";
    private int scroll = 0;
    private volatile boolean running = false;
    private Thread poller = null;
    private Thread blinker = null;
    private boolean loadedOnce = false;
    private volatile String sendError = "";

    private final Font fName = Font.getFont(Font.FACE_SYSTEM, Font.STYLE_BOLD, Font.SIZE_SMALL);
    private final Font fText = Font.getFont(Font.FACE_SYSTEM, Font.STYLE_PLAIN, Font.SIZE_SMALL);
    private final Font fHead = Font.getFont(Font.FACE_SYSTEM, Font.STYLE_BOLD, Font.SIZE_MEDIUM);

    public ChatCanvas(Display d, Displayable back, String me, String other, String base) {
        this.display = d;
        this.backTo = back;
        this.me = me;
        this.other = other;
        this.base = base;
        addCommand(cmdSend);
        addCommand(cmdWrite);
        addCommand(cmdBack);
        setCommandListener(this);
        inputField = new TextField("Mensagem:", "", 160, TextField.ANY);
        inputForm = new Form("Nova mensagem");
        inputForm.append(inputField);
        inputForm.addCommand(cmdFormSend);
        inputForm.addCommand(cmdFormCancel);
        inputForm.setCommandListener(this);
    }

    protected void showNotify() {
        running = true;
        if (poller == null || !poller.isAlive()) {
            poller = new Thread(this);
            poller.start();
        }
        if (blinker == null || !blinker.isAlive()) {
            blinker = new Thread(new Runnable() {
                public void run() {
                    while (running) {
                        try { Thread.sleep(500); } catch (InterruptedException e) { break; }
                        if (running) repaint();
                    }
                }
            });
            blinker.start();
        }
    }

    protected void hideNotify() {
        running = false;
    }

    public void run() {
        loadMessages(false);
        while (running) {
            try {
                Thread.sleep(300);
            } catch (InterruptedException e) {
                break;
            }
            if (running) loadMessages(true);
        }
        poller = null;
    }

    private void loadMessages(boolean pWait) {
        try {
            String url = base + "/api/messages?with=" + OldChatMidlet.urlEnc(other)
                    + "&me=" + OldChatMidlet.urlEnc(me) + (pWait ? "&wait=1" : "");
            String json = OldChatMidlet.httpGet(url);
            Vector f = new Vector(), t = new Vector(), tm = new Vector();
            OldChatMidlet.parseMessages(json, f, t, tm);
            boolean changed = false;
            synchronized (this) {
                int n = f.size();
                int from = n > 100 ? n - 100 : 0;
                changed = (froms.size() != n - from);
                if (!changed) {
                    for (int i = from; i < n; i++) {
                        int j = i - from;
                        if (!f.elementAt(i).equals(froms.elementAt(j))
                                || !t.elementAt(i).equals(texts.elementAt(j))
                                || !tm.elementAt(i).equals(times.elementAt(j))) {
                            changed = true;
                            break;
                        }
                    }
                }
                if (changed) {
                    boolean stick = !loadedOnce || scroll >= maxScroll();
                    froms.removeAllElements();
                    texts.removeAllElements();
                    times.removeAllElements();
                    for (int i = from; i < n; i++) {
                        froms.addElement(f.elementAt(i));
                        texts.addElement(t.elementAt(i));
                        times.addElement(tm.elementAt(i));
                    }
                    msgLines = null;
                    loadedOnce = true;
                    if (stick) {
                        scrollToBottom();
                    } else {
                        int ms = maxScroll();
                        if (scroll > ms) scroll = ms;
                        if (scroll < 0) scroll = 0;
                    }
                }
            }
            if (changed) repaint();
        } catch (Exception e) {
            System.out.println("OldChat load err: " + e);
        }
    }

    private void send() {
        String t = input.trim();
        input = "";
        repaint();
        doSend(t);
    }

    private void doSend(final String txt) {
        if (txt == null || txt.length() == 0) return;
        new Thread(new Runnable() {
            public void run() {
                sendError = "";
                try {
                    String body = "{\"from\":\"" + OldChatMidlet.jsonEsc(me)
                            + "\",\"to\":\"" + OldChatMidlet.jsonEsc(other)
                            + "\",\"text\":\"" + OldChatMidlet.jsonEsc(txt) + "\"}";
                    OldChatMidlet.httpPostJson(base + "/api/message", body);
                } catch (Exception e) {
                    sendError = "Erro ao enviar. Toque Enviar de novo.";
                    System.out.println("OldChat send err: " + e);
                    repaint();
                }
                loadMessages(false);
            }
        }).start();
    }

    protected void keyPressed(int code) {
        int ga = getGameAction(code);
        if (ga == FIRE) { send(); return; }
        if (ga == UP) { scrollBy(-60); return; }
        if (ga == DOWN) { scrollBy(60); return; }
        if (code == 8 || code == 127) {
            if (input.length() > 0) input = input.substring(0, input.length() - 1);
            repaint();
            return;
        }
        if (code == 10 || code == 13) { send(); return; }
        if (code >= 32 && code != 127 && code <= 255 && input.length() < 160) {
            input += (char) code;
            repaint();
        }
    }

    protected void keyRepeated(int code) {
        keyPressed(code);
    }

    private void scrollBy(int dy) {
        scroll += dy;
        if (scroll < 0) scroll = 0;
        int max = maxScroll();
        if (scroll > max) scroll = max;
        repaint();
    }

    private void scrollToBottom() {
        scroll = maxScroll();
    }

    private int maxScroll() {
        int total = totalHeight();
        int avail = Math.max(10, getHeight() - 24 - 40);
        int m = total - avail;
        return m > 0 ? m : 0;
    }

    private int totalHeight() {
        ensureLayout(getWidth());
        if (msgHeights == null) return 0;
        int t = 0;
        for (int i = 0; i < msgHeights.size(); i++) {
            t += ((Integer) msgHeights.elementAt(i)).intValue() + 6;
        }
        return t;
    }

    private synchronized void ensureLayout(int w) {
        if (w <= 0) return;
        if (msgLines != null && lastLayoutW == w) return;
        lastLayoutW = w;
        msgLines = new Vector();
        msgHeights = new Vector();
        int maxBubble = (w * 82) / 100 - 16;
        if (maxBubble < 40) maxBubble = 40;
        for (int i = 0; i < texts.size(); i++) {
            Vector lines = wrap((String) texts.elementAt(i), fText, maxBubble);
            msgLines.addElement(lines);
            int h = 4 + fName.getHeight() + lines.size() * fText.getHeight()
                    + fText.getHeight() + 4;
            msgHeights.addElement(new Integer(h));
        }
    }

    private Vector wrap(String s0, Font f, int maxW) {
        Vector lines = new Vector();
        String s = s0.replace('\t', ' ');
        int start = 0;
        int len = s.length();
        while (start <= len) {
            int nl = s.indexOf('\n', start);
            int paraEnd = nl < 0 ? len : nl;
            if (paraEnd > start && s.charAt(paraEnd - 1) == '\r') paraEnd--;
            if (paraEnd == start) {
                lines.addElement("");
            } else {
                int ps = start;
                while (ps < paraEnd) {
                    int end = ps;
                    int lastSpace = -1;
                    int width = 0;
                    while (end < paraEnd) {
                        char ch = s.charAt(end);
                        int cw = f.charWidth(ch);
                        if (width + cw > maxW) break;
                        width += cw;
                        end++;
                        if (ch == ' ') lastSpace = end;
                    }
                    if (end >= paraEnd) {
                        String line = s.substring(ps, paraEnd);
                        while (line.endsWith(" ")) line = line.substring(0, line.length() - 1);
                        lines.addElement(line);
                        ps = paraEnd;
                        break;
                    }
                    if (end == ps) end = ps + 1;
                    int brk = (lastSpace > ps) ? lastSpace : end;
                    String line = s.substring(ps, brk);
                    while (line.endsWith(" ")) line = line.substring(0, line.length() - 1);
                    lines.addElement(line.length() == 0 ? " " : line);
                    ps = brk;
                    while (ps < paraEnd && s.charAt(ps) == ' ') ps++;
                }
            }
            if (nl < 0 || nl >= len) break;
            start = nl + 1;
        }
        if (lines.isEmpty()) lines.addElement("");
        return lines;
    }

    protected void paint(Graphics g) {
      synchronized (this) {
        int w = getWidth();
        int h = getHeight();
        ensureLayout(w);

        g.setColor(LYELLOW);
        g.fillRect(0, 0, w, h);

        // Cabecalho MSN verde
        g.setColor(GREEN);
        g.fillRect(0, 0, w, 24);
        g.setFont(fHead);
        g.setColor(0xFFFFFF);
        String title = "Old.Chat: " + other;
        while (title.length() > 4 && fHead.stringWidth(title) > w - 8) {
            title = title.substring(0, title.length() - 1);
        }
        g.drawString(title, 4, 3, Graphics.LEFT | Graphics.TOP);

        // Balões de mensagens
        int areaTop = 28;
        int areaBot = h - 40;
        int avail = Math.max(10, areaBot - areaTop);
        int total = totalHeight();
        int y;
        if (total <= avail) {
            y = areaBot - total;
        } else {
            int sc = scroll;
            if (sc > total - avail) sc = total - avail;
            if (sc < 0) sc = 0;
            y = areaTop - sc;
        }
        for (int i = 0; i < texts.size(); i++) {
            int bh = ((Integer) msgHeights.elementAt(i)).intValue();
            if (y + bh >= areaTop && y <= areaBot) {
                drawBubble(g, i, y, w);
            }
            y += bh + 6;
        }

        // Faixa de entrada
        int fy = h - 36;
        g.setColor(LEMON);
        g.fillRect(0, fy, w, 36);
        g.setColor(GREEN);
        g.fillRect(0, fy, w, 2);
        g.setFont(fText);
        String show = input;
        int maxInW = w - 16;
        while (show.length() > 0 && fText.stringWidth(show) > maxInW) {
            show = show.substring(1);
        }
        boolean blink = ((System.currentTimeMillis() / 500) % 2) == 0;
        if (show.length() == 0) {
            if (sendError.length() > 0) {
                g.setColor(0xCC0000);
                g.drawString(sendError, 6, fy + 8, Graphics.LEFT | Graphics.TOP);
            } else {
                g.setColor(GRAY);
                g.drawString("Toque Escrever p/ digitar", 6, fy + 8, Graphics.LEFT | Graphics.TOP);
            }
        } else {
            g.setColor(0x000000);
            g.drawString(show, 6, fy + 8, Graphics.LEFT | Graphics.TOP);
        }
        if (blink) {
            int cx = 8 + fText.stringWidth(show);
            g.fillRect(cx, fy + 8, 2, fText.getHeight());
        }
      }
    }

    private void drawBubble(Graphics g, int i, int y, int w) {
        boolean mine = me.equals(froms.elementAt(i));
        Vector lines = (Vector) msgLines.elementAt(i);
        int bh = ((Integer) msgHeights.elementAt(i)).intValue();
        int bw = 0;
        for (int j = 0; j < lines.size(); j++) {
            int lw = fText.stringWidth((String) lines.elementAt(j));
            if (lw > bw) bw = lw;
        }
        int maxBubble = (w * 82) / 100;
        String dispName = mine ? "Voce" : (String) froms.elementAt(i);
        int nameW = fName.stringWidth(dispName);
        int timeW = fText.stringWidth((String) times.elementAt(i));
        if (nameW > bw) bw = nameW;
        if (timeW > bw) bw = timeW;
        bw += 12;
        if (bw > maxBubble) bw = maxBubble;
        if (bw < 40) bw = 40;
        while (dispName.length() > 3 && fName.stringWidth(dispName) > bw - 12) {
            dispName = dispName.substring(0, dispName.length() - 1);
        }
        int x = mine ? (w - bw - 4) : 4;

        if (mine) {
            g.setColor(GREEN);
            g.fillRoundRect(x, y, bw, bh, 8, 8);
            g.setColor(0xFFFFFF);
        } else {
            g.setColor(0xFFFFFF);
            g.fillRoundRect(x, y, bw, bh, 8, 8);
            g.setColor(BORDER);
            g.drawRoundRect(x, y, bw, bh, 8, 8);
        }
        int ty = y + 3;
        g.setFont(fName);
        g.setColor(mine ? 0xFFFFFF : DGREEN);
        g.drawString(dispName, x + 6, ty, Graphics.LEFT | Graphics.TOP);
        ty += fName.getHeight();
        g.setFont(fText);
        g.setColor(mine ? 0xFFFFFF : 0x000000);
        for (int j = 0; j < lines.size(); j++) {
            g.drawString((String) lines.elementAt(j), x + 6, ty, Graphics.LEFT | Graphics.TOP);
            ty += fText.getHeight();
        }
        g.setColor(mine ? MYMETA : GRAY);
        String tm = (String) times.elementAt(i);
        g.drawString(tm, x + bw - 6, ty, Graphics.RIGHT | Graphics.TOP);
    }

    public void commandAction(Command c, Displayable d) {
        if (c == cmdSend) {
            send();
        } else if (c == cmdWrite) {
            inputField.setString(input);
            display.setCurrent(inputForm);
        } else if (c == cmdFormSend) {
            String t = inputField.getString();
            t = t == null ? "" : t.trim();
            inputField.setString("");
            display.setCurrent(this);
            doSend(t);
        } else if (c == cmdFormCancel) {
            display.setCurrent(this);
        } else if (c == cmdBack) {
            running = false;
            display.setCurrent(backTo);
        }
    }
}
