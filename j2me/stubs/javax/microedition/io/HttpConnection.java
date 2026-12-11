package javax.microedition.io;

import java.io.IOException;

public interface HttpConnection extends ContentConnection {
    String GET = "GET";
    String POST = "POST";
    String getRequestMethod();
    int getResponseCode() throws IOException;
    void setRequestMethod(String method) throws IOException;
    void setRequestProperty(String key, String value);
}
