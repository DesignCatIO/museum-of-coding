#pragma once

#include "engine.hpp"
#include <QMainWindow>

class QButtonGroup;
class QLabel;
class QListWidget;
class Editor;

class Window final : public QMainWindow {
public:
    Window();

private:
    bench::Session session;
    QString errorMessage;
    Editor *input;
    QLabel *result;
    QLabel *mode;
    QLabel *status;
    QButtonGroup *angles;
    QListWidget *journal;
    QAction *copy;
    QAction *clearHistory;
    QDockWidget *dock;

    void buildPanel();
    void buildJournal();
    void buildTools();
    void render(const QString &message = {});
    void evaluate();
    void activate(const QString &key);
};
