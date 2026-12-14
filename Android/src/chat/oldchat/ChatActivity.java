package chat.oldchat;

import android.app.ListActivity;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ListView;
import android.widget.TextView;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

/* Conversa estilo MSN: baloes verde/branco, long-polling em tempo real. */
public class ChatActivity extends ListActivity {

    private String base, email, other;
    private volatile boolean running = false;
    private Thread poller;
    private final List<String[]> msgs = new ArrayList<String[]>();
    private EditText etText;
    private MsgAdapter adapter;

    private class MsgAdapter extends ArrayAdapter<String[]> {
        MsgAdapter() { super(ChatActivity.this, 0, msgs); }

        @Override public View getView(int pos, View convert, ViewGroup parent) {
            String[] m = msgs.get(pos);
            boolean mine = email.equalsIgnoreCase(m[0]);
            LinearLayout wrap = new LinearLayout(ChatActivity.this);
            wrap.setOrientation(LinearLayout.HORIZONTAL);
            wrap.setPadding(12, 6, 12, 6);
            wrap.setGravity(mine ? Gravity.END : Gravity.START);
            TextView t = new TextView(ChatActivity.this);
            t.setText((mine ? "Voce" : m[0]) + "\n" + m[1] + (m[2].length() > 0 ? "\n" + m[2] : ""));
            t.setTextSize(15);
            t.setTextColor(mine ? Color.WHITE : Color.BLACK);
            t.setPadding(20, 12, 20, 12);
            GradientDrawable g = new GradientDrawable();
            g.setCornerRadius(18);
            g.setColor(mine ? MainActivity.GREEN : Color.WHITE);
            g.setStroke(2, mine ? MainActivity.DGREEN : Color.rgb(157, 185, 154));
            t.setBackgroundDrawable(g);
            wrap.addView(t);
            return wrap;
        }
    }

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        base = getIntent().getStringExtra("base");
        email = getIntent().getStringExtra("email");
        other = getIntent().getStringExtra("other");
        getListView().setBackgroundColor(MainActivity.LYELLOW);
        TextView h = new TextView(this);
        h.setText("Old.Chat: " + other);
        h.setTextColor(Color.WHITE);
        h.setBackgroundColor(MainActivity.GREEN);
        h.setTextSize(18);
        h.setPadding(24, 18, 24, 18);
        getListView().addHeaderView(h);

        LinearLayout foot = new LinearLayout(this);
        foot.setOrientation(LinearLayout.HORIZONTAL);
        foot.setPadding(12, 12, 12, 12);
        foot.setBackgroundColor(MainActivity.LEMON);
        etText = new EditText(this);
        etText.setHint("Mensagem...");
        etText.setTextColor(Color.BLACK);
        etText.setHintTextColor(Color.GRAY);
        etText.setBackgroundColor(Color.WHITE);
        etText.setSingleLine(false);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        etText.setLayoutParams(lp);
        foot.addView(etText);
        Button send = new Button(this);
        send.setText("Enviar");
        send.setTextColor(Color.WHITE);
        send.setBackgroundColor(MainActivity.GREEN);
        send.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { send(); }
        });
        foot.addView(send);
        getListView().addFooterView(foot);
        adapter = new MsgAdapter();
        setListAdapter(adapter);
    }

    @Override protected void onResume() {
        super.onResume();
        running = true;
        if (poller == null || !poller.isAlive()) {
            poller = new Thread(new Runnable() {
                public void run() {
                    boolean first = true;
                    while (running) {
                        if (!load(first)) {
                            try { Thread.sleep(2000); } catch (InterruptedException e) { break; }
                        }
                        first = false;
                    }
                }
            });
            poller.start();
        }
    }

    @Override protected void onPause() {
        super.onPause();
        running = false;
    }

    private boolean load(final boolean wait) {
        try {
            JSONObject hb = new JSONObject();
            hb.put("email", email);
            Api.httpPostJson(base + "/api/heartbeat", hb);
        } catch (Exception ignored) { }
        try {
            String url = base + "/api/messages?with=" + Api.enc(other) + "&me=" + Api.enc(email)
                    + (wait ? "&wait=1" : "");
            final List<String[]> got = Api.parseMessages(Api.httpGet(url, 30000));
            if (got.size() > 100) got.subList(0, got.size() - 100).clear();
            runOnUiThread(new Runnable() {
                public void run() {
                    boolean atBottom = !getListView().canScrollVertically(1);
                    boolean changed = got.size() != msgs.size();
                    if (!changed) {
                        for (int i = 0; i < got.size(); i++) {
                            String[] a = got.get(i), b = msgs.get(i);
                            if (!a[0].equals(b[0]) || !a[1].equals(b[1]) || !a[2].equals(b[2])) { changed = true; break; }
                        }
                    }
                    if (!changed) return;
                    msgs.clear();
                    msgs.addAll(got);
                    adapter.notifyDataSetChanged();
                    if (atBottom || !wait) getListView().setSelection(msgs.size() - 1 + getListView().getHeaderViewsCount());
                }
            });
            return true;
        } catch (final Exception e) {
            return false;
        }
    }

    private void send() {
        final String txt = etText.getText().toString().trim();
        if (txt.length() == 0) return;
        etText.setText("");
        new Thread(new Runnable() {
            public void run() {
                try {
                    JSONObject b = new JSONObject();
                    b.put("from", email);
                    b.put("to", other);
                    b.put("text", txt);
                    Api.httpPostJson(base + "/api/message", b);
                } catch (final Exception e) {
                    runOnUiThread(new Runnable() {
                        public void run() { Ui.erro(ChatActivity.this, "Erro ao enviar:\n" + e.getMessage()); }
                    });
                }
                load(false);
            }
        }).start();
    }
}
