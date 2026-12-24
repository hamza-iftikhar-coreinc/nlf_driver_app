// Keeps the draft in the app only. Business Central is not updated.
If(
    IsBlank(dfSelectedDeliveryId) || !dfCanEdit,
    Notify("Open an editable receipt before saving a draft.", NotificationType.Error),
    RemoveIf(colDfDrafts, receiptKey = dfSelectedDeliveryId);
    Collect(colDfDrafts, {
        receiptKey: dfSelectedDeliveryId,
        driverKey: dfLoad.driverId,
        loadKey: dfLoad.id,
        revisionKey: Text(dfHeader.revision),
        sourceStatus: dfStatus,
        Trailer: TrimEnds(dfTrailer.Text),
        Hauler: TrimEnds(dfHauler.Text),
        TripDate: TrimEnds(dfTripDate.Text),
        WaitMins: TrimEnds(dfWaitMins.Text),
        StartTime: TrimEnds(dfStartTime.Text),
        EndTime: TrimEnds(dfEndTime.Text),
        StartMiles: TrimEnds(dfStartMiles.Text),
        ArrivalMiles: TrimEnds(dfArrivalMiles.Text),
        ReasonText: TrimEnds(dfReasonText.Text),
        Tract: TrimEnds(dfTract.Text),
        CutBy: dfCutChoice,
        Cutter: If(dfCutChoice = "Contractor", TrimEnds(dfCutter.Text), ""),
        Bales: TrimEnds(dfBales.Text),
        Ticket: If(dfUnweighed.Value, "", TrimEnds(dfTicket.Text)),
        ScalePlace: If(dfUnweighed.Value, "", TrimEnds(dfScalePlace.Text)),
        Gross: If(dfUnweighed.Value, "", TrimEnds(dfGross.Text)),
        Tare: If(dfUnweighed.Value, "", TrimEnds(dfTare.Text)),
        Recipient: TrimEnds(dfRecipient.Text),
        FarmNumber: TrimEnds(dfFarmNumber.Text),
        HouseNumber: TrimEnds(dfHouseNumber.Text),
        Shop: dfShop.Value,
        Fuel: dfFuel.Value,
        EmptyReturn: dfEmptyReturn.Value,
        Other: dfOther.Value,
        Unweighed: dfUnweighed.Value,
        Signed: dfSign.Value
    });
    RemoveIf(colDfDraftQuantities, receiptKey = dfSelectedDeliveryId);
    Collect(colDfDraftQuantities, ForAll(colDfQuantities As q, {receiptKey: dfSelectedDeliveryId, lineId: Text(q.lineId), qty: Text(q.qty)}));
    RemoveIf(colDfDraftStates, receiptKey = dfSelectedDeliveryId);
    Collect(colDfDraftStates, ForAll(colDfStateRows As r, {receiptKey: dfSelectedDeliveryId, rowNo: r.rowNo, state: r.state, miles: r.miles}));
    Set(dfView, "Receipts");
    Notify("Draft kept in the app until you close it. Business Central has not been updated.", NotificationType.Information)
)
