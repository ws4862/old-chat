package javax.microedition.lcdui;

public class List extends Screen {
    public static final int IMPLICIT = 3;
    public static final Command SELECT_COMMAND = new Command("OK", Command.OK, 0);
    public List(String title, int listType) { }
    public int append(String str, Image img) { return 0; }
    public void deleteAll() { }
    public int getSelectedIndex() { return -1; }
}
