#include "window.hpp"

#include <QApplication>
#include <QButtonGroup>
#include <QClipboard>
#include <QDockWidget>
#include <QFontDatabase>
#include <QGridLayout>
#include <QKeyEvent>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QPainter>
#include <QPushButton>
#include <QShortcut>
#include <QStatusBar>
#include <QStyledItemDelegate>
#include <QToolBar>
#include <QToolButton>

using namespace bench;
Q_DECLARE_METATYPE(Record)

namespace {

QFont face(int pixels, QFont::Weight weight = QFont::Normal, bool fixed = false) {
    auto font = fixed ? QFontDatabase::systemFont(QFontDatabase::FixedFont)
                      : QApplication::font();
    font.setPixelSize(pixels);
    font.setWeight(weight);
    return font;
}

QString angleName(Angle angle) {
    return angle == Angle::degrees ? "DEG" : "RAD";
}

QIcon symbol(const QString &name) {
    QPixmap pixmap(48, 48);
    pixmap.setDevicePixelRatio(2);
    pixmap.fill(Qt::transparent);
    QPainter p(&pixmap);
    p.setRenderHint(QPainter::Antialiasing);
    p.setPen(QPen(QColor("#324858"), 1.75, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    if (name == "copy") {
        p.drawRoundedRect(8, 8, 12, 13, 1, 1);
        p.drawPolyline(QPolygon({{5,16}, {3,16}, {3,3}, {15,3}, {15,5}}));
    } else if (name == "journal") {
        p.drawRoundedRect(2, 4, 20, 16, 1, 1);
        p.drawLine(14, 4, 14, 20);
    } else {
        p.setPen(Qt::NoPen);
        p.setBrush(QColor("#08685f"));
        p.drawRoundedRect(0, 0, 24, 24, 5, 5);
        p.setPen(QPen(QColor("#a3f4d8"), 2, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        p.drawPolyline(QPolygon({{3,13},{7,13},{10,5},{14,19},{17,11},{21,11}}));
    }
    return QIcon(pixmap);
}

// Keep the dock's standard title bar, scrolling and keyboard selection.
class JournalRow final : public QStyledItemDelegate {
    const Session &session;
public:
    JournalRow(QListWidget *view, const Session &session)
        : QStyledItemDelegate(view), session(session) {}

    QSize sizeHint(const QStyleOptionViewItem &, const QModelIndex &) const override {
        return {170, 84};
    }

    void paint(QPainter *p, const QStyleOptionViewItem &opt, const QModelIndex &index) const override {
        const Record item = index.data(Qt::UserRole).value<Record>();
        const auto area = opt.rect.adjusted(14, 0, -14, 0);
        const bool selected = opt.state & QStyle::State_Selected;
        const bool hover = opt.state & QStyle::State_MouseOver;
        p->save();
        p->fillRect(opt.rect, QColor(selected ? "#d2ece7" : hover ? "#edf4f6" : "#fafcfd"));
        p->setPen(QColor("#d4dce0"));
        p->drawLine(area.bottomLeft(), area.bottomRight());
        p->setPen(QColor("#587080"));
        p->setFont(face(11, QFont::DemiBold));
        p->drawText(area.adjusted(0, 8, 0, 0), Qt::AlignTop | Qt::AlignLeft,
                    QString("#%1").arg(index.data(Qt::UserRole + 1).toInt(), 2, 10, QChar('0')));
        p->drawText(area.adjusted(0, 8, 0, 0), Qt::AlignTop | Qt::AlignRight, angleName(item.angle));
        p->setFont(face(14, QFont::Normal, true));
        p->setPen(QColor("#40545f"));
        p->drawText(area.adjusted(0, 27, 0, 0), Qt::AlignTop | Qt::AlignRight,
                    p->fontMetrics().elidedText(QString::fromStdString(item.expression),
                                               Qt::ElideMiddle, area.width()));
        p->setPen(QColor("#096359"));
        const QString text = QString::fromStdString(format(item.result, session.notation));
        int size = 18;
        do p->setFont(face(size--, QFont::DemiBold, true));
        while (size >= 12 && p->fontMetrics().horizontalAdvance(text) > area.width());
        p->drawText(area.adjusted(0, 0, 0, -9), Qt::AlignBottom | Qt::AlignRight, text);
        p->restore();
    }
};

struct Key {
    const char *caption;
    const char *token;
    const char *tip;
    const char *tint = "#dce6ea";
};

const Key scientific[] = {
    {"sin", "sin(", "Sine"}, {"cos", "cos(", "Cosine"}, {"tan", "tan(", "Tangent"},
    {"asin", "asin(", "Inverse sine"}, {"acos", "acos(", "Inverse cosine"}, {"atan", "atan(", "Inverse tangent"},
    {"ln", "ln(", "Natural logarithm"}, {"log₁₀", "log10(", "Base 10 logarithm"}, {"exp", "exp(", "Natural exponential"},
    {"x²", "sq(", "Square"}, {"√x", "sqrt(", "Square root"}, {"1/x", "inv(", "Reciprocal"},
    {"π", "pi", "Pi"}, {"e", "e", "Euler’s number"}, {"x!", "!", "Postfix factorial"},
    {"(", "(", "Open parenthesis"}, {")", ")", "Close parenthesis"}, {"xʸ", "^", "Raise to a power"}
};

const Key numeric[] = {
    {"Ans", "Ans", "Previous answer"}, {"EE", "E", "Decimal exponent, as in 1E-3"},
    {"⌫", "erase", "Backspace", "#f3dfcc"}, {"AC", "clear", "Clear input (Esc)", "#f3dfcc"},
    {"7", "7", "", "white"}, {"8", "8", "", "white"}, {"9", "9", "", "white"}, {"÷", "/", "Divide", "#badbd7"},
    {"4", "4", "", "white"}, {"5", "5", "", "white"}, {"6", "6", "", "white"}, {"×", "*", "Multiply", "#badbd7"},
    {"1", "1", "", "white"}, {"2", "2", "", "white"}, {"3", "3", "", "white"}, {"−", "-", "Subtract", "#badbd7"},
    {"0", "0", "", "white"}, {".", ".", "Decimal point", "white"}, {"=", "=", "Calculate (Enter)", "#09766b"},
    {"+", "+", "Add", "#badbd7"}
};

} // namespace

class Editor final : public QLineEdit {
    Session &session;

    void prepare(const QString &text) {
        if (!session.isCommitted()) return;
        session.edit();
        if (!text.isEmpty() && QString("+-*/^!×÷−").contains(text.front())) setText("Ans");
        else selectAll();
    }

public:
    Editor(QWidget *parent, Session &session) : QLineEdit(parent), session(session) {}

    void put(const QString &token) {
        prepare(token);
        insert(token);
    }

protected:
    void mousePressEvent(QMouseEvent *event) override {
        session.edit();
        QLineEdit::mousePressEvent(event);
    }

    void keyPressEvent(QKeyEvent *event) override {
        if (event->key() == Qt::Key_Equal &&
            !(event->modifiers() & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier))) {
            emit returnPressed();
            return;
        }
        if (event->matches(QKeySequence::Paste)) prepare(QApplication::clipboard()->text());
        else if (event->key() == Qt::Key_Left || event->key() == Qt::Key_Right ||
                 event->key() == Qt::Key_Home || event->key() == Qt::Key_End ||
                 event->matches(QKeySequence::SelectAll)) session.edit();
        else if (!event->text().isEmpty() && event->text().front().isPrint() &&
                 !(event->modifiers() & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier)))
            prepare(event->text());
        QLineEdit::keyPressEvent(event);
    }
};

Window::Window() {
    setWindowTitle("Bench — Scientific calculator");
    setWindowIcon(symbol("bench"));
    setFont(face(14));
    buildPanel();
    buildJournal();
    buildTools();
    status = new QLabel(this);
    mode = new QLabel(this);
    statusBar()->addWidget(status, 1);
    statusBar()->addPermanentWidget(mode);
    statusBar()->setFont(face(13));
    new QShortcut(QKeySequence(Qt::Key_Escape), this, [this] { activate("clear"); });
    new QShortcut(QKeySequence("Ctrl+Q"), this, [this] { close(); });
    render();
    input->setFocus();
    resize(932, 622);
}

void Window::buildPanel() {
    auto *panel = new QWidget(this);
    setCentralWidget(panel);
    auto *layout = new QGridLayout(panel);
    layout->setContentsMargins(18, 16, 14, 14);
    layout->setHorizontalSpacing(18);
    layout->setVerticalSpacing(14);
    layout->setColumnStretch(0, 3);
    layout->setColumnStretch(1, 4);
    layout->setRowStretch(1, 1);

    auto *screen = new QFrame(panel);
    screen->setStyleSheet("QFrame { background: #112d37; border-radius: 7px; }"
                          "QLineEdit { background: #112d37; color: #eaf6fa; padding: 3px;"
                          "border: 1px solid transparent; border-radius: 3px; }"
                          "QLineEdit:focus { border: 1px solid #6799a2; }");
    auto *display = new QVBoxLayout(screen);
    display->setContentsMargins(16, 14, 16, 12);
    display->setSpacing(8);
    input = new Editor(screen, session);
    input->setAlignment(Qt::AlignRight);
    input->setAccessibleName("Expression");
    input->setFont(face(21, QFont::Normal, true));
    input->setMaxLength(limit + 1); // Reject a truncated paste, never evaluate its prefix.
    input->setPlaceholderText("Enter an expression");
    auto palette = input->palette();
    palette.setColor(QPalette::PlaceholderText, QColor("#acc4ce"));
    input->setPalette(palette);
    result = new QLabel(screen);
    result->setAccessibleName("Result");
    result->setObjectName("result");
    result->setAlignment(Qt::AlignRight | Qt::AlignVCenter);
    result->setFixedHeight(64);
    result->setMinimumWidth(390);
    result->setSizePolicy(QSizePolicy::Ignored, QSizePolicy::Fixed);
    display->addWidget(input);
    display->addWidget(result);
    layout->addWidget(screen, 0, 0, 1, 2);

    connect(input, &QLineEdit::returnPressed, this, &Window::evaluate);
    connect(input, &QLineEdit::textEdited, this, [this] {
        session.edit();
        render();
    });
    auto addGrid = [&](int column, const QString &heading, const auto &keys, int columns) {
        auto *stack = new QVBoxLayout;
        stack->setSpacing(9);
        auto *title = new QLabel(heading, panel);
        title->setFont(face(12, QFont::Bold));
        stack->addWidget(title);
        auto *grid = new QGridLayout;
        grid->setSpacing(7);
        stack->addLayout(grid, 1);
        layout->addLayout(stack, 1, column);
        auto *buttons = new QButtonGroup(panel);
        buttons->setExclusive(false);
        int index = 0;
        for (const auto &key : keys) {
            auto *button = new QPushButton(key.caption, panel);
            button->setMinimumSize(63, 40);
            button->setSizePolicy(QSizePolicy::Ignored, QSizePolicy::Expanding);
            button->setFont(face(column == 0 ? 17 : index < 4 ? 16 : 23, QFont::Medium));
            button->setToolTip(key.tip);
            button->setObjectName(key.token);
            auto colors = button->palette();
            colors.setColor(QPalette::Button, QColor(key.tint));
            colors.setColor(QPalette::ButtonText, QColor(button->text() == "=" ? "white" : "#122f3b"));
            button->setPalette(colors);
            buttons->addButton(button, index);
            grid->addWidget(button, index / columns, index % columns);
            ++index;
        }
        connect(buttons, &QButtonGroup::buttonClicked, this,
                [this](QAbstractButton *button) { activate(button->objectName()); });
    };
    addGrid(0, "SCIENTIFIC", scientific, 3);
    addGrid(1, "KEYPAD", numeric, 4);
}

void Window::buildJournal() {
    dock = new QDockWidget("Journal", this);
    dock->setAllowedAreas(Qt::LeftDockWidgetArea | Qt::RightDockWidgetArea);
    auto *body = new QWidget(dock);
    auto *layout = new QVBoxLayout(body);
    layout->setContentsMargins(0, 0, 8, 8);
    journal = new QListWidget(body);
    journal->setItemDelegate(new JournalRow(journal, session));
    journal->setMinimumWidth(216);
    journal->setMouseTracking(true);
    journal->setVerticalScrollMode(QAbstractItemView::ScrollPerPixel);
    journal->setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    journal->setToolTip("Double-click or press Enter to restore a calculation");
    layout->addWidget(journal);
    clearHistory = new QAction("Clear history", this);
    auto *button = new QToolButton(body);
    button->setDefaultAction(clearHistory);
    button->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
    layout->addWidget(button);
    dock->setWidget(body);
    addDockWidget(Qt::RightDockWidgetArea, dock);
    connect(clearHistory, &QAction::triggered, this, [this] {
        journal->clear();
        clearHistory->setEnabled(false);
        input->setFocus();
    });
    connect(journal, &QListWidget::itemActivated, this, [this](QListWidgetItem *row) {
        auto entry = row->data(Qt::UserRole).value<Record>();
        session.recall(entry);
        angles->button(int(entry.angle))->setChecked(true);
        input->setText(QString::fromStdString(entry.expression));
        input->setFocus();
        render();
        status->setText("  Recalled expression and original Ans");
    });
}

void Window::buildTools() {
    auto *tools = addToolBar("Controls");
    tools->setToolButtonStyle(Qt::ToolButtonTextBesideIcon);
    tools->setIconSize({20, 20});
    tools->setMinimumHeight(48);
    tools->setAllowedAreas(Qt::TopToolBarArea | Qt::BottomToolBarArea);
    auto *mark = new QLabel(tools);
    mark->setPixmap(symbol("bench").pixmap(24));
    mark->setMargin(6);
    tools->addWidget(mark);
    auto *brand = new QLabel("Bench   ", tools);
    brand->setFont(face(19, QFont::Bold));
    tools->addWidget(brand);
    tools->addSeparator();
    angles = new QButtonGroup(tools);
    for (auto angle : {Angle::degrees, Angle::radians}) {
        auto *button = new QToolButton(tools);
        button->setText(angleName(angle));
        button->setFont(face(13, QFont::DemiBold));
        button->setCheckable(true);
        button->setChecked(angle == session.angle);
        angles->addButton(button, int(angle));
        tools->addWidget(button);
    }
    connect(angles, &QButtonGroup::idClicked, this, [this](int id) {
        session.angle = Angle(id);
        render(errorMessage);
        input->setFocus();
    });
    tools->addSeparator();
    auto *engineering = tools->addAction("Engineering");
    engineering->setCheckable(true);
    engineering->setShortcut(QKeySequence("Ctrl+Shift+E"));
    connect(engineering, &QAction::toggled, this, [this](bool enabled) {
        session.notation = enabled ? Notation::engineering : Notation::normal;
        journal->viewport()->update();
        render(errorMessage);
        input->setFocus();
    });
    auto *space = new QWidget(tools);
    space->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Preferred);
    tools->addWidget(space);
    copy = tools->addAction(symbol("copy"), "Copy result");
    copy->setShortcut(QKeySequence("Ctrl+Shift+C"));
    connect(copy, &QAction::triggered, this, [this] {
        QApplication::clipboard()->setText(QString::fromStdString(session.display()));
        status->setText("  Copied result");
        input->setFocus();
    });
    auto *toggle = dock->toggleViewAction();
    toggle->setIcon(symbol("journal"));
    toggle->setShortcut(QKeySequence("Ctrl+J"));
    tools->addAction(toggle);
}

void Window::render(const QString &message) {
    errorMessage = message;
    const bool failed = !message.isEmpty();
    const QString value = failed ? message : QString::fromStdString(session.display());
    result->setStyleSheet(failed ? "color: #ffbc94;" : "color: #95f6d6;");
    int size = failed ? 21 : 46;
    do result->setFont(face(size--, QFont::Medium, !failed));
    while (size > 12 && result->fontMetrics().horizontalAdvance(value) > result->minimumWidth());
    result->setText(value);
    mode->setText(QString("%1     •     %2     •     %3 significant digits   ")
                  .arg(angleName(session.angle), session.notation == Notation::normal ? "Normal" : "Engineering")
                  .arg(digits));
    if (failed) status->setText("  Edit the expression to retry");
    else if (session.isCommitted()) status->setText("  Calculated");
    else if (session.answer()) status->setText("  Displaying previous result");
    else status->setText(input->text().isEmpty() ? "  Ready" : "  Editing");
    copy->setEnabled(!failed && session.answer().has_value());
    clearHistory->setEnabled(journal->count() > 0);
}

void Window::activate(const QString &key) {
    input->setFocus();
    if (key == "=") evaluate();
    else if (key == "clear") {
        session.clear();
        input->clear();
        render();
    } else if (key == "erase") input->backspace();
    else input->put(key);
}

void Window::evaluate() {
    auto expression = input->text();
    expression.replace("π", "pi").replace("−", "-").replace("×", "*").replace("÷", "/");
    try {
        const auto entry = session.calculate(expression.toStdString());
        auto *row = new QListWidgetItem;
        row->setData(Qt::UserRole, QVariant::fromValue(entry));
        row->setData(Qt::UserRole + 1, journal->count() + 1);
        row->setData(Qt::AccessibleTextRole, expression + " = " + QString::fromStdString(session.display()));
        row->setToolTip(expression.toHtmlEscaped());
        journal->insertItem(0, row);
        journal->scrollToTop();
        render();
    } catch (const Error &error) {
        render(QString::fromUtf8(error.what()));
    }
}
