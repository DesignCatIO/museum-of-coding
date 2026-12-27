import java.awt.*;
import java.awt.event.InputEvent;
import java.util.HashMap;
import java.util.Map;
import javax.swing.*;

import static java.awt.event.KeyEvent.*;
import static javax.swing.SwingUtilities.invokeAndWait;

/** Run via test.sh --gui on its own X server. Inspect Swing state on the EDT. */
final class DeskTest {
    private final Robot robot;
    private final Map<String, AbstractButton> buttons = new HashMap<>();
    private JFrame frame;
    private JTextField input;
    private JList<?> tape;
    private JLabel result;
    private Point target;

    DeskTest() throws AWTException {
        robot = new Robot();
        robot.setAutoDelay(35);
    }

    private void inspect(Container container) {
        for (Component component : container.getComponents()) {
            if (component instanceof AbstractButton button && button.getText() != null
                    && !button.getText().isBlank()) {
                String label = button.getText();
                assert button.getWidth() >= button.getPreferredSize().width : label;
                assert button.getHeight() >= button.getPreferredSize().height : label;
                buttons.put(label, button);
            }
            if (component instanceof JTextField field) input = field;
            if (component instanceof JList<?> list) tape = list;
            if (component instanceof JLabel label && "Result".equals(label.getAccessibleContext()
                    .getAccessibleName())) result = label;
            if (component instanceof Container nested) inspect(nested);
        }
    }

    private void press(int... keys) {
        for (int key : keys) {
            robot.keyPress(key);
            robot.keyRelease(key);
        }
        robot.waitForIdle();
    }

    private void click(String label) throws Exception {
        invokeAndWait(() -> {
            AbstractButton button = buttons.get(label);
            target = button.getLocationOnScreen();
            target.translate(button.getWidth() / 2, button.getHeight() / 2);
        });
        clickAtTarget(1);
    }

    private void clickAtTarget(int count) {
        robot.mouseMove(target.x, target.y);
        for (int i = 0; i < count; i++) {
            robot.mousePress(InputEvent.BUTTON1_DOWN_MASK);
            robot.mouseRelease(InputEvent.BUTTON1_DOWN_MASK);
        }
        robot.waitForIdle();
    }

    private void verify(String text, String value, String mode, int rows) throws Exception {
        invokeAndWait(() -> {
            assert input.isFocusOwner();
            assert text.equals(input.getText()) : input.getText();
            assert result.getText().equals(value) : result.getText();
            assert result.getWidth() >= result.getPreferredSize().width : value;
            assert result.getHeight() >= result.getPreferredSize().height : value;
            assert buttons.get(mode).isSelected();
            assert tape.getModel().getSize() == rows : tape.getModel().getSize();
        });
    }

    private void run() throws Exception {
        Desk.main(new String[0]);
        invokeAndWait(() -> {
            frame = (JFrame) Frame.getFrames()[0];
            assert frame.getSize().equals(frame.getMinimumSize());
            inspect(frame.getContentPane());
        });
        robot.waitForIdle();
        verify("", "0", "DEG", 0);
        click("sin");
        press(VK_3, VK_0);
        click(")");
        press(VK_ENTER);
        verify("sin(30)", "0.5", "DEG", 1);
        press(VK_LEFT);
        robot.keyPress(VK_SHIFT);
        press(VK_LEFT, VK_LEFT);
        robot.keyRelease(VK_SHIFT);
        invokeAndWait(() -> { assert "30".equals(input.getSelectedText()); });
        press(VK_9, VK_0, VK_ENTER);
        verify("sin(90)", "1", "DEG", 2);
        click("RAD");
        verify("sin(90)", "1", "RAD", 2);
        invokeAndWait(() -> {
            Rectangle row = tape.getCellBounds(1, 1);
            target = tape.getLocationOnScreen();
            target.translate(row.x + 20, row.y + row.height / 2);
        });
        clickAtTarget(2);
        verify("sin(30)", "0.5", "DEG", 2);
        press(VK_ESCAPE, VK_2, VK_SLASH, VK_0, VK_ENTER);
        verify("2/0", "Division by zero at 4", "DEG", 2);
        click("Backspace");
        press(VK_5, VK_EQUALS);
        verify("2/5", "0.4", "DEG", 3);
        click("×");
        press(VK_5, VK_ENTER);
        verify("Ans×5", "2", "DEG", 4);
        press(VK_1, VK_2, VK_3);
        robot.keyPress(VK_CONTROL);
        press(VK_A, VK_X, VK_V);
        robot.keyRelease(VK_CONTROL);
        click("=");
        verify("123", "123", "DEG", 5);
        click("Clear Tape");
        verify("123", "123", "DEG", 0);
        robot.keyPress(VK_CONTROL);
        press(VK_Q);
        robot.keyRelease(VK_CONTROL);
        invokeAndWait(() -> { assert !frame.isDisplayable(); });
        System.out.println("Swing tests passed");
    }

    public static void main(String[] args) throws Exception {
        try {
            new DeskTest().run();
        } finally {
            invokeAndWait(() -> {
                for (Frame frame : Frame.getFrames()) frame.dispose();
            });
        }
    }
}
