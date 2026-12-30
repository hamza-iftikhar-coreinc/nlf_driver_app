// Hidden button dfSaver. dfCompleting is false for Save Draft and true for Complete Delivery.
// Checks the entries, saves them, and completes the delivery once the driver has confirmed.
If(
    IsBlank(dfSelectedDeliveryId) || !dfCanEdit,
    Set(dfBusy, false); Notify("Open a started delivery before saving.", NotificationType.Error),
    IsBlank(dfHeader.revision),
    Set(dfBusy, false); Notify("Business Central did not return a revision. Refresh the deliveryForms data source and reopen the receipt.", NotificationType.Error),

    Set(dfBusy, true);
    // One row per problem. part is the section number, from Truck & driver (1) to Review receipt (7).
    With(
        {
            waitText: TrimEnds(dfWaitMins.Text),
            startText: TrimEnds(dfStartMiles.Text),
            arrivalText: TrimEnds(dfArrivalMiles.Text),
            balesText: TrimEnds(dfBales.Text),
            grossText: If(dfUnweighed.Value, "", TrimEnds(dfGross.Text)),
            tareText: If(dfUnweighed.Value, "", TrimEnds(dfTare.Text)),
            startMiles: Coalesce(IfError(Value(TrimEnds(dfStartMiles.Text), "en-US"), 0), 0),
            arrivalMiles: Coalesce(IfError(Value(TrimEnds(dfArrivalMiles.Text), "en-US"), 0), 0),
            grossWeight: Coalesce(IfError(Value(TrimEnds(dfGross.Text), "en-US"), 0), 0),
            tareWeight: Coalesce(IfError(Value(TrimEnds(dfTare.Text), "en-US"), 0), 0),
            prevText: TrimEnds(dfPrev.Text),
            lastMiles: Coalesce(IfError(Value(TrimEnds(dfPrev.Text), "en-US"), 0), 0)
        },
        ClearCollect(colDfErrors, Filter(
            Table(
                {part: 1, field: "Date", msg: If(dfCompleting && IsBlank(dfTripDate.SelectedDate), "Choose the delivery date.", "")},
                {part: 1, field: "Wait", msg: If(!IsBlank(waitText) && !IsMatch(waitText, "[0-9]+"), "Use whole minutes, such as 15.", "")},
                {part: 1, field: "Start", msg: If(dfCompleting && IsBlank(dfStartTime.Text), "Choose the start time.", "")},
                {part: 1, field: "End", msg: If(dfCompleting && IsBlank(dfEndTime.Text), "Choose the end time.", "")},
                {part: 2, field: "PrevMiles", msg: If(!IsBlank(prevText) && !IsMatch(prevText, "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.", "")},
                {part: 2, field: "StartMiles", msg: If(
                    !IsBlank(startText) && !IsMatch(startText, "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.",
                    dfCompleting && startMiles = 0 && (lastMiles > 0 || arrivalMiles > 0), "Enter the start reading.",
                    startMiles > 0 && startMiles < lastMiles, "Must be at least " & Text(lastMiles) & ".",
                    ""
                )},
                {part: 2, field: "ArrivalMiles", msg: If(
                    !IsBlank(arrivalText) && !IsMatch(arrivalText, "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.",
                    dfCompleting && arrivalMiles = 0 && (lastMiles > 0 || startMiles > 0), "Enter the arrival reading.",
                    startMiles > 0 && arrivalMiles > 0 && arrivalMiles < startMiles, "Can't be below the start reading.",
                    ""
                )},
                {part: 2, field: "Reason", msg: If(
                    dfCompleting && lastMiles > 0 && startMiles > lastMiles && !(dfShop.Value || dfFuel.Value || dfEmptyReturn.Value || dfOther.Value),
                    "Choose at least one reason.", ""
                )},
                {part: 2, field: "ReasonText", msg: If(dfCompleting && dfOther.Value && IsBlank(TrimEnds(dfReasonText.Text)), "Describe the other reason.", "")},
                {part: 4, field: "Cutter", msg: If(dfCompleting && dfCutChoice = "Contractor" && IsBlank(TrimEnds(dfCutter.Text)), "Enter the contractor name.", "")},
                {part: 4, field: "Bales", msg: If(!IsBlank(balesText) && !IsMatch(balesText, "[0-9]+"), "Use a whole number.", "")},
                {part: 4, field: "Gross", msg: If(
                    !IsBlank(grossText) && !IsMatch(grossText, "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.",
                    dfCompleting && !dfUnweighed.Value && grossWeight = 0 && tareWeight > 0, "Enter the gross weight.",
                    ""
                )},
                {part: 4, field: "Tare", msg: If(
                    !IsBlank(tareText) && !IsMatch(tareText, "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.",
                    !dfUnweighed.Value && grossWeight > 0 && tareWeight > grossWeight, "Can't be more than the gross.",
                    ""
                )},
                {part: 5, field: "Recipient", msg: If(dfCompleting && IsBlank(TrimEnds(dfRecipient.Text)), "Enter who or where it was delivered to.", "")},
                {part: 7, field: "Sign", msg: If(dfCompleting && !dfSign.Value, "Tick the box to sign before completing.", "")}
            ),
            !IsBlank(msg)
        ))
    );
    Collect(colDfErrors, Filter(
        ForAll(colDfStateRows As r, {
            part: 3,
            field: "State" & Text(r.rowNo),
            msg: If(
                IsBlank(TrimEnds(r.state)) && IsBlank(TrimEnds(r.miles)), "",
                !IsMatch(TrimEnds(r.state), "[A-Za-z]{2,10}"), "Enter the state code, such as MD.",
                CountIf(colDfStateRows As other, other.rowNo < r.rowNo && Upper(TrimEnds(other.state)) = Upper(TrimEnds(r.state))) > 0, "This state is already listed above.",
                !IsBlank(TrimEnds(r.miles)) && !IsMatch(TrimEnds(r.miles), "[0-9]+([.][0-9]+)?"), "Use numbers only, no commas.",
                dfCompleting && IsBlank(TrimEnds(r.miles)), "Enter the miles in this state.",
                ""
            )
        }),
        !IsBlank(msg)
    ));
    Collect(colDfErrors, Filter(
        ForAll(colDfQuantities As q, {
            part: 6,
            field: "Product" & q.lineId,
            msg: With(
                {ordered: LookUp(dfProductRows As p, Text(p.id) = q.lineId).orderedQuantity},
                If(
                    IsBlank(TrimEnds(q.qty)), "",
                    !IsMatch(TrimEnds(q.qty), "[0-9]+([.][0-9]+)?"), "Numbers only, no commas.",
                    !IsBlank(ordered) && Value(TrimEnds(q.qty), "en-US") > ordered, "Can't be more than " & Text(ordered) & ".",
                    ""
                )
            )
        }),
        !IsBlank(msg)
    ));
    // Totals are checked only when the entries behind them are valid.
    If(
        CountIf(colDfErrors, part = 6) > 0,
        Collect(colDfErrors, {part: 6, field: "ProductTotal", msg: "Correct the marked quantities." & If(CountRows(dfProductRows) > 3, " Scroll the list to see every product.", "")}),
        dfCompleting && CountIf(colDfQuantities As q, Coalesce(IfError(Value(TrimEnds(q.qty), "en-US"), 0), 0) > 0) = 0,
        Collect(colDfErrors, {part: 6, field: "ProductTotal", msg: "Enter a delivered quantity for at least one product."})
    );
    If(
        dfCompleting && CountIf(colDfErrors, part = 3 || field = "StartMiles" || field = "ArrivalMiles") = 0,
        With(
            {
                tripMiles: Round(Coalesce(Value(TrimEnds(dfArrivalMiles.Text), "en-US"), 0) - Coalesce(Value(TrimEnds(dfStartMiles.Text), "en-US"), 0), 2),
                listedMiles: Round(Sum(colDfStateRows As r, Coalesce(Value(TrimEnds(r.miles), "en-US"), 0)), 2)
            },
            If(
                tripMiles <> listedMiles,
                Collect(colDfErrors, {part: 3, field: "StateTotal", msg: "State miles add up to " & Text(listedMiles) & ". They must equal " & Text(tripMiles) & "."})
            )
        )
    );
    // Make room for the messages only in the sections that need it.
    Set(dfTruckGap, If(CountIf(colDfErrors, part = 1) > 0, 20, 0));
    Set(dfPrevGap, If(CountIf(colDfErrors, field = "PrevMiles") > 0, 20, 0));
    Set(dfMilesGap, If(CountIf(colDfErrors, part = 2 && field <> "PrevMiles") > 0, 20, 0));
    Set(dfStatesGap, If(CountIf(colDfErrors, part = 3) > 0, 20, 0));
    Set(dfScaleGap, If(CountIf(colDfErrors, part = 4) > 0, 20, 0));
    Set(dfDeliveryGap, If(CountIf(colDfErrors, part = 5) > 0, 20, 0));
    Set(dfProductsGap, If(CountIf(colDfErrors, part = 6) > 0, 32, 0));
    Set(dfReviewGap, If(CountIf(colDfErrors, part = 7) > 0, 20, 0));

    If(
        !IsEmpty(colDfErrors),
        // Open the first section with a problem and close the rest, so the message is in view.
        Set(dfFirstPart, Min(colDfErrors, part));
        Set(dfTruckClosed, dfFirstPart <> 1);
        Set(dfMilesClosed, dfFirstPart <> 2);
        Set(dfStatesClosed, dfFirstPart <> 3);
        Set(dfScaleClosed, dfFirstPart <> 4);
        Set(dfDeliveryClosed, dfFirstPart <> 5);
        Set(dfProductsClosed, dfFirstPart <> 6);
        Set(dfReviewClosed, dfFirstPart <> 7);
        Set(dfConfirmed, false);
        Set(dfBusy, false);
        Notify(If(dfCompleting, "Not completed", "Not saved") & ". Correct the entries marked in red.", NotificationType.Error),

        dfCompleting && !dfConfirmed,
        Set(dfBusy, false);
        Set(dfAsk, "Complete"),

        Set(dfConfirmed, false);
        // Blank dates and times are left out, because the API rejects empty ones.
        Set(dfReceiptJson, JSON({
            trailerNo: TrimEnds(dfTrailer.Text),
            waitTimeMinutes: Coalesce(Value(TrimEnds(dfWaitMins.Text), "en-US"), 0),
            previousLoadOdometer: Coalesce(Value(TrimEnds(dfPrev.Text), "en-US"), 0),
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
            driverSignature: If(dfSign.Value, dfSigner, "")
        }, JSONFormat.Compact));
        Set(dfPayload,
            "{""receipt"":" & Left(dfReceiptJson, Len(dfReceiptJson) - 1) &
            If(IsBlank(dfTripDateText.Text), "", ",""receiptDate"":""" & dfTripDateText.Text & """") &
            If(IsBlank(dfStartTime.Text), "", ",""timeStart"":""" & dfStartTime.Text & ":00""") &
            If(IsBlank(dfEndTime.Text), "", ",""timeEnd"":""" & dfEndTime.Text & ":00""") &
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
        // After a failed save, check whether the delivery was closed while it was open here.
        Set(dfClosedElsewhere, dfSaveResult.ok <> "true" && IfError(
            Refresh('deliveryForms (transport/driver/v1.0)'), false,
            ClearCollect(colDfForms, Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)), false,
            Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)), false,
            Text(dfFresh.status) = "Completed" || Text(dfFresh.status) = "Cancelled"
        ));
        If(
            dfClosedElsewhere,
            // It can no longer be edited, so leave the form instead of letting every retry fail.
            Set(dfCanEdit, false);
            Set(dfHeader, dfFresh);
            Set(dfView, "Receipts");
            Notify(dfSelectedNo & " is already " & Lower(Text(dfFresh.status)) & " in Business Central. Your latest changes were not saved. Tap View to see what was recorded.", NotificationType.Warning, 10000),

            dfSaveResult.ok <> "true",
            Notify("Not saved to Business Central. " & dfSaveResult.message & " Your entries are still on this screen.", NotificationType.Error, 10000),

            // Every save changes the revision, so read it again before the next action.
            Set(dfReread, IfError(
                Refresh('deliveryForms (transport/driver/v1.0)'), false,
                ClearCollect(colDfForms, Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)), false,
                Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)), false,
                !IsBlank(dfFresh.id)
            ));
            If(
                !dfReread,
                Set(dfView, "Receipts");
                Notify("Your entries were saved, but the form could not be reloaded. Open it again to continue.", NotificationType.Warning, 10000),

                Set(dfHeader, dfFresh);
                If(
                    !dfCompleting,
                    Notify("Draft saved to Business Central. You can keep editing or exit.", NotificationType.Success),

                    Set(dfCompleteResult, IfError(
                        DeliveryFormComplete.Run(Text(dfSelectedDeliveryId), Text(dfHeader.revision)),
                        {ok: "false", message: FirstError.Message}
                    ));
                    // Read the status back. After a timeout, the delivery may still have been completed.
                    IfError(
                        Refresh('deliveryForms (transport/driver/v1.0)'), false,
                        ClearCollect(colDfForms, Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)), false,
                        Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)), false,
                        true
                    );
                    If(
                        dfCompleteResult.ok = "true" || Text(dfFresh.status) = "Completed",
                        Set(dfCanEdit, false);
                        // The load leaves My Loads once its last delivery is completed.
                        Set(dfLoadRead, IfError(
                            Refresh('driverLoads (transport/driver/v1.0)'), false,
                            Set(dfLoad, LookUp('driverLoads (transport/driver/v1.0)' As assigned, assigned.id = dfSelectedLoadId)), false,
                            true
                        ));
                        If(dfLoadRead && IsBlank(dfLoad.id), RemoveIf(colDfLoads, id = dfSelectedLoadId));
                        Set(dfView, If(dfLoadRead && IsBlank(dfLoad.id), "Loads", "Receipts"));
                        Notify(
                            dfSelectedNo & " completed." & If(dfView = "Loads", " That was the last delivery on this load.", ""),
                            NotificationType.Success
                        ),

                        If(!IsBlank(dfFresh.id), Set(dfHeader, dfFresh));
                        Notify("Your entries were saved, but the delivery was not completed. " & dfCompleteResult.message, NotificationType.Error, 10000)
                    )
                )
            )
        );
        Set(dfBusy, false)
    )
)
