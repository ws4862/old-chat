package javax.microedition.midlet;

/* Stub minimo da API MIDP apenas para compilacao (nao entra no JAR). */
public abstract class MIDlet {
    protected abstract void startApp() throws MIDletStateChangeException;
    protected abstract void pauseApp();
    protected abstract void destroyApp(boolean unconditional) throws MIDletStateChangeException;
    protected final void notifyDestroyed() { }
}
