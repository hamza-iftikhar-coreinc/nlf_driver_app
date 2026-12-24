If(
    IsBlank(dfLoad.id) || IsBlank(ThisItem.id) || IsBlank(ThisItem.deliveryFormId) || ThisItem.loadFormId <> dfLoad.loadFormId,
    Notify("Choose a delivery form from the current load.", NotificationType.Warning),
    Set(dfSelectedLoadId, dfLoad.id);
    Set(dfSelectedDeliveryId, ThisItem.id);
    Set(dfBusy, true);
    Set(dfCanEdit, false);
    IfError(
        If(
            !IfError(
                Refresh('driverLoads (transport/driver/v1.0)'),
                Notify("Could not refresh driver loads. " & FirstError.Message, NotificationType.Error); false,
                Set(dfLoad, LookUp('driverLoads (transport/driver/v1.0)' As assigned, assigned.id = dfSelectedLoadId)),
                Notify("Could not check the selected load. " & FirstError.Message, NotificationType.Error); false,
                Refresh('deliveryForms (transport/driver/v1.0)'),
                Notify("Could not refresh delivery forms. " & FirstError.Message, NotificationType.Error); false,
                Set(dfHeader, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)),
                Notify("Could not read this delivery form. " & FirstError.Message, NotificationType.Error); false,
                true
            ),
            Set(dfView, "Loads"); false,

            IsBlank(dfLoad.id) || IsBlank(dfHeader.deliveryFormId) ||
                dfHeader.loadFormId <> dfLoad.loadFormId ||
                Lower(Text(dfHeader.loadId)) <> Lower(Text(dfSelectedLoadId)),
            Set(dfView, "Loads"); Notify("The assignment changed. Select a current load.", NotificationType.Warning),

            !IfError(
                Refresh('products (transport/driver/v1.0)'),
                Notify("Could not refresh products. " & FirstError.Message, NotificationType.Error); false,
                ClearCollect(colDfReceiptProducts, Filter('products (transport/driver/v1.0)' As line, line.deliveryFormId = dfHeader.deliveryFormId)),
                Notify("Could not read this receipt's products. " & FirstError.Message, NotificationType.Error); false,
                Refresh('stateMiles (transport/driver/v1.0)'),
                Notify("Could not refresh state miles. " & FirstError.Message, NotificationType.Error); false,
                ClearCollect(colDfStates, Sort(Filter('stateMiles (transport/driver/v1.0)' As entry, entry.deliveryFormId = dfHeader.deliveryFormId), stateCode, SortOrder.Ascending)),
                Notify("Could not read this receipt's state miles. " & FirstError.Message, NotificationType.Error); false,
                true
            ),
            false,

            CountIf(colDfReceiptProducts As productRow,
                Lower(Text(productRow.deliveryId)) <> Lower(Text(dfSelectedDeliveryId)) ||
                productRow.deliveryFormId <> dfHeader.deliveryFormId || IsBlank(productRow.lineNo)
            ) > 0,
            Notify("Product lines do not match the selected receipt. Refresh and try again.", NotificationType.Warning),

            // Saving replaces the whole state list, so never open a partial one.
            Round(Coalesce(Sum(colDfStates, miles), 0), 2) <> Round(Coalesce(dfHeader.stateMilesTotal, 0), 2),
            Notify("State rows do not match the receipt total. Refresh and try again.", NotificationType.Warning),

            Set(dfProductRows, Sort(colDfReceiptProducts, lineNo, SortOrder.Ascending));
            Set(dfProductsLoaded, true);
            Set(dfStatus, Substitute(Substitute(Text(dfHeader.status), "_x0020_", " "), "_", " "));
            Set(dfCanEdit, dfHeader.detailsInitialized && (dfStatus = "Pending" || dfStatus = "In Progress"));
            Set(dfSaved, LookUp(colDfDrafts As d, dfCanEdit && d.receiptKey = dfSelectedDeliveryId && d.loadKey = dfLoad.id && d.driverKey = dfLoad.driverId && d.sourceStatus = dfStatus));
            ClearCollect(colDfQuantities, ForAll(dfProductRows As p, {
                lineId: Text(p.id),
                qty: If(
                    !IsBlank(dfSaved.receiptKey),
                    Text(LookUp(colDfDraftQuantities As dq, dq.receiptKey = dfSelectedDeliveryId && dq.lineId = Text(p.id)).qty),
                    Coalesce(p.deliveredQuantity, 0) = 0, "",
                    If(Mod(p.deliveredQuantity, 1) = 0, Text(p.deliveredQuantity, "[$-en-US]0", "en-US"), Text(p.deliveredQuantity, "[$-en-US]0.#####", "en-US"))
                )
            }));
            // One row per state. A blank first row is shown when nothing is recorded.
            If(
                IsBlank(dfSaved.receiptKey),
                ClearCollect(colDfStateRows, ForAll(Sequence(CountRows(colDfStates)) As n, With({entry: Index(colDfStates, n.Value)}, {
                    rowNo: n.Value,
                    state: Text(entry.stateCode),
                    miles: If(Mod(entry.miles, 1) = 0, Text(entry.miles, "[$-en-US]0", "en-US"), Text(entry.miles, "[$-en-US]0.##", "en-US"))
                }))),
                ClearCollect(colDfStateRows, ForAll(Filter(colDfDraftStates As ds, ds.receiptKey = dfSelectedDeliveryId) As r, {rowNo: r.rowNo, state: r.state, miles: r.miles}))
            );
            If(IsEmpty(colDfStateRows), Collect(colDfStateRows, {rowNo: 1, state: "", miles: ""}));
            // The name on the form can belong to an earlier driver if the load was reassigned.
            Set(dfSigner, Coalesce(If(dfHeader.driverId = dfLoad.driverId, dfHeader.driverName), User().FullName, dfLoad.driverId));
            Set(dfCurrent,
                With({h: dfHeader, resumeDraft: !IsBlank(dfSaved.receiptKey)},
                    {
                        deliveryFormId: h.deliveryFormId,
                        prevReading: h.previousLoadOdometer,
                        pickupLocation: h.pickupFrom,
                        Trailer: If(resumeDraft, dfSaved.Trailer, h.trailerNo),
                        Hauler: If(resumeDraft, dfSaved.Hauler, h.outsideHaulerName),
                        TripDate: If(resumeDraft, dfSaved.TripDate, If(IsBlank(h.receiptDate) || Left(Text(h.receiptDate), 4) = "0001", "", Text(DateValue(Text(h.receiptDate)), "[$-en-US]yyyy-mm-dd"))),
                        WaitMins: If(resumeDraft, dfSaved.WaitMins, If(IsBlank(h.waitTimeMinutes), "", If(Mod(h.waitTimeMinutes, 1) = 0, Text(h.waitTimeMinutes, "[$-en-US]0", "en-US"), Text(h.waitTimeMinutes, "[$-en-US]0.#####", "en-US")))),
                        StartTime: If(resumeDraft, dfSaved.StartTime, If(IsBlank(h.timeStart) || Left(Text(h.timeStart), 8) = "00:00:00", "", IfError(Text(TimeValue(Text(h.timeStart)), "[$-en-US]hh:mm"), "") = "00:00", "", IfError(Text(TimeValue(Text(h.timeStart)), "[$-en-US]hh:mm"), Left(Text(h.timeStart), 5)))),
                        EndTime: If(resumeDraft, dfSaved.EndTime, If(IsBlank(h.timeEnd) || Left(Text(h.timeEnd), 8) = "00:00:00", "", IfError(Text(TimeValue(Text(h.timeEnd)), "[$-en-US]hh:mm"), "") = "00:00", "", IfError(Text(TimeValue(Text(h.timeEnd)), "[$-en-US]hh:mm"), Left(Text(h.timeEnd), 5)))),
                        StartMiles: If(resumeDraft, dfSaved.StartMiles, If(Coalesce(h.odometerStart, 0) = 0, "", If(Mod(h.odometerStart, 1) = 0, Text(h.odometerStart, "[$-en-US]0", "en-US"), Text(h.odometerStart, "[$-en-US]0.#####", "en-US")))),
                        ArrivalMiles: If(resumeDraft, dfSaved.ArrivalMiles, If(Coalesce(h.odometerAtDelivery, 0) = 0, "", If(Mod(h.odometerAtDelivery, 1) = 0, Text(h.odometerAtDelivery, "[$-en-US]0", "en-US"), Text(h.odometerAtDelivery, "[$-en-US]0.#####", "en-US")))),
                        ReasonText: If(resumeDraft, dfSaved.ReasonText, h.milesReasonOther),
                        Shop: If(resumeDraft, dfSaved.Shop, h.milesReasonShop),
                        Fuel: If(resumeDraft, dfSaved.Fuel, h.milesReasonFuel),
                        EmptyReturn: If(resumeDraft, dfSaved.EmptyReturn, h.milesReasonEmptyReturn),
                        Other: If(resumeDraft, dfSaved.Other, !IsBlank(h.milesReasonOther)),
                        Tract: If(resumeDraft, dfSaved.Tract, h.tractNo),
                        CutBy: If(resumeDraft, dfSaved.CutBy, Switch(Lower(Substitute(Substitute(Substitute(Text(h.woodCutBy), "_x0020_", ""), "_", ""), " ", "")), "nfhcrew", "NFH Crew", "contractor", "Contractor", If(IsBlank(h.cuttingContractor), "", "Contractor"))),
                        Cutter: If(resumeDraft, dfSaved.Cutter, h.cuttingContractor),
                        Unweighed: If(resumeDraft, dfSaved.Unweighed, h.notWeighed),
                        Signed: If(resumeDraft, dfSaved.Signed, dfCanEdit, !IsBlank(h.driverSignature) && h.driverSignature = dfSigner, !IsBlank(h.driverSignature)),
                        Bales: If(resumeDraft, dfSaved.Bales, If(IsBlank(h.baleCount), "", If(Mod(h.baleCount, 1) = 0, Text(h.baleCount, "[$-en-US]0", "en-US"), Text(h.baleCount, "[$-en-US]0.#####", "en-US")))),
                        Ticket: If(resumeDraft, dfSaved.Ticket, h.scaleTicketNo),
                        ScalePlace: If(resumeDraft, dfSaved.ScalePlace, h.scaleLocation),
                        Gross: If(resumeDraft, dfSaved.Gross, If(IsBlank(h.grossWeight), "", If(Mod(h.grossWeight, 1) = 0, Text(h.grossWeight, "[$-en-US]0", "en-US"), Text(h.grossWeight, "[$-en-US]0.#####", "en-US")))),
                        Tare: If(resumeDraft, dfSaved.Tare, If(IsBlank(h.tareWeight), "", If(Mod(h.tareWeight, 1) = 0, Text(h.tareWeight, "[$-en-US]0", "en-US"), Text(h.tareWeight, "[$-en-US]0.#####", "en-US")))),
                        Recipient: If(resumeDraft, dfSaved.Recipient, h.deliveredTo),
                        FarmNumber: If(resumeDraft, dfSaved.FarmNumber, h.farmNo),
                        HouseNumber: If(resumeDraft, dfSaved.HouseNumber, h.houseNo)
                    }
                )
            );
            Set(dfCutChoice, dfCurrent.CutBy);
            Set(dfCutName, If(dfCutChoice = "Contractor", dfCurrent.Cutter, ""));
            Set(dfTruckClosed, false);
            Set(dfMilesClosed, false);
            Set(dfStatesClosed, false);
            Set(dfScaleClosed, false);
            Set(dfDeliveryClosed, false);
            Set(dfProductsClosed, false);
            Set(dfReviewClosed, false);
            Reset(dfTrailer);
            Reset(dfHauler);
            Reset(dfTripDate);
            Reset(dfWaitMins);
            Reset(dfStartTime);
            Reset(dfEndTime);
            Reset(dfStartMiles);
            Reset(dfArrivalMiles);
            Reset(dfReasonText);
            Reset(dfTract);
            Reset(dfCutNfh);
            Reset(dfCutContractor);
            Reset(dfCutter);
            Reset(dfBales);
            Reset(dfTicket);
            Reset(dfScalePlace);
            Reset(dfGross);
            Reset(dfTare);
            Reset(dfRecipient);
            Reset(dfFarmNumber);
            Reset(dfHouseNumber);
            Reset(dfShop);
            Reset(dfFuel);
            Reset(dfEmptyReturn);
            Reset(dfOther);
            Reset(dfUnweighed);
            Reset(dfSign);
            Set(dfView, "Receipt");
            If(
                !IsBlank(dfSaved.receiptKey) && dfSaved.revisionKey <> Text(dfHeader.revision),
                Notify("Business Central changed after these entries were kept on this device. Review them before saving.", NotificationType.Warning, 7000)
            );
            true
        ),
        Notify("Could not open the receipt. " & FirstError.Message, NotificationType.Error)
    );
    Set(dfBusy, false)
)
