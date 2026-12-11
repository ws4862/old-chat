package javax.microedition.io;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

public interface ContentConnection extends Connection {
    InputStream openInputStream() throws IOException;
    OutputStream openOutputStream() throws IOException;
}
