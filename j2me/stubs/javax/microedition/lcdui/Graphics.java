package javax.microedition.lcdui;

public class Graphics {
    public static final int LEFT = 0;
    public static final int RIGHT = 8;
    public static final int TOP = 16;
    public void setColor(int color) { }
    public void setFont(Font f) { }
    public void fillRect(int x, int y, int width, int height) { }
    public void fillRoundRect(int x, int y, int width, int height, int arcW, int arcH) { }
    public void drawRoundRect(int x, int y, int width, int height, int arcW, int arcH) { }
    public void drawString(String str, int x, int y, int anchor) { }
}
