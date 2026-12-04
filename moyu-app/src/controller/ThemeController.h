#ifndef THEMECONTROLLER_H
#define THEMECONTROLLER_H

#include "IController.h"

class ApplicationRuntime;
class ThemeController final : public IController
{
    Q_OBJECT
public:
    explicit ThemeController(ApplicationRuntime &runtime, QObject *parent = nullptr);

signals:


};

#endif // THEMECONTROLLER_H
