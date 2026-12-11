package chat.oldchat;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.util.ArrayList;
import java.util.List;

/* Rede + JSON do Old.Chat (mesma API do app J2ME). */
public class Api {

    static String baseUrl(String host, String port, String proto) {
        String h = host == null ? "" : host.trim();
        if (h.startsWith("http://")) h = h.substring(7);
        else if (h.startsWith("https://")) h = h.substring(8);
        while (h.endsWith("/")) h = h.substring(0, h.length() - 1);
        String p = port == null ? "" : port.trim();
        StringBuilder b = new StringBuilder();
        b.append(proto == null || proto.length() == 0 ? "http" : proto).append("://").append(h);
        if (p.length() > 0 && h.indexOf(':') < 0) b.append(':').append(p);
        return b.toString();
    }

    static String enc(String s) {
        try { return URLEncoder.encode(s == null ? "" : s, "UTF-8"); }
        catch (Exception e) { return ""; }
    }

    static String httpGet(String url, int timeoutMs) throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        c.setRequestMethod("GET");
        c.setRequestProperty("User-Agent", "OldChat-Android/1.0");
        c.setRequestProperty("Cache-Control", "no-cache");
        c.setConnectTimeout(10000);
        c.setReadTimeout(timeoutMs);
        return read(c);
    }

    static String httpPostJson(String url, JSONObject body) throws Exception {
        byte[] data = body.toString().getBytes("UTF-8");
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        c.setRequestMethod("POST");
        c.setDoOutput(true);
        c.setRequestProperty("Content-Type", "application/json; charset=utf-8");
        c.setRequestProperty("User-Agent", "OldChat-Android/1.0");
        c.setRequestProperty("Cache-Control", "no-cache");
        c.setConnectTimeout(10000);
        c.setReadTimeout(15000);
        OutputStream os = c.getOutputStream();
        os.write(data);
        os.flush();
        os.close();
        return read(c);
    }

    private static String read(HttpURLConnection c) throws Exception {
        int code = c.getResponseCode();
        InputStream is = code >= 200 && code < 300 ? c.getInputStream() : c.getErrorStream();
        String s = readAll(is);
        c.disconnect();
        if (code < 200 || code >= 300) throw new Exception("HTTP " + code + (s.length() > 0 ? " " + s : ""));
        return s;
    }

    private static String readAll(InputStream is) throws Exception {
        if (is == null) return "";
        ByteArrayOutputStream b = new ByteArrayOutputStream();
        byte[] buf = new byte[4096];
        int n;
        while ((n = is.read(buf)) != -1) b.write(buf, 0, n);
        is.close();
        return new String(b.toByteArray(), "UTF-8");
    }

    static List<String> parseOnline(String json) throws Exception {
        List<String> out = new ArrayList<String>();
        JSONArray a = new JSONObject(json).optJSONArray("online");
        if (a != null) for (int i = 0; i < a.length(); i++) {
            String e = a.optJSONObject(i) != null ? a.optJSONObject(i).optString("email") : "";
            if (e.length() > 0) out.add(e);
        }
        return out;
    }

    static List<String[]> parseMessages(String json) throws Exception {
        List<String[]> out = new ArrayList<String[]>();
        JSONArray a = new JSONObject(json).optJSONArray("messages");
        if (a != null) for (int i = 0; i < a.length(); i++) {
            JSONObject o = a.optJSONObject(i);
            if (o == null) continue;
            out.add(new String[]{o.optString("from"), o.optString("text"), o.optString("time")});
        }
        return out;
    }
}
