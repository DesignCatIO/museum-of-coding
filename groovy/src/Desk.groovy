package ledger

import groovy.swing.SwingBuilder
import java.awt.*
import java.util.List
import javax.swing.*
import javax.swing.plaf.metal.DefaultMetalTheme
import javax.swing.plaf.metal.MetalLookAndFeel
import static javax.swing.BorderFactory.*
import static java.awt.BorderLayout.*

class Desk {
    static final Color INK = new Color(0x163453)
    static final Color RED = new Color(0xA02923)
    static final Color SLATE = new Color(0xCBD6E4)
    static final Color IVORY = new Color(0xFFFDF3)
    static final Color GLASS = new Color(0xEBF2DA)
    static final Map LABELS = [
        sign:'±', back:'⌫', '=':'Total  =', pi:'π', square:'x²', sqrt:'√x',
        recip:'1/x', '^':'xʸ', exp:'eˣ', fact:'n!', mode:'DEG', paper:'Clear tape'
    ]
    static final Map HELP = [
        sign:'Change sign (F9)', back:'Backspace', '=':'Total or repeat (Enter)',
        CE:'Clear entry (Delete)', AC:'Clear calculation (Esc)',
        '^':'Raise to a power (^)', fact:'Factorial (!)', sqrt:'Square root',
        ln:'Natural logarithm', log:'Base-10 logarithm', exp:'Exponential',
        pi:'Pi (p)', e:'Euler’s number (e)', mode:'Switch between degrees and radians (F3)',
        paper:'Remove the printed receipts only', shift:'Toggle inverse trigonometry (F2)'
    ]
    static final List TRIG = ['sin', 'cos', 'tan']
    final Register register = new Register()
    final SwingBuilder ui = new SwingBuilder()
    final Map<String, AbstractButton> keys = [:]
    JFrame window

    static void main(String[] args) {
        SwingUtilities.invokeLater {
            MetalLookAndFeel.setCurrentTheme(new DefaultMetalTheme())
            UIManager.setLookAndFeel(new MetalLookAndFeel())
            new Desk().open()
        }
    }

    private static def surround(String caption) {
        createCompoundBorder(createTitledBorder(createEtchedBorder(), caption),
            createEmptyBorder(3, 6, 6, 6))
    }

    void open() {
        assert SwingUtilities.eventDispatchThread
        window = ui.frame(title:'Ledger 39   •   Groovy adding machine',
                defaultCloseOperation: JFrame.DISPOSE_ON_CLOSE) {
            panel(layout:new BorderLayout(8, 0), border:createEmptyBorder(8, 8, 8, 8)) {
                panel(constraints:CENTER, layout:new BorderLayout(0, 5)) {
                    panel(constraints:NORTH, layout:new BorderLayout(0, 4),
                            border:surround('Accumulator')) {
                        label(id:'state', name:'state', constraints:NORTH, foreground:INK,
                            font:new Font('Dialog', Font.BOLD, 13))
                        label(id:'readout', name:'readout', constraints:CENTER,
                            horizontalAlignment:SwingConstants.RIGHT,
                            border:createCompoundBorder(createLoweredBevelBorder(),
                                createEmptyBorder(5, 10, 5, 10)),
                            font:new Font('Monospaced', Font.BOLD, 30), opaque:true,
                            foreground:INK, background:GLASS)
                        label(id:'notice', name:'notice', constraints:SOUTH,
                            font:new Font('Dialog', Font.BOLD, 13))
                    }
                    panel(constraints:CENTER, layout:new BorderLayout(0, 5)) {
                        panel(constraints:NORTH, layout:new GridLayout(3, 5, 5, 5),
                                border:surround('Functions    ·    Shift for inverse sine, cosine and tangent')) {
                            ['shift','sin','cos','tan','mode',
                             'square','sqrt','recip','^','fact',
                             'ln','log','exp','pi','e'].each { addKey(it, true) }
                        }
                        panel(constraints:CENTER, layout:new GridLayout(5, 4, 6, 6),
                                border:surround('Entry')) {
                            ['AC','CE','back','/',
                             '7','8','9','*',
                             '4','5','6','-',
                             '1','2','3','+',
                             'sign','0','.','='].each { addKey(it, false) }
                        }
                    }
                }
                panel(constraints:EAST, layout:new BorderLayout(0, 7), border:surround('Paper tape')) {
                    label(id:'count', name:'count', constraints:NORTH, foreground:INK,
                        font:new Font('Monospaced', Font.BOLD, 13))
                    scrollPane(constraints:CENTER, border:createLoweredBevelBorder(),
                            verticalScrollBarPolicy:JScrollPane.VERTICAL_SCROLLBAR_ALWAYS) {
                        textArea(id:'paper', name:'receipts', editable:false, columns:25,
                            rows:10, font:new Font('Monospaced', Font.PLAIN, 14),
                            margin:new Insets(8, 7, 8, 7), foreground:INK, background:IVORY)
                    }
                    addKey('paper', true, SOUTH)
                }
            }
        }
        update()
        bindings()
        window.pack()
        window.minimumSize = window.size
        window.setLocationRelativeTo(null)
        window.visible = true
        keys['0'].requestFocusInWindow()
    }

