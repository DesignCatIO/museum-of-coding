#include "window.hpp"

#include <QApplication>
#include <QClipboard>
#include <QDockWidget>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QPushButton>
#include <QTest>

#include <iostream>

int main(int argc, char **argv) {
    QApplication app(argc, argv);
    Window window;
    window.show();
    window.activateWindow();
    if (!QTest::qWaitForWindowExposed(&window)) return 1;
    auto *input = window.findChild<QLineEdit *>();
    auto *result = window.findChild<QLabel *>("result");
    auto *journal = window.findChild<QListWidget *>();
    auto *dock = window.findChild<QDockWidget *>();
    int errors = 0;
    auto check = [&](bool ok, const QString &description) {
        if (!ok) {
            std::cerr << description.toStdString() << " (" << input->text().toStdString()
                      << ", " << result->text().toStdString() << ")\n";
            ++errors;
        }
    };
    auto key = [&](Qt::Key k) { QTest::keyClick(input, k); };
    auto type = [&](const QString &keys) { QTest::keyClicks(input, keys); };
    auto click = [&](QString name) {
        for (auto *button : window.findChildren<QAbstractButton *>()) {
            if (button->text() == name) {
                QTest::mouseClick(button, Qt::LeftButton);
                return;
            }
        }
        check(false, "Missing button " + name);
    };
    auto submit = [&](QString value) {
        key(Qt::Key_Return);
        check(result->text() == value, "Expected " + value);
    };
    auto layout = [&] {
        app.processEvents();
        for (auto *button : window.findChildren<QPushButton *>()) {
            check(button->isVisible() && button->fontMetrics().horizontalAdvance(button->text())
                  + 8 <= button->width(), "Key width " + button->text());
            check(button->fontMetrics().height() + 6 <= button->height(), "Key height " + button->text());
        }
        check(result->fontMetrics().horizontalAdvance(result->text()) <= result->width(), "Result width");
        check(result->fontMetrics().height() <= result->height(), "Result height");
        check(input->width() >= 390 && input->height() >= input->fontMetrics().height(), "Input geometry");
    };
    layout();
    check(input->hasFocus(), "Startup focus");
    type("12345*10");
    submit("123450");
    check(journal->count() == 1, "Single commit");
    click("Engineering");
    check(result->text() == "123.45e3", "Engineering");
    QTest::keyClick(input, Qt::Key_E, Qt::ControlModifier | Qt::ShiftModifier);
    check(result->text() == "123450", "Normal shortcut");
    type("/10");
    submit("12345");
    QTest::keyClick(input, Qt::Key_C, Qt::ControlModifier | Qt::ShiftModifier);
    check(app.clipboard()->text() == "12345", "Copy result");
    type("1/0");
    submit("Division by zero");
    click("RAD");
    check(result->text() == "Division by zero", "Keep error across mode change");
    check(journal->count() == 2, "Rejected calculation absent");
    key(Qt::Key_Backspace);
    click("2");
    click("=");
    check(result->text() == "0.5", "Corrected value");
    click("cos");
    click("π");
    click(")");
    submit("-1");
    click("DEG");
    click("sin");
    type("30)");
    submit("0.5");
    journal->setCurrentRow(1);
    QTest::keyClick(journal, Qt::Key_Return);
    check(input->text() == "cos(pi)", "Restore expression");
    submit("-1");
    click("÷");
    click("2");
    submit("-0.5");
    type("123");
    key(Qt::Key_Left);
    key(Qt::Key_Backspace);
    submit("13");
    key(Qt::Key_Escape);
    check(input->text().isEmpty(), "Clear");
    type("-1.23456789012e-200");
    submit("-1.23456789012e-200");
    window.resize(window.minimumSizeHint());
    layout();
    std::cout << "Minimum " << window.width() << "x" << window.height() << '\n';
    type("3+4");
    key(Qt::Key_Equal);
    check(result->text() == "7", "Equals shortcut");
    app.clipboard()->setText(QString(600, '9'));
    QTest::keyClick(input, Qt::Key_V, Qt::ControlModifier);
    submit("Input exceeds 512 characters");
    key(Qt::Key_Escape);
    type("Ans");
    submit("7");
    click("Clear history");
    check(journal->count() == 0, "Clear journal");
    dock->setFloating(true);
    check(dock->isFloating(), "Float journal");
    dock->setFloating(false);
    click("Journal");
    check(dock->isHidden(), "Hide journal");
    click("Journal");
    check(!dock->isHidden(), "Show journal");
    window.close();
    return errors != 0;
}
