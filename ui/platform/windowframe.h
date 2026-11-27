#pragma once

class QQuickWindow;

// Installs the native frameless behavior before the QML window is shown.
bool installWindowFrame(QQuickWindow *window);