    private void addKey(String key, boolean small, String position = null) {
        boolean operation = register.math.binary.containsKey(key)
        Color fill = key == '=' ? RED : key in ['AC','CE'] ? new Color(0xF1D8CD) :
            operation || key in ['mode','shift'] ? SLATE : small ? new Color(0xE4E8ED) : IVORY
        Map options = [name:key, text:LABELS[key] ?: Register.GLYPHS[key] ?: key,
            margin:new Insets(2, 3, 2, 3), foreground:key == '=' ? Color.WHITE : INK, background:fill,
            preferredSize:new Dimension(small ? 80 : 100, small ? 35 : 48),
            font:new Font('Dialog', Font.BOLD, small ? 15 : key == '=' ? 18 : 21),
            toolTipText:HELP[key], actionPerformed:{ dispatch(key) }]
        if (position) options.constraints = position
        keys[key] = key == 'shift' ? ui.toggleButton(options) : ui.button(options)
    }

    private void dispatch(String key) {
        if (key != 'shift') {
            boolean inverse = keys.shift.selected && key in TRIG
            register.press(inverse ? 'a' + key : key)
        }
        update()
    }

    private void update() {
        assert SwingUtilities.eventDispatchThread
        boolean inverse = keys.shift.selected
        keys.shift.text = inverse ? 'Shift •' : 'Shift'
        TRIG.each { name ->
            keys[name].text = inverse ? name + '⁻¹' : name
            keys[name].toolTipText = inverse ? 'Inverse ' + name : 'Shift for inverse ' + name
        }
        String angle = register.math.degrees ? 'DEG' : 'RAD'
        keys.mode.text = angle
        ui.readout.text = register.display
        ui.readout.foreground = register.error ? RED : INK
        String state = 'Ready'
        if (register.pending) {
            state = Arithmetic.format(register.left) + '   ' + Register.GLYPHS[register.pending]
        } else if (register.repeatOp) {
            state = 'Repeat   ' + Register.GLYPHS[register.repeatOp] + '   ' +
                Arithmetic.format(register.repeatValue)
        }
        ui.state.text = angle + (inverse ? '    INV' : '') + '     |     ' + state
        ui.notice.foreground = register.error ? RED : INK
        ui.notice.text = register.error ? register.error + '  ·  CE to re-enter' :
            'Delete   Clear entry      Esc   All clear      Enter   Total'
        ui.count.text = String.format('LEDGER 39     %03d / 100', register.tape.size())
        String printed = register.tape.join('\n\n')
        if (ui.paper.text != printed) {
            ui.paper.text = printed
            ui.paper.caretPosition = printed.size()
        }
    }

    private void bindings() {
        JRootPane root = window.rootPane
        Map shortcuts = ['ENTER':'=', 'BACK_SPACE':'back', 'DELETE':'CE', 'ESCAPE':'AC',
            'F2':'shift', 'F3':'mode', 'F9':'sign', 'typed !':'fact', 'typed p':'pi', 'typed e':'e']
        '0123456789.+-*/^='.each { key -> shortcuts['typed ' + key] = key }
        shortcuts.each { stroke, key ->
            String id = 'ledger-' + key
            KeyStroke code = KeyStroke.getKeyStroke(stroke)
            // The read-only tape normally consumes typing and correction keys.
            // Retain Swing's navigation and copy bindings for all other strokes.
            def button = keys[key]
            Action action = ui.action(closure:{
                button.requestFocusInWindow()
                button.doClick(0)
            })
            root.getInputMap(JComponent.WHEN_IN_FOCUSED_WINDOW).put(code, id)
            root.actionMap.put(id, action)
            ui.paper.inputMap.put(code, id)
            ui.paper.actionMap.put(id, action)
        }
        root.getInputMap(JComponent.WHEN_IN_FOCUSED_WINDOW).put(KeyStroke.getKeyStroke('ctrl Q'), 'close')
        root.actionMap.put('close', ui.action(closure:{ window.dispose() }))
    }
}
