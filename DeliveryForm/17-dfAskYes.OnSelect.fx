// Confirm button of the message box. dfAsk is "Start", "Remove" or "Complete".
If(
    dfAsk = "Start",
    Set(dfAsk, "");
    Set(dfBusy, true);
    // Read the current revision, in case the list is out of date.
    Set(dfReread, IfError(
        Refresh('deliveryForms (transport/driver/v1.0)'), false,
        Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)), false,
        !IsBlank(dfFresh.revision)
    ));
    If(
        !dfReread,
        Set(dfBusy, false);
        Notify("Could not read this delivery form. Check your connection and try again.", NotificationType.Error),

        Set(dfStartResult, IfError(
            DeliveryFormStart.Run(Text(dfSelectedDeliveryId), Text(dfFresh.revision)),
            {ok: "false", message: FirstError.Message}
        ));
        If(
            dfStartResult.ok = "true",
            Select(dfLoader),
            IfError(Refresh('deliveryForms (transport/driver/v1.0)'), false, ClearCollect(colDfForms, Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)), false, true);
            Set(dfBusy, false);
            Notify("The delivery was not started. " & dfStartResult.message, NotificationType.Error, 10000)
        )
    ),

    dfAsk = "Remove",
    Set(dfAsk, "");
    Set(dfPhotoBusy, true);
    Set(dfBusy, true);
    Select(dfAttacher),

    Set(dfAsk, "");
    Set(dfConfirmed, true);
    Set(dfBusy, true);
    Select(dfSaver)
)
