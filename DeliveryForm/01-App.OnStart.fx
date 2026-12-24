// The screen uses the driverLoads, deliveryForms, products and stateMiles tables,
// and the DeliveryFormStart, DeliveryFormSave and DeliveryFormComplete flows.
Set(dfView, "Loads");
Set(dfBusy, false);
Set(dfCanEdit, false);
Set(dfAsk, "");
Set(dfPickFor, "");
Set(dfCompleting, false);
Set(dfConfirmed, false)
