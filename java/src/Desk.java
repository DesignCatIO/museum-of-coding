import java.awt.*;
import java.awt.event.*;
import java.awt.image.BufferedImage;
import java.util.EnumMap;
import javax.swing.*;
import javax.swing.border.Border;
import javax.swing.plaf.metal.MetalLookAndFeel;
import javax.swing.text.*;

import static javax.swing.BorderFactory.*;
import static javax.swing.SwingConstants.*;

/** All window and session access runs on the event dispatch thread. */
public final class Desk {
    private static final Color NAVY = new Color(0x1c3443);
    private static final Color MINT = new Color(0xb8f7dc);
    private static final Color BLUE = new Color(0x254c77);
    private static final Color ICE = new Color(0xd5e3f0);
    private static final Color RUST = new Color(0x8c291b);
    private static final Font MONO = new Font(Font.MONOSPACED, Font.PLAIN, 18);
    private static final int TAPE_LIMIT = 100;

    private final Session session = new Session();
    private final JFrame frame = new JFrame("Scientific Calculator");
    private final JTextField input = new JTextField();
    private final JLabel result = new JLabel("0", RIGHT);
    private final DefaultListModel<Session.Entry> rows = new DefaultListModel<>();
    private final JList<Session.Entry> tape = new JList<>(rows);
    private final EnumMap<Expression.Angle, Action> units = new EnumMap<>(Expression.Angle.class);
    private final Action evaluate = action("=", "Calculate  (Enter)", this::calculate);
    private final Action clear = action("Clear", "Clear expression  (Esc)", () -> {
        input.setText("");
        display("0", false);
    });
    private final Action backspace = action("Backspace", "Delete selection or previous character",
        () -> input.getActionMap().get(DefaultEditorKit.deletePrevCharAction)
            .actionPerformed(new ActionEvent(input, ActionEvent.ACTION_PERFORMED, "")));
    private final Action restore = action("Recall", "Restore the selected expression and angle", this::recall);
    private final Action erase = action("Clear Tape", "Remove all entries", rows::clear);

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> {
            try {
                UIManager.setLookAndFeel(new MetalLookAndFeel());
            } catch (UnsupportedLookAndFeelException ex) {
                throw new IllegalStateException(ex);
            }
            JFrame.setDefaultLookAndFeelDecorated(true);
            new Desk().open();
        });
    }

    private void open() {
        frame.setDefaultCloseOperation(WindowConstants.DISPOSE_ON_CLOSE);
        frame.setIconImage(icon());
        JPanel body = new JPanel(new BorderLayout(8, 0));
        body.setBorder(createEmptyBorder(7, 9, 9, 9));
        JPanel left = new JPanel(new BorderLayout(0, 8));
        left.add(displayPanel(), BorderLayout.NORTH);
        JPanel controls = new JPanel(new BorderLayout(8, 0));
        controls.add(scientific(), BorderLayout.WEST);
        controls.add(keypad());
        left.add(controls);
        body.add(left);
        body.add(tapePanel(), BorderLayout.EAST);
        frame.setContentPane(body);
        frame.setJMenuBar(menus());
        frame.pack();
        frame.setMinimumSize(frame.getSize());
        frame.setLocationRelativeTo(null);
        frame.setVisible(true);
        input.requestFocusInWindow();
    }

    private static Image icon() {
        var image = new BufferedImage(16, 16, BufferedImage.TYPE_INT_ARGB);
        Graphics2D g = image.createGraphics();
        g.setColor(NAVY);
        g.fillRoundRect(1, 0, 14, 16, 3, 3);
        g.setColor(MINT);
        g.fillRect(3, 2, 10, 4);
        for (int i = 0; i < 6; i++) g.fillRect(3 + 4 * (i % 3), 8 + 4 * (i / 3), 2, 2);
        g.dispose();
        return image;
    }

    private Action action(String label, String tip, Runnable work) {
        Action action = new AbstractAction(label) {
            @Override public void actionPerformed(ActionEvent event) {
                work.run();
                input.requestFocusInWindow();
            }
        };
        action.putValue(Action.SHORT_DESCRIPTION, tip);
        return action;
    }

    private void bind(KeyStroke key, Action action) {
        JRootPane root = frame.getRootPane();
        root.getInputMap(JComponent.WHEN_IN_FOCUSED_WINDOW).put(key, action);
        root.getActionMap().put(action, action);
    }

    private static void local(JComponent component, KeyStroke key, Action action) {
        component.getInputMap().put(key, action);
        component.getActionMap().put(action, action);
    }

    private static Border title(String text) {
        return createCompoundBorder(createTitledBorder(createEtchedBorder(), text),
            createEmptyBorder(3, 5, 6, 5));
    }

    private JPanel displayPanel() {
        input.setHorizontalAlignment(RIGHT);
        input.setFont(MONO);
        input.setForeground(NAVY);
        input.setMargin(new Insets(5, 8, 5, 8));
        input.getAccessibleContext().setAccessibleName("Expression");
        ((AbstractDocument) input.getDocument()).setDocumentFilter(new Editor());
        input.addActionListener(evaluate);
        local(input, KeyStroke.getKeyStroke('='), evaluate);
        bind(KeyStroke.getKeyStroke('='), evaluate);
        bind(KeyStroke.getKeyStroke("ESCAPE"), clear);
        bind(KeyStroke.getKeyStroke("BACK_SPACE"), backspace);

        JLabel sign = new JLabel("=");
        sign.setFont(MONO.deriveFont(Font.BOLD, 24f));
        sign.setForeground(MINT);
        display("0", false);
        result.getAccessibleContext().setAccessibleName("Result");
        JPanel panel = new JPanel(new BorderLayout());
        panel.setBackground(NAVY);
        panel.setBorder(createCompoundBorder(createLoweredBevelBorder(), createEmptyBorder(5, 10, 6, 10)));
        panel.setPreferredSize(new Dimension(480, 55));
        panel.add(sign, BorderLayout.WEST);
        panel.add(result);
        JPanel top = new JPanel(new BorderLayout(0, 3));
        top.add(input, BorderLayout.NORTH);
        top.add(panel);
        return top;
    }

    private void display(String text, boolean error) {
        result.setText(text);
        result.setFont(MONO.deriveFont(Font.BOLD, error ? 15f : 27f));
        result.setForeground(error ? new Color(0xffb99e) : MINT);
    }

    private final class Editor extends DocumentFilter {
        @Override public void insertString(FilterBypass fb, int offset, String text, AttributeSet attrs)
                throws BadLocationException {
            replace(fb, offset, 0, text, attrs);
        }

        @Override public void remove(FilterBypass fb, int offset, int length) throws BadLocationException {
            replace(fb, offset, length, "", null);
        }

        @Override public void replace(FilterBypass fb, int offset, int length, String text, AttributeSet attrs)
                throws BadLocationException {
            try {
                var edit = session.edit(fb.getDocument().getLength(), offset, length, text == null ? "" : text);
                fb.replace(edit.start(), edit.length(), edit.text(), attrs);
                display(fb.getDocument().getLength() == 0 ? "0" : "", false);
            } catch (IllegalArgumentException ex) {
                display(ex.getMessage(), true);
            }
        }
    }

    private static JButton button(Action action, int size, Color ink, Color fill) {
        JButton key = new JButton(action);
        key.setFont(key.getFont().deriveFont((float) size));
        key.setMargin(new Insets(4, 6, 4, 6));
        key.setForeground(ink);
        if (fill != null) key.setBackground(fill);
        return key;
    }

    private Action token(String label, String text, String tip) {
        return action(label, tip, () -> input.replaceSelection(text));
    }

    private JPanel scientific() {
        var bank = new JPanel(new BorderLayout(0, 7));
        bank.setBorder(title("Scientific"));
        JPanel angles = new JPanel(new GridLayout(1, 2));
        ButtonGroup group = new ButtonGroup();
        for (var unit : Expression.Angle.values()) {
            Action choose = action(unit.name(), unit == Expression.Angle.DEG ? "Degrees" : "Radians",
                () -> selectAngle(unit));
            units.put(unit, choose);
            var radio = new JRadioButton(choose);
            radio.setHorizontalAlignment(CENTER);
            group.add(radio);
            angles.add(radio);
        }
        selectAngle(session.angle());
        bank.add(angles, BorderLayout.NORTH);

        JPanel functions = new JPanel(new GridLayout(5, 3, 4, 5));
        functions.setBorder(createCompoundBorder(createLoweredBevelBorder(), createEmptyBorder(5, 5, 5, 5)));
        functions.setBackground(new Color(0xc7cbd1));
        function(functions, "sin", "sin", "Sine");
        function(functions, "cos", "cos", "Cosine");
        function(functions, "tan", "tan", "Tangent");
        function(functions, "asin", "asin", "Inverse sine");
        function(functions, "acos", "acos", "Inverse cosine");
        function(functions, "atan", "atan", "Inverse tangent");
        function(functions, "ln", "ln", "Natural logarithm");
        function(functions, "log", "log10", "Base-10 logarithm");
        function(functions, "exp", "exp", "Exponential");
        function(functions, "x²", "sqr", "Square");
        function(functions, "√x", "sqrt", "Square root");
        function(functions, "1/x", "inv", "Reciprocal");
        functions.add(button(token("π", "π", "Pi"), 16, BLUE, null));
        functions.add(button(token("e", "e", "Euler’s number"), 16, BLUE, null));
        functions.add(button(token("x!", "!", "Factorial (postfix)"), 15, BLUE, null));
        bank.add(functions);
        bank.setPreferredSize(new Dimension(221, 278));
        return bank;
    }

    private void function(JPanel parent, String label, String name, String tip) {
        Action insert = action(label, tip + "  ·  " + name + "(x)", () -> {
            String selected = input.getSelectedText();
            input.replaceSelection(name + "(" + (selected == null ? "" : selected + ")"));
        });
        parent.add(button(insert, 14, BLUE, null));
    }

    private void selectAngle(Expression.Angle angle) {
        session.setAngle(angle);
        units.forEach((unit, action) -> action.putValue(Action.SELECTED_KEY, unit == angle));
    }

    private JPanel keypad() {
        JPanel panel = new JPanel(new BorderLayout(0, 6));
        panel.setBorder(title("Keypad"));
        JPanel edits = new JPanel(new GridLayout(1, 2, 6, 0));
        edits.add(button(backspace, 13, NAVY, null));
        edits.add(button(clear, 13, RUST, null));
        panel.add(edits, BorderLayout.NORTH);

        var keys = new JPanel(new GridLayout(5, 4, 5, 5));
        String[] labels = {"(", ")", "^", "÷", "7", "8", "9", "×", "4", "5", "6", "−",
            "1", "2", "3", "+", "0", ".", "Ans"};
        for (String label : labels) {
            boolean number = "0123456789.".contains(label);
            String tip = label.equals("Ans") ? "Last successful answer" : "Insert " + label;
            Action insert = token(label, label, tip);
            if (label.length() == 1) {
                char typed = switch (label) {
                    case "÷" -> '/';
                    case "×" -> '*';
                    case "−" -> '-';
                    default -> label.charAt(0);
                };
                bind(KeyStroke.getKeyStroke(typed), insert);
            }
            keys.add(button(insert, label.equals("Ans") ? 14 : 18, number ? NAVY : BLUE,
                number ? Color.WHITE : ICE));
        }
        JButton equals = button(evaluate, 22, Color.WHITE, BLUE);
        frame.getRootPane().setDefaultButton(equals);
        keys.add(equals);
        panel.add(keys);
        return panel;
    }

    private JPanel tapePanel() {
        JPanel panel = new JPanel(new BorderLayout(0, 6));
        panel.setBorder(title("Tape"));
        panel.setPreferredSize(new Dimension(221, 300));
        tape.setCellRenderer(new TapeRow());
        // Constrain row width even when one formula is hundreds of characters.
        tape.setFixedCellWidth(168);
        tape.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        tape.addMouseListener(new MouseAdapter() {
            @Override public void mouseClicked(MouseEvent event) {
                if (event.getClickCount() != 2 || !SwingUtilities.isLeftMouseButton(event)) return;
                int index = tape.locationToIndex(event.getPoint());
                if (index >= 0 && tape.getCellBounds(index, index).contains(event.getPoint())) {
                    restore.actionPerformed(new ActionEvent(tape, ActionEvent.ACTION_PERFORMED, ""));
                }
            }
        });
        local(tape, KeyStroke.getKeyStroke("ENTER"), restore);
        restore.setEnabled(false);
        tape.addListSelectionListener(e -> restore.setEnabled(!tape.isSelectionEmpty()));
        panel.add(new JScrollPane(tape, ScrollPaneConstants.VERTICAL_SCROLLBAR_AS_NEEDED,
            ScrollPaneConstants.HORIZONTAL_SCROLLBAR_NEVER));
        JPanel footer = new JPanel(new GridLayout(1, 2, 5, 0));
        footer.add(button(restore, 12, BLUE, null));
        footer.add(button(erase, 12, RUST, null));
        panel.add(footer, BorderLayout.SOUTH);
        return panel;
    }

    private static final class TapeRow implements ListCellRenderer<Session.Entry> {
        private final JPanel line = new JPanel(new BorderLayout(3, 2));
        private final JLabel mode = new JLabel();
        private final JLabel formula = new JLabel("", RIGHT);
        private final JLabel value = new JLabel("", RIGHT);

        TapeRow() {
            mode.setFont(mode.getFont().deriveFont(10f));
            formula.putClientProperty("html.disable", true);
            formula.setFont(MONO.deriveFont(13f));
            value.setFont(MONO.deriveFont(Font.BOLD, 15f));
            line.add(mode, BorderLayout.WEST);
            line.add(formula);
            line.add(value, BorderLayout.SOUTH);
        }

        @Override public Component getListCellRendererComponent(JList<? extends Session.Entry> list,
                Session.Entry entry, int index, boolean selected, boolean focus) {
            line.setBackground(selected ? list.getSelectionBackground()
                : index % 2 == 0 ? Color.WHITE : new Color(0xf2f5f8));
            line.setBorder(createCompoundBorder(focus ? createLineBorder(BLUE) : createEmptyBorder(1, 1, 1, 1),
                createEmptyBorder(5, 6, 6, 6)));
            mode.setText(entry.angle().name());
            mode.setForeground(BLUE);
            formula.setText(entry.expression());
            formula.setForeground(NAVY);
            value.setText(Expression.format(entry.value()));
            value.setForeground(BLUE);
            return line;
        }
    }

    private void calculate() {
        try {
            var entry = session.calculate(input.getText());
            display(Expression.format(entry.value()), false);
            input.setCaretPosition(input.getDocument().getLength());
            rows.add(0, entry);
            if (rows.size() > TAPE_LIMIT) rows.remove(TAPE_LIMIT);
            tape.clearSelection();
            tape.ensureIndexIsVisible(0);
        } catch (IllegalArgumentException ex) {
            display(ex.getMessage(), true);
        }
    }

    private void recall() {
        Session.Entry entry = tape.getSelectedValue();
        if (entry == null) return;
        input.setText(session.recall(entry));
        selectAngle(session.angle());
        display(Expression.format(entry.value()), false);
    }

    private static JMenu menu(JMenuBar bar, String label) {
        JMenu menu = new JMenu(label);
        menu.setMnemonic(label.charAt(0));
        bar.add(menu);
        return menu;
    }

    private static void item(JMenu menu, Action action, char mnemonic, String shortcut) {
        JMenuItem item = new JMenuItem(action);
        item.setMnemonic(mnemonic);
        if (shortcut != null) item.setAccelerator(KeyStroke.getKeyStroke(shortcut));
        menu.add(item);
    }

    private JMenuBar menus() {
        var bar = new JMenuBar();
        JMenu file = menu(bar, "File");
        item(file, action("Quit", "Close calculator", frame::dispose), 'Q', "ctrl Q");
        JMenu edit = menu(bar, "Edit");
        item(edit, action("Cut", "Cut selection", input::cut), 'T', "ctrl X");
        item(edit, action("Copy", "Copy selection", input::copy), 'C', "ctrl C");
        item(edit, action("Paste", "Paste text", input::paste), 'P', "ctrl V");
        item(edit, action("Select All", "Select expression", input::selectAll), 'A', "ctrl A");
        edit.addSeparator();
        item(edit, clear, 'L', null);
        JMenu angle = menu(bar, "Angle");
        var group = new ButtonGroup();
        units.forEach((unit, choose) -> {
            var item = new JRadioButtonMenuItem(choose);
            item.setMnemonic(unit.name().charAt(0));
            item.setAccelerator(KeyStroke.getKeyStroke("ctrl " + unit.name().charAt(0)));
            group.add(item);
            angle.add(item);
        });
        JMenu history = menu(bar, "Tape");
        item(history, restore, 'R', null);
        item(history, erase, 'C', null);
        return bar;
    }
}
