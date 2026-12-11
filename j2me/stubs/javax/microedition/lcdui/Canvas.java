package javax.microedition.lcdui;

public abstract class Canvas extends Screen {
    public static final int UP = 1;
    public static final int DOWN = 6;
    public static final int FIRE = 5;
    public void repaint() { }
    protected abstract void paint(Graphics g);
    protected void keyPressed(int keyCode) { }
    protected void keyRepeated(int keyCode) { }
    protected void showNotify() { }
    protected void hideNotify() { }
    public int getWidth() { return 0; }
    public int getHeight() { return 0; }
    public int getGameAction(int keyCode) { return 0; }
}
