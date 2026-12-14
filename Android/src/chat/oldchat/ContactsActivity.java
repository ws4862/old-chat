package chat.oldchat;

import android.app.ListActivity;
import android.content.Intent;
import android.os.Bundle;
import android.os.Handler;
import android.graphics.Color;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.ListView;
import android.widget.TextView;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

/* Lista de pessoas online (atualiza sozinha a cada 5s, com heartbeat). */
public class ContactsActivity extends ListActivity {

    private String base, email;
    private final List<String> emails = new ArrayList<String>();
    private final Handler handler = new Handler();
    private volatile boolean running = false;
    private volatile boolean busy = false;
    private final Runnable loop = new Runnable() {
        public void run() {
            if (!running) return;
            refresh();
            handler.postDelayed(this, 5000);
        }
    };

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        base = getIntent().getStringExtra("base");
        email = getIntent().getStringExtra("email");
        getListView().setBackgroundColor(MainActivity.LYELLOW);
        TextViewLikeHeader();
    }

    // cabecalho + botoes como rodape da lista
    private void TextViewLikeHeader() {
        android.widget.TextView h = new android.widget.TextView(this);
        h.setText("Old.Chat — voce: " + email);
        h.setTextColor(android.graphics.Color.WHITE);
        h.setBackgroundColor(MainActivity.GREEN);
        h.setTextSize(18);
        h.setPadding(24, 18, 24, 18);
        getListView().addHeaderView(h);
        android.widget.LinearLayout foot = new android.widget.LinearLayout(this);
        foot.setOrientation(android.widget.LinearLayout.HORIZONTAL);
        foot.setPadding(12, 12, 12, 12);
        foot.setBackgroundColor(MainActivity.LEMON);
        android.widget.Button b1 = new android.widget.Button(this);
        b1.setText("Atualizar");
        b1.setTextColor(Color.BLACK);
        b1.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { refresh(); }
        });
        android.widget.Button b2 = new android.widget.Button(this);
        b2.setText("Servidor");
        b2.setTextColor(Color.BLACK);
        b2.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { finish(); }
        });
        foot.addView(b1);
        foot.addView(b2);
        getListView().addFooterView(foot);
    }

    @Override protected void onResume() {
        super.onResume();
        running = true;
        handler.post(loop);
    }

    @Override protected void onPause() {
        super.onPause();
        running = false;
        handler.removeCallbacks(loop);
    }

    private void refresh() {
        if (busy) return;
        busy = true;
        new Thread(new Runnable() {
            public void run() {
                try {
                    JSONObject hb = new JSONObject();
                    hb.put("email", email);
                    Api.httpPostJson(base + "/api/heartbeat", hb);
                    final List<String> all = Api.parseOnline(Api.httpGet(base + "/api/online", 10000));
                    runOnUiThread(new Runnable() {
                        public void run() {
                            emails.clear();
                            for (String e : all) if (!e.equalsIgnoreCase(email)) emails.add(e);
                            List<String> show = new ArrayList<String>(emails);
                            if (show.isEmpty()) show.add("(ninguem online)");
                            setListAdapter(new RowAdapter(show));
                            busy = false;
                        }
                    });
                } catch (final Exception e) {
                    busy = false;
                    runOnUiThread(new Runnable() {
                        public void run() {
                            if (running) Ui.erro(ContactsActivity.this, "Erro ao buscar contatos:\n" + e.getMessage());
                        }
                    });
                }
            }
        }).start();
    }

    /* linha do contato: texto preto explicito (o tema padrao pinta de branco no fundo claro) */
    private class RowAdapter extends ArrayAdapter<String> {
        RowAdapter(List<String> items) { super(ContactsActivity.this, 0, items); }

        @Override public View getView(int pos, View convert, ViewGroup parent) {
            TextView t = new TextView(ContactsActivity.this);
            t.setText(getItem(pos));
            t.setTextColor(Color.BLACK);
            t.setTextSize(17);
            t.setPadding(20, 14, 20, 14);
            t.setBackgroundColor(MainActivity.LYELLOW);
            return t;
        }
    }

    @Override protected void onListItemClick(ListView l, View v, int position, long id) {
        int idx = position - l.getHeaderViewsCount();
        if (idx < 0 || idx >= emails.size()) return;
        Intent i = new Intent(this, ChatActivity.class);
        i.putExtra("base", base);
        i.putExtra("email", email);
        i.putExtra("other", emails.get(idx));
        startActivity(i);
    }
}
