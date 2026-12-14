package chat.oldchat;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.text.InputType;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.TextView;

import org.json.JSONObject;

/* Old.Chat Android: configura servidor (IP/porta/http-https), digita o email e entra. */
public class MainActivity extends Activity {

    static final int GREEN = Color.rgb(30, 140, 30);
    static final int DGREEN = Color.rgb(20, 102, 42);
    static final int LYELLOW = Color.rgb(255, 255, 224);
    static final int LEMON = Color.rgb(255, 250, 205);

    private EditText etHost, etPort, etEmail;
    private RadioGroup rgProto;
    private SharedPreferences pref;


    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        pref = getSharedPreferences("oldchat", MODE_PRIVATE);
        LinearLayout root = Ui.screen(this, "Old.Chat", "Mensageiro leve para celulares antigos");
        LinearLayout body = Ui.bodyOf(root);

        etHost = Ui.field(this, body, "IP ou host:", pref.getString("host", "192.168.2.192"), InputType.TYPE_CLASS_TEXT);
        etPort = Ui.field(this, body, "Porta:", pref.getString("port", "8000"), InputType.TYPE_CLASS_NUMBER);
        etEmail = Ui.field(this, body, "Seu email:", pref.getString("email", ""),
                InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS);

        TextView lp = new TextView(this);
        lp.setText("Protocolo:");
        lp.setTextColor(Color.BLACK);
        lp.setTextSize(14);
        lp.setPadding(0, 14, 0, 4);
        body.addView(lp);
        rgProto = new RadioGroup(this);
        RadioButton rbHttp = new RadioButton(this);
        rbHttp.setText("http");
        rbHttp.setTextColor(Color.BLACK);
        rbHttp.setId(1);
        RadioButton rbHttps = new RadioButton(this);
        rbHttps.setText("https");
        rbHttps.setTextColor(Color.BLACK);
        rbHttps.setId(2);
        rgProto.addView(rbHttp);
        rgProto.addView(rbHttps);
        rgProto.check("https".equals(pref.getString("proto", "http")) ? 2 : 1);
        body.addView(rgProto);

        TextView hint = new TextView(this);
        hint.setText("\nNo PC rode: python3 server.py\nEx.: 192.168.2.192 porta 8000. Para servidor web (Koyeb/Render): use https e porta vazia ou 443.");
        hint.setTextSize(13);
        hint.setTextColor(Color.DKGRAY);
        body.addView(hint);

        Ui.bigButton(this, body, "Entrar", new View.OnClickListener() {
            public void onClick(View v) { entrar(); }
        });
        setContentView(root);
    }

    private void entrar() {
        final String host = etHost.getText().toString().trim();
        final String port = etPort.getText().toString().trim();
        final String proto = rgProto.getCheckedRadioButtonId() == 2 ? "https" : "http";
        final String email = etEmail.getText().toString().trim();
        if (host.length() == 0) { Ui.erro(this, "Digite o IP ou host do servidor."); return; }
        if (email.length() == 0) { Ui.erro(this, "Digite seu email."); return; }
        pref.edit().putString("host", host).putString("port", port)
                .putString("proto", proto).putString("email", email).apply();
        final String base = Api.baseUrl(host, port, proto);
        new Thread(new Runnable() {
            public void run() {
                try {
                    JSONObject b = new JSONObject();
                    b.put("email", email.toLowerCase());
                    Api.httpPostJson(base + "/api/login", b);
                    runOnUiThread(new Runnable() {
                        public void run() {
                            Intent i = new Intent(MainActivity.this, ContactsActivity.class);
                            i.putExtra("base", base);
                            i.putExtra("email", email.toLowerCase());
                            startActivity(i);
                        }
                    });
                } catch (final Exception e) {
                    runOnUiThread(new Runnable() {
                        public void run() {
                            Ui.erro(MainActivity.this, "Erro ao conectar:\n" + e.getMessage()
                                    + "\n\nConfira IP/porta http-https do servidor.");
                        }
                    });
                }
            }
        }).start();
    }
}
