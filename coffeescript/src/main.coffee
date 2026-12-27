{
  QWidget, QGridLayout, QPushButton, QLabel, QLineEdit, QListWidget
  QShortcut, QKeySequence, QFontMetrics, AlignmentFlag, QSizePolicyPolicy
} = require '@nodegui/nodegui'
{Calculator, format} = require './engine'

# The same tuple drives the face, tooltip, bound key and action.
banks = [
  [['sin', 'sin', 'S'], ['cos', 'cos', 'C'], ['tan', 'tan', 'T']]
  [['asin', 'asin', 'Shift+S'], ['acos', 'acos', 'Shift+C'], ['atan', 'atan', 'Shift+T']]
]
signs = {'+': '+', '-': '−', '*': '×', '/': '÷', '^': 'xʸ'}

class Demitasse
  constructor: ->
    @calc = new Calculator
    @keys = {}
    @shortcuts = []
    @memory = []
    @window = new QWidget
    @window.setWindowTitle 'Demitasse · Scientific Calculator'
    @window.setObjectName 'body'
    @grid = new QGridLayout
    @window.setLayout @grid
    @grid.setContentsMargins 14, 12, 14, 14
    @grid.setSpacing 6
    @grid.setColumnStretch i, 1 for i in [0..4]
    @grid.setRowStretch i, 1 for i in [3..9]

    @brand = new QLabel
    @brand.setText 'Demitasse'
    @brand.setObjectName 'brand'
    @grid.addWidget @brand, 0, 0, 1, 2
    @button 0, 2, ['angle', 'DEG', 'D', 'Toggle degrees or radians'], 'mode'
    @button 0, 3, ['inverse', 'INV', 'I', 'Switch to inverse trig'], 'mode'
    @button 0, 4, ['memory', 'MEM', 'M', 'Show or hide memory'], 'mode'
    @keys.inverse.setCheckable true
    @keys.memory.setCheckable true
    @keys.memory.setChecked true

    @status = new QLabel
    @grid.addWidget @status, 1, 0, 1, 4
    @operator = new QLabel
    @operator.setObjectName 'pending'
    @operator.setAlignment AlignmentFlag.AlignCenter
    @grid.addWidget @operator, 1, 4
    @readout = new QLineEdit
    @readout.setReadOnly true
    @readout.setAlignment AlignmentFlag.AlignRight
    @grid.addWidget @readout, 2, 0, 1, 5

    @trig = for i in [0..2]
      key = @button 3, i, ["trig#{i}", ''], 'trig'
      {key, shortcut: @bind key}
    @setBank()
    @button 3, 3, ['ln', 'ln', 'L', 'Natural log']
    @button 3, 4, ['log', 'log', 'G', 'Base 10 log']
    for spec, col in [
      ['square', 'x²', 'Q', 'Square'], ['root', '√x', 'R', 'Square root']
      ['reciprocal', '1/x', 'F'], ['factorial', 'x!', '!', 'Factorial']
      ['exp', 'eˣ', 'X', 'Exponential']
    ]
      @button 4, col, spec
    @button 5, 0, ['pi', 'π', 'P']
    @button 5, 1, ['e', 'e', 'E']
    @button 5, 2, ['^', signs['^'], '^', 'Power']
    @button 5, 3, ['CE', 'CE', 'Delete', 'Clear entry'], 'edit'
    @button 5, 4, ['AC', 'AC', 'Esc', 'All clear'], 'clear'
    for digit in [1..9]
      @button 8 - Math.floor((digit - 1) / 3), (digit - 1) % 3, [String(digit), String(digit), String(digit)], 'number'
    @button 9, 0, ['0', '0', '0'], 'number', 2
    @button 9, 2, ['.', '.', '.'], 'number'
    for op, i in ['/', '*', '-', '+']
      @button i + 6, 3, [op, signs[op], op], 'operator'
    @button 6, 4, ['back', 'Back', 'Backspace', 'Backspace'], 'edit'
    @button 7, 4, ['sign', '±', 'F9', 'Change sign'], 'edit'
    equals = @button 8, 4, ['=', '=', '='], 'equals', 1, 2
    @bind equals, 'Return'
    @bind equals, 'Enter'

    @list = new QListWidget
    @list.setToolTip 'Stored values · double-click to recall'
    @list.setSizePolicy QSizePolicyPolicy.Ignored, QSizePolicyPolicy.Ignored
    @list.addEventListener 'itemDoubleClicked', => @act 'recall'
    @list.addEventListener 'currentRowChanged', => @refreshMemory()
    @grid.addWidget @list, 10, 0, 3, 3
    for name, i in ['Store', 'Recall', 'Remove']
      @button i + 10, 3, [name.toLowerCase(), name], 'action', 2

    @window.setStyleSheet require('./style'), false
    @render()
    @window.adjustSize()
    metrics = new QFontMetrics @readout.font()
    @readout.setMinimumWidth metrics.horizontalAdvance('-8.88888888888e+308') + 36
    @window.resize 370, 546
    @keys['0'].setFocus()

  bind: (button, sequence) ->
    shortcut = new QShortcut @window
    shortcut.setKey new QKeySequence sequence if sequence
    shortcut.addEventListener 'activated', => button.click()
    @shortcuts.push shortcut
    shortcut

  button: (row, col, [id, text, key, hint], style = 'science', w = 1, h = 1) ->
    b = @keys[id] = new QPushButton
    b.setObjectName style
    b.setText text
    b.setSizePolicy QSizePolicyPolicy.Expanding, QSizePolicyPolicy.Expanding
    b.setMinimumSize 52, (if style is 'action' then 24 else 32)
    if key
      b.setToolTip "#{hint ? text}  ·  #{key}"
      @bind b, key
    b.addEventListener 'clicked', => @act id
    @grid.addWidget b, row, col, h, w
    b

  setBank: ->
    @bank = banks[Number @keys.inverse.isChecked()]
    for {key, shortcut}, i in @trig
      [action, label, sequence] = @bank[i]
      key.setText label
      key.setToolTip "#{action}  ·  #{sequence}"
      shortcut.setKey new QKeySequence sequence

  refreshMemory: ->
    selected = @list.currentRow() >= 0
    @keys.recall.setEnabled selected
    @keys.remove.setEnabled selected
    @keys.store.setEnabled not @calc.error

  act: (id) ->
    row = @list.currentRow()
    switch id
      when 'inverse' then @setBank()
      when 'memory'
        for widget in [@list, @keys.store, @keys.recall, @keys.remove]
          widget.setVisible @keys.memory.isChecked()
      when 'store'
        @memory.push @calc.value
        @list.addItems [format @calc.value]
        @list.setCurrentRow @memory.length - 1
      when 'recall' then @calc.accept @memory[row] if row >= 0
      when 'remove'
        @memory.splice row, 1
        @list.takeItem row
      else
        id = @bank[Number id.slice(-1)][0] if id.startsWith 'trig'
        @calc.press id
    @render()

  render: ->
    @keys.angle.setText if @calc.degrees then 'DEG' else 'RAD'
    @operator.setText signs[@calc.pending?.op] ? ''
    @readout.setText @calc.readout()
    if @calc.error
      @status.setText "Error · #{@calc.error}"
      @status.setStyleSheet 'color: #ffb9a8;'
    else
      @status.setText if @keys.inverse.isChecked() then 'INVERSE  ·  Shift + S / C / T' else 'TRIG  ·  S / C / T'
      @status.setStyleSheet 'color: #95daca;'
    @refreshMemory()

global.demitasse = new Demitasse
global.demitasse.window.show()
