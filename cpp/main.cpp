#include "window.hpp"

#include <QApplication>

int main(int argc, char **argv) {
    QApplication app(argc, argv);
    app.setApplicationName("Bench");
    Window window;
    window.show();
    return app.exec();
}
