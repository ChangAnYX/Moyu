pragma Singleton

import QtQml

QtObject {
    signal changed(string entityKey, var scope)
}
