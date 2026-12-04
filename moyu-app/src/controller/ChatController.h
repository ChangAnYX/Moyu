#ifndef CHATCONTROLLER_H
#define CHATCONTROLLER_H

#include "IController.h"

class ApplicationRuntime;
class ChatController : public IController
{
    Q_OBJECT
public:
    explicit ChatController(ApplicationRuntime &runtime, QObject *parent = nullptr);

signals:

};

#endif // CHATCONTROLLER_H
