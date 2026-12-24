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
                true
            ),
            false,

            CountIf(colDfReceiptProducts As productRow,
                Lower(Text(productRow.deliveryId)) <> Lower(Text(dfSelectedDeliveryId)) ||
                productRow.deliveryFormId <> dfHeader.deliveryFormId || IsBlank(productRow.lineNo)
            ) > 0,
            Notify("Product lines do not match the selected receipt. Refresh and try again.", NotificationType.Warning),

            Set(dfProductRows, Sort(colDfReceiptProducts, lineNo, SortOrder.Ascending));
            Set(dfProductsLoaded, true);
            Set(dfStatus, Substitute(Substitute(Text(dfHeader.status), "_x0020_", " "), "_", " "));
            Set(dfCanEdit, dfHeader.detailsInitialized && (dfStatus = "Pending" || dfStatus = "In Progress"));
            Set(dfSaved, LookUp(colDfDrafts As d, dfCanEdit && d.receiptKey = dfSelectedDeliveryId && d.loadKey = dfLoad.id && d.driverKey = dfLoad.driverId && d.sourceStatus = dfStatus));
            Set(dfCurrent,
                With({h: dfHeader, resumeDraft: !IsBlank(dfSaved.receiptKey)},
                    {
                        deliveryFormId: h.deliveryFormId,
                        prevReading: h.previousLoadOdometer,
                        pickupLocation: h.pickupFrom,
                        Trailer: If(resumeDraft, dfSaved.Trailer, h.trailerNo),
                        Hauler: If(resumeDraft, dfSaved.Hauler, h.outsideHaulerName),
                        TripDate: If(resumeDraft, dfSaved.TripDate, If(IsBlank(h.receiptDate) || Left(Text(h.receiptDate), 4) = "0001", "", Text(DateValue(Text(h.receiptDate)), "[$-en-US]yyyy-mm-dd"))),
                        WaitMins: If(resumeDraft, dfSaved.WaitMins, If(IsBlank(h.waitTimeMinutes), "", Text(h.waitTimeMinutes, "[$-en-US]0.#####", "en-US"))),
                        StartTime: If(resumeDraft, dfSaved.StartTime, If(IsBlank(h.timeStart), "", IfError(Text(TimeValue(Text(h.timeStart)), "[$-en-US]hh:mm"), Left(Text(h.timeStart), 5)))),
                        EndTime: If(resumeDraft, dfSaved.EndTime, If(IsBlank(h.timeEnd), "", IfError(Text(TimeValue(Text(h.timeEnd)), "[$-en-US]hh:mm"), Left(Text(h.timeEnd), 5)))),
                        StartMiles: If(resumeDraft, dfSaved.StartMiles, If(Coalesce(h.odometerStart, 0) = 0, "", Text(h.odometerStart, "[$-en-US]0.#####", "en-US"))),
                        ArrivalMiles: If(resumeDraft, dfSaved.ArrivalMiles, If(Coalesce(h.odometerAtDelivery, 0) = 0, "", Text(h.odometerAtDelivery, "[$-en-US]0.#####", "en-US"))),
                        ReasonText: If(resumeDraft, dfSaved.ReasonText, h.milesReasonOther),
                        Shop: If(resumeDraft, dfSaved.Shop, h.milesReasonShop),
                        Fuel: If(resumeDraft, dfSaved.Fuel, h.milesReasonFuel),
                        EmptyReturn: If(resumeDraft, dfSaved.EmptyReturn, h.milesReasonEmptyReturn),
                        Other: If(resumeDraft, dfSaved.Other, !IsBlank(h.milesReasonOther)),
                        Tract: If(resumeDraft, dfSaved.Tract, h.tractNo),
                        Cutter: If(resumeDraft, dfSaved.Cutter, If(!IsBlank(h.cuttingContractor), h.cuttingContractor, Switch(Substitute(Text(h.woodCutBy), "_x0020_", " "), "Not Specified", "", "Not_Specified", "", Substitute(Text(h.woodCutBy), "_x0020_", " ")))),
                        Unweighed: If(resumeDraft, dfSaved.Unweighed, h.notWeighed),
                        Bales: If(resumeDraft, dfSaved.Bales, If(IsBlank(h.baleCount), "", Text(h.baleCount, "[$-en-US]0.#####", "en-US"))),
                        Ticket: If(resumeDraft, dfSaved.Ticket, h.scaleTicketNo),
                        ScalePlace: If(resumeDraft, dfSaved.ScalePlace, h.scaleLocation),
                        Gross: If(resumeDraft, dfSaved.Gross, If(IsBlank(h.grossWeight), "", Text(h.grossWeight, "[$-en-US]0.#####", "en-US"))),
                        Tare: If(resumeDraft, dfSaved.Tare, If(IsBlank(h.tareWeight), "", Text(h.tareWeight, "[$-en-US]0.#####", "en-US"))),
                        Recipient: If(resumeDraft, dfSaved.Recipient, h.deliveredTo),
                        FarmNumber: If(resumeDraft, dfSaved.FarmNumber, h.farmNo),
                        HouseNumber: If(resumeDraft, dfSaved.HouseNumber, h.houseNo),
                        State1: If(resumeDraft, dfSaved.State1, ""),
                        Miles1: If(resumeDraft, dfSaved.Miles1, ""),
                        State2: If(resumeDraft, dfSaved.State2, ""),
                        Miles2: If(resumeDraft, dfSaved.Miles2, ""),
                        State3: If(resumeDraft, dfSaved.State3, ""),
                        Miles3: If(resumeDraft, dfSaved.Miles3, ""),
                        State4: If(resumeDraft, dfSaved.State4, ""),
                        Miles4: If(resumeDraft, dfSaved.Miles4, "")
                    }
                )
            );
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
            Reset(dfState1);
            Reset(dfMiles1);
            Reset(dfState2);
            Reset(dfMiles2);
            Reset(dfState3);
            Reset(dfMiles3);
            Reset(dfState4);
            Reset(dfMiles4);
            Reset(dfTract);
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
            Set(dfView, "Receipt");
            If(
                IsBlank(dfSaved.receiptKey) && Coalesce(dfHeader.stateMilesTotal, 0) > 0,
                Notify("Business Central reports " & Text(dfHeader.stateMilesTotal) & " state miles. Individual state rows are unavailable in this connection.", NotificationType.Information, 7000)
            );
            true
        ),
        Notify("Could not open the receipt. " & FirstError.Message, NotificationType.Error)
    );
    Set(dfBusy, false)
)
