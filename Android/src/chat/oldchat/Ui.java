package chat.oldchat;

import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

/* Visual MSN verde/amarelo claro reutilizado pelas telas. */
class Ui {

    static LinearLayout screen(Activity a, String title, String sub) {
        LinearLayout root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(MainActivity.LYELLOW);
        LinearLayout head = new LinearLayout(a);
        head.setOrientation(LinearLayout.VERTICAL);
        head.setBackgroundColor(MainActivity.GREEN);
        head.setPadding(24, 18, 24, 18);
        TextView t = new TextView(a);
        t.setText(title);
        t.setTextColor(Color.WHITE);
        t.setTextSize(20);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        head.addView(t);
        if (sub != null) {
            TextView s = new TextView(a);
            s.setText(sub);
            s.setTextColor(Color.rgb(224, 242, 207));
            s.setTextSize(13);
            head.addView(s);
        }
        root.addView(head);
        LinearLayout body = new LinearLayout(a);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(28, 24, 28, 24);
        root.addView(body);
        root.setTag(body);
        return root;
    }

    static LinearLayout bodyOf(LinearLayout root) { return (LinearLayout) root.getTag(); }

    static EditText field(Activity a, LinearLayout body, String label, String value, int inputType) {
        TextView l = new TextView(a);
        l.setText(label);
        l.setTextColor(Color.BLACK);
        l.setTextSize(14);
        l.setPadding(0, 10, 0, 4);
        body.addView(l);
        EditText e = new EditText(a);
        e.setText(value);
        e.setInputType(inputType);
        e.setSingleLine(true);
        e.setTextColor(Color.BLACK);
        e.setHintTextColor(Color.GRAY);
        e.setBackgroundColor(Color.WHITE);
        e.setPadding(12, 12, 12, 12);
        body.addView(e);
        return e;
    }

    static Button bigButton(Activity a, LinearLayout body, String text, View.OnClickListener click) {
        Button b = new Button(a);
        b.setText(text);
        b.setTextSize(17);
        b.setTextColor(Color.WHITE);
        b.setBackgroundColor(MainActivity.GREEN);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = 18;
        b.setLayoutParams(lp);
        b.setOnClickListener(click);
        body.addView(b);
        return b;
    }

    static void erro(Activity a, String msg) {
        new AlertDialog.Builder(a).setTitle("Old.Chat").setMessage(msg)
                .setPositiveButton("OK", null).show();
    }
}
