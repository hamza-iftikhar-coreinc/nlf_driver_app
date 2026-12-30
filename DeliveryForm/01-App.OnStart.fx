// The screen uses the driverLoads, deliveryForms, products and stateMiles tables,
// and the DeliveryFormStart, DeliveryFormSave and DeliveryFormComplete flows.
Set(dfView, "Loads");
Set(dfBusy, true);
Set(dfCanEdit, false);
Set(dfAsk, "");
Set(dfPickFor, "");
Set(dfCompleting, false);
Set(dfConfirmed, false);
// My Loads scrolls through this copy, so it doesn't wait for Business Central. Refresh reloads it.
IfError(
    ClearCollect(colDfLoads, SortByColumns('driverLoads (transport/driver/v1.0)', "loadDate", SortOrder.Descending, "loadFormId", SortOrder.Descending)),
    Notify("Business Central could not load your loads. Tap Refresh to try again. " & FirstError.Message, NotificationType.Error); false,
    true
);
Set(dfBusy, false)
