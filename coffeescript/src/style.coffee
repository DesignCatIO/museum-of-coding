module.exports = """
QWidget#body { background: #302729; }
QLabel { color: #f5ede0; font: bold 12px 'DejaVu Sans'; padding: 0 3px; }
QLabel#brand { font: italic bold 19px 'DejaVu Serif'; }
QLabel#pending { color: #ffc585; font-size: 17px; }
QLineEdit, QListWidget {
  background: #f7f3ea; color: #302729;
  border: 2px solid transparent; border-radius: 5px;
  selection-background-color: #146961; selection-color: white;
}
QLineEdit { font: 24px 'DejaVu Sans Mono'; padding: 9px; }
QListWidget { font: 13px 'DejaVu Sans Mono'; padding: 3px; }
QListWidget::item { padding: 3px; }
QPushButton {
  background: #504347; color: #fff6eb; border: 2px solid transparent;
  border-radius: 5px; padding: 2px 3px; font: 15px 'DejaVu Sans';
}
QPushButton#mode { font: bold 13px 'DejaVu Sans'; }
QPushButton#mode:checked { background: #9bd7c7; color: #143f38; }
QPushButton#trig { color: #adf6e3; }
QPushButton#number { background: #e9dfd3; color: #302729; font-size: 19px; }
QPushButton#operator { background: #846556; font-size: 22px; }
QPushButton#equals { background: #edb071; color: #302729; font: bold 26px 'DejaVu Sans'; }
QPushButton#edit { background: #645255; }
QPushButton#clear { background: #994636; }
QPushButton#action { font-size: 13px; }
QPushButton:disabled { color: #b2a2a0; }
QPushButton:hover { border-color: #dda574; }
QPushButton:focus, QListWidget:focus, QLineEdit:focus { border-color: #1bb9ab; }
QPushButton:pressed { border-color: white; padding-top: 4px; padding-bottom: 0px; }
"""
