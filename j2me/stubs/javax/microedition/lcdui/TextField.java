package javax.microedition.lcdui;

public class TextField extends Item {
    public static final int ANY = 0;
    public static final int NUMERIC = 1;
    public static final int EMAILADDR = 5;
    public TextField(String label, String text, int maxSize, int constraints) { }
    public String getString() { return ""; }
    public void setString(String text) { }
}
