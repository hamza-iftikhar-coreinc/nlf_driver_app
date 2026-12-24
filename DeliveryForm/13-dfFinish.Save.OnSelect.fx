// Checks the entries, then saves them to Business Central through the DeliveryFormSave flow.
If(
    !IsMatch(dfTripDate.Text, "[0-9]{4}-[0-9]{2}-[0-9]{2}") || !IfError(Text(DateValue(dfTripDate.Text, "en-US"), "[$-en-US]yyyy-mm-dd") = dfTripDate.Text, false),
    Set(dfTruckClosed, false); Notify("Truck & driver  /  Enter a valid date as YYYY-MM-DD.", NotificationType.Error),
    (!IsBlank(dfStartTime.Text) && !IsMatch(dfStartTime.Text, "([01][0-9]|2[0-3]):[0-5][0-9]")) || (!IsBlank(dfEndTime.Text) && !IsMatch(dfEndTime.Text, "([01][0-9]|2[0-3]):[0-5][0-9]")),
    Set(dfTruckClosed, false); Notify("Truck & driver  /  Use 24-hour start and end times, such as 08:15.", NotificationType.Error),
    !IsBlank(TrimEnds(dfWaitMins.Text)) && !IsMatch(TrimEnds(dfWaitMins.Text), "[0-9]+([.][0-9]+)?"),
    Set(dfTruckClosed, false); Notify("Truck & driver  /  Enter wait time as minutes.", NotificationType.Error),
    (dfCurrent.prevReading > 0 || !IsBlank(dfStartMiles.Text) || !IsBlank(dfArrivalMiles.Text)) && (!IsMatch(TrimEnds(dfStartMiles.Text), "[0-9]+([.][0-9]+)?") || !IsMatch(TrimEnds(dfArrivalMiles.Text), "[0-9]+([.][0-9]+)?")),
    Set(dfMilesClosed, false); Notify("Miles  /  Enter both odometer readings as positive numbers.", NotificationType.Error),
    !IsBlank(dfStartMiles.Text) && (Value(TrimEnds(dfStartMiles.Text), "en-US") <= 0 || Value(TrimEnds(dfArrivalMiles.Text), "en-US") <= 0 || Value(TrimEnds(dfStartMiles.Text), "en-US") < dfCurrent.prevReading || Value(TrimEnds(dfArrivalMiles.Text), "en-US") < Value(TrimEnds(dfStartMiles.Text), "en-US")),
    Set(dfMilesClosed, false); Notify("Miles  /  Check the order of the odometer readings.", NotificationType.Error),
    dfCurrent.prevReading > 0 && Value(TrimEnds(dfStartMiles.Text), "en-US") > dfCurrent.prevReading && !(dfShop.Value || dfFuel.Value || dfEmptyReturn.Value || dfOther.Value),
    Set(dfMilesClosed, false); Notify("Miles  /  Select a reason for the miles since the last load.", NotificationType.Error),
    dfOther.Value && IsBlank(TrimEnds(dfReasonText.Text)),
    Set(dfMilesClosed, false); Notify("Miles  /  Describe the other mileage reason.", NotificationType.Error),
    CountIf(colDfStateRows As r,
        (!IsBlank(TrimEnds(r.state)) || !IsBlank(TrimEnds(r.miles))) &&
        (!IsMatch(TrimEnds(r.state), "[A-Za-z]{2,10}") || !IsMatch(TrimEnds(r.miles), "[0-9]+([.][0-9]+)?"))
    ) > 0,
    Set(dfStatesClosed, false); Notify("Miles by state  /  Use a state code and nonnegative miles in each filled row.", NotificationType.Error),
    CountRows(Filter(colDfStateRows As r, !IsBlank(TrimEnds(r.state)))) <>
    CountRows(Distinct(Filter(colDfStateRows As r, !IsBlank(TrimEnds(r.state))), Upper(TrimEnds(state)))),
    Set(dfStatesClosed, false); Notify("Miles by state  /  Combine duplicate state entries into one row.", NotificationType.Error),
    Round(Sum(colDfStateRows As r, Coalesce(Value(TrimEnds(r.miles), "en-US"), 0)), 2) <>
    Round(Coalesce(Value(TrimEnds(dfArrivalMiles.Text), "en-US"), 0) - Coalesce(Value(TrimEnds(dfStartMiles.Text), "en-US"), 0), 2),
    Set(dfStatesClosed, false); Notify("Miles by state  /  State miles must add up to delivery miles.", NotificationType.Error),
    dfCutChoice = "Contractor" && IsBlank(TrimEnds(dfCutter.Text)),
    Set(dfScaleClosed, false); Notify("Pickup & scale  /  Enter the contractor name.", NotificationType.Error),
    !IsBlank(TrimEnds(dfBales.Text)) && !IsMatch(TrimEnds(dfBales.Text), "[0-9]+"),
    Set(dfScaleClosed, false); Notify("Pickup & scale  /  Enter bale count as a whole number.", NotificationType.Error),
    !dfUnweighed.Value && (!IsBlank(TrimEnds(dfGross.Text)) && !IsMatch(TrimEnds(dfGross.Text), "[0-9]+([.][0-9]+)?") ||
    !IsBlank(TrimEnds(dfTare.Text)) && !IsMatch(TrimEnds(dfTare.Text), "[0-9]+([.][0-9]+)?")),
    Set(dfScaleClosed, false); Notify("Pickup & scale  /  Check the weight entries.", NotificationType.Error),
    !dfUnweighed.Value && Coalesce(Value(TrimEnds(dfGross.Text), "en-US"), 0) < Coalesce(Value(TrimEnds(dfTare.Text), "en-US"), 0),
    Set(dfScaleClosed, false); Notify("Pickup & scale  /  Gross weight must be at least the tare weight.", NotificationType.Error),
    IsBlank(TrimEnds(dfRecipient.Text)),
    Set(dfDeliveryClosed, false); Notify("Delivery  /  Enter the delivery recipient or location.", NotificationType.Error),
    IsBlank(TrimEnds(dfStartTime.Text)) || IsBlank(TrimEnds(dfEndTime.Text)),
    Set(dfTruckClosed, false); Notify("Truck & driver  /  Enter the start and end times.", NotificationType.Error),
    CountIf(colDfQuantities, !IsBlank(TrimEnds(qty)) && !IsMatch(TrimEnds(qty), "[0-9]+([.][0-9]+)?")) > 0,
    Set(dfProductsClosed, false); Notify("Products  /  Enter delivered quantities as positive numbers.", NotificationType.Error),
    CountIf(colDfQuantities, Coalesce(Value(TrimEnds(qty), "en-US"), 0) > 0) = 0,
    Set(dfProductsClosed, false); Notify("Products  /  Enter a delivered quantity for at least one product.", NotificationType.Error),
    !dfSign.Value,
    Set(dfReviewClosed, false); Notify("Review receipt  /  Tick the box to sign before the final save.", NotificationType.Error),
    IsBlank(dfHeader.revision),
    Notify("Business Central did not return a revision. Refresh the deliveryForms data source and reopen the receipt.", NotificationType.Error),

    Set(dfBusy, true);
    // Keep a copy in the app first. It is removed once the save succeeds.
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

    // Blank dates and times are left out, because the API rejects empty ones.
    Set(dfReceiptJson, JSON({
        trailerNo: TrimEnds(dfTrailer.Text),
        outsideHaulerName: TrimEnds(dfHauler.Text),
        waitTimeMinutes: Coalesce(Value(TrimEnds(dfWaitMins.Text), "en-US"), 0),
        odometerStart: Coalesce(Value(TrimEnds(dfStartMiles.Text), "en-US"), 0),
        odometerAtDelivery: Coalesce(Value(TrimEnds(dfArrivalMiles.Text), "en-US"), 0),
        milesReasonShop: dfShop.Value,
        milesReasonFuel: dfFuel.Value,
        milesReasonEmptyReturn: dfEmptyReturn.Value,
        milesReasonOther: If(dfOther.Value, TrimEnds(dfReasonText.Text), ""),
        tractNo: TrimEnds(dfTract.Text),
        woodCutBy: If(IsBlank(dfCutChoice), "Not Specified", dfCutChoice),
        cuttingContractor: If(dfCutChoice = "Contractor", TrimEnds(dfCutter.Text), ""),
        notWeighed: dfUnweighed.Value,
        scaleTicketNo: If(dfUnweighed.Value, "", TrimEnds(dfTicket.Text)),
        scaleLocation: If(dfUnweighed.Value, "", TrimEnds(dfScalePlace.Text)),
        grossWeight: If(dfUnweighed.Value, 0, Coalesce(Value(TrimEnds(dfGross.Text), "en-US"), 0)),
        tareWeight: If(dfUnweighed.Value, 0, Coalesce(Value(TrimEnds(dfTare.Text), "en-US"), 0)),
        baleCount: Coalesce(Value(TrimEnds(dfBales.Text), "en-US"), 0),
        deliveredTo: TrimEnds(dfRecipient.Text),
        farmNo: TrimEnds(dfFarmNumber.Text),
        houseNo: TrimEnds(dfHouseNumber.Text),
        driverSignature: dfSigner
    }, JSONFormat.Compact));
    Set(dfPayload,
        "{""receipt"":" & Left(dfReceiptJson, Len(dfReceiptJson) - 1) &
        If(IsBlank(TrimEnds(dfTripDate.Text)), "", ",""receiptDate"":""" & TrimEnds(dfTripDate.Text) & """") &
        If(IsBlank(TrimEnds(dfStartTime.Text)), "", ",""timeStart"":""" & TrimEnds(dfStartTime.Text) & ":00""") &
        If(IsBlank(TrimEnds(dfEndTime.Text)), "", ",""timeEnd"":""" & TrimEnds(dfEndTime.Text) & ":00""") &
        "},""products"":" & JSON(ForAll(colDfQuantities As q, {
            id: q.lineId,
            deliveredQuantity: Coalesce(Value(TrimEnds(q.qty), "en-US"), 0)
        }), JSONFormat.Compact) &
        ",""stateMiles"":" & JSON(ForAll(Filter(colDfStateRows As r, !IsBlank(TrimEnds(r.state))) As s, {
            stateCode: Upper(TrimEnds(s.state)),
            miles: Coalesce(Value(TrimEnds(s.miles), "en-US"), 0)
        }), JSONFormat.Compact) & "}"
    );
    Set(dfSaveResult, IfError(
        DeliveryFormSave.Run(Text(dfSelectedDeliveryId), Text(dfHeader.revision), dfPayload),
        {ok: "false", message: FirstError.Message}
    ));
    If(
        dfSaveResult.ok = "true",
        RemoveIf(colDfDrafts, receiptKey = dfSelectedDeliveryId);
        RemoveIf(colDfDraftQuantities, receiptKey = dfSelectedDeliveryId);
        RemoveIf(colDfDraftStates, receiptKey = dfSelectedDeliveryId);
        Refresh('deliveryForms (transport/driver/v1.0)');
        Set(dfView, "Receipts");
        Notify("Delivery form saved to Business Central.", NotificationType.Success),
        Notify("Not saved to Business Central. " & dfSaveResult.message & " Your entries are kept in the app until you close it.", NotificationType.Error, 10000)
    );
    Set(dfBusy, false)
)
