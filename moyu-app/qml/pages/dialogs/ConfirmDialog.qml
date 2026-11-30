import MoyuApp
import DesignKit as DK
DK.ConfirmDialog {
    id: root
    objectName: "confirmDialog"
    property string actionKind: ""
    property string targetId: ""
    signal confirmed(string kind, string targetId)
    onAccepted: confirmed(actionKind, targetId)

    function openFor(kind: string, id: string): void {
        const definition = AppController.confirmDefinition(kind, id);
        if (!definition.heading)
            return;
        actionKind = kind;
        targetId = id;
        heading = definition.heading;
        message = definition.message;
        open();
    }

}

