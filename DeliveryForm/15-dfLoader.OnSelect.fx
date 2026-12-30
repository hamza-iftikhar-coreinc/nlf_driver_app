// Hidden button dfLoader. Opens the form stored in dfSelectedDeliveryId. Only In Progress forms can be edited.
If(
    IsBlank(dfSelectedLoadId) || IsBlank(dfSelectedDeliveryId),
    Set(dfBusy, false); Notify("Choose a delivery form from the current load.", NotificationType.Warning),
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
                ClearCollect(colDfForms, Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)),
                Notify("Could not read the delivery forms. " & FirstError.Message, NotificationType.Error); false,
                Set(dfHeader, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)),
                Notify("Could not read this delivery form. " & FirstError.Message, NotificationType.Error); false,
                true
            ),
            Set(dfView, "Loads"); false,

            IsBlank(dfLoad.id) || IsBlank(dfHeader.deliveryFormId) ||
                dfHeader.loadFormId <> dfLoad.loadFormId ||
                Lower(Text(dfHeader.loadId)) <> Lower(Text(dfSelectedLoadId)),
            If(IsBlank(dfLoad.id), RemoveIf(colDfLoads, id = dfSelectedLoadId));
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
            Set(dfCanEdit, dfHeader.detailsInitialized && dfStatus = "In Progress");
            ClearCollect(colDfQuantities, ForAll(dfProductRows As p, {
                lineId: Text(p.id),
                qty: If(
                    Coalesce(p.deliveredQuantity, 0) = 0, "",
                    If(Mod(p.deliveredQuantity, 1) = 0, Text(p.deliveredQuantity, "[$-en-US]0", "en-US"), Text(p.deliveredQuantity, "[$-en-US]0.#####", "en-US"))
                )
            }));
            // One row per state. A blank first row is shown when nothing is recorded.
            ClearCollect(colDfStateRows, ForAll(Sequence(CountRows(colDfStates)) As n, With({entry: Index(colDfStates, n.Value)}, {
                rowNo: n.Value,
                state: Text(entry.stateCode),
                miles: If(Mod(entry.miles, 1) = 0, Text(entry.miles, "[$-en-US]0", "en-US"), Text(entry.miles, "[$-en-US]0.##", "en-US"))
            })));
            If(IsEmpty(colDfStateRows), Collect(colDfStateRows, {rowNo: 1, state: "", miles: ""}));
            // Photos are optional, so the form still opens if they can't be read.
            Set(dfPhotosRead, IfError(
                Refresh('scaleTicketImages (transport/driver/v1.0)'), false,
                ClearCollect(colDfPhotos, Sort(Filter('scaleTicketImages (transport/driver/v1.0)' As photo, photo.deliveryFormId = dfHeader.deliveryFormId), createdAt, SortOrder.Ascending)), false,
                true
            ));
            If(!dfPhotosRead, Clear(colDfPhotos));
            Set(dfPhotoPending, false);
            Set(dfPhotoBusy, false);
            Set(dfPhotoData, "");
            // The name on the form can belong to an earlier driver if the load was reassigned.
            Set(dfSigner, Coalesce(If(dfHeader.driverId = dfLoad.driverId, dfHeader.driverName), User().FullName, dfLoad.driverId));
            Set(dfCurrent,
                With({h: dfHeader},
                    {
                        deliveryFormId: h.deliveryFormId,
                        PrevMiles: If(Coalesce(h.previousLoadOdometer, 0) = 0, "", If(Mod(h.previousLoadOdometer, 1) = 0, Text(h.previousLoadOdometer, "[$-en-US]0", "en-US"), Text(h.previousLoadOdometer, "[$-en-US]0.#####", "en-US"))),
                        pickupLocation: h.pickupFrom,
                        Trailer: If(dfCanEdit, Coalesce(dfLoad.trailerAssetNo, h.trailerNo), Coalesce(h.trailerNo, dfLoad.trailerAssetNo)),
                        TripDate: If(IsBlank(h.receiptDate) || Left(Text(h.receiptDate), 4) = "0001", "", Text(DateValue(Text(h.receiptDate)), "[$-en-US]yyyy-mm-dd")),
                        WaitMins: If(Coalesce(h.waitTimeMinutes, 0) = 0, "", If(Mod(h.waitTimeMinutes, 1) = 0, Text(h.waitTimeMinutes, "[$-en-US]0", "en-US"), Text(h.waitTimeMinutes, "[$-en-US]0.#####", "en-US"))),
                        StartTime: If(IsBlank(h.timeStart) || Left(Text(h.timeStart), 8) = "00:00:00", "", IfError(Text(TimeValue(Text(h.timeStart)), "[$-en-US]hh:mm"), "") = "00:00", "", IfError(Text(TimeValue(Text(h.timeStart)), "[$-en-US]hh:mm"), Left(Text(h.timeStart), 5))),
                        EndTime: If(IsBlank(h.timeEnd) || Left(Text(h.timeEnd), 8) = "00:00:00", "", IfError(Text(TimeValue(Text(h.timeEnd)), "[$-en-US]hh:mm"), "") = "00:00", "", IfError(Text(TimeValue(Text(h.timeEnd)), "[$-en-US]hh:mm"), Left(Text(h.timeEnd), 5))),
                        StartMiles: If(Coalesce(h.odometerStart, 0) = 0, "", If(Mod(h.odometerStart, 1) = 0, Text(h.odometerStart, "[$-en-US]0", "en-US"), Text(h.odometerStart, "[$-en-US]0.#####", "en-US"))),
                        ArrivalMiles: If(Coalesce(h.odometerAtDelivery, 0) = 0, "", If(Mod(h.odometerAtDelivery, 1) = 0, Text(h.odometerAtDelivery, "[$-en-US]0", "en-US"), Text(h.odometerAtDelivery, "[$-en-US]0.#####", "en-US"))),
                        ReasonText: h.milesReasonOther,
                        Shop: h.milesReasonShop,
                        Fuel: h.milesReasonFuel,
                        EmptyReturn: h.milesReasonEmptyReturn,
                        Other: !IsBlank(h.milesReasonOther),
                        Tract: h.tractNo,
                        CutBy: Switch(Lower(Substitute(Substitute(Substitute(Text(h.woodCutBy), "_x0020_", ""), "_", ""), " ", "")), "nfhcrew", "NFH Crew", "contractor", "Contractor", If(IsBlank(h.cuttingContractor), "", "Contractor")),
                        Cutter: h.cuttingContractor,
                        Unweighed: h.notWeighed,
                        Signed: If(dfCanEdit, !IsBlank(h.driverSignature) && h.driverSignature = dfSigner, !IsBlank(h.driverSignature)),
                        Bales: If(Coalesce(h.baleCount, 0) = 0, "", If(Mod(h.baleCount, 1) = 0, Text(h.baleCount, "[$-en-US]0", "en-US"), Text(h.baleCount, "[$-en-US]0.#####", "en-US"))),
                        Ticket: h.scaleTicketNo,
                        ScalePlace: h.scaleLocation,
                        Gross: If(Coalesce(h.grossWeight, 0) = 0, "", If(Mod(h.grossWeight, 1) = 0, Text(h.grossWeight, "[$-en-US]0", "en-US"), Text(h.grossWeight, "[$-en-US]0.#####", "en-US"))),
                        Tare: If(Coalesce(h.tareWeight, 0) = 0, "", If(Mod(h.tareWeight, 1) = 0, Text(h.tareWeight, "[$-en-US]0", "en-US"), Text(h.tareWeight, "[$-en-US]0.#####", "en-US"))),
                        Recipient: h.deliveredTo,
                        FarmNumber: h.farmNo,
                        HouseNumber: h.houseNo
                    }
                )
            );
            Set(dfCutChoice, dfCurrent.CutBy);
            Set(dfCutName, If(dfCutChoice = "Contractor", dfCurrent.Cutter, ""));
            Set(dfStartValue, dfCurrent.StartTime);
            Set(dfEndValue, dfCurrent.EndTime);
            Set(dfPickFor, "");
            Clear(colDfErrors);
            Set(dfTruckGap, 0);
            Set(dfPrevGap, 0);
            Set(dfMilesGap, 0);
            Set(dfStatesGap, 0);
            Set(dfScaleGap, 0);
            Set(dfDeliveryGap, 0);
            Set(dfProductsGap, 0);
            Set(dfReviewGap, 0);
            Set(dfTruckClosed, false);
            Set(dfMilesClosed, false);
            Set(dfStatesClosed, false);
            Set(dfScaleClosed, false);
            Set(dfDeliveryClosed, false);
            Set(dfProductsClosed, false);
            Set(dfReviewClosed, false);
            Reset(dfTripDate);
            Reset(dfWaitMins);
            Reset(dfPrev);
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
            Reset(dfPhotoPick);
            Reset(dfRecipient);
            Reset(dfFarmNumber);
            Reset(dfHouseNumber);
            Reset(dfShop);
            Reset(dfFuel);
            Reset(dfEmptyReturn);
            Reset(dfOther);
            Reset(dfUnweighed);
            Reset(dfSign);
            Set(dfBusy, false);
            Set(dfView, "Receipt");
            true
        ),
        Notify("Could not open the receipt. " & FirstError.Message, NotificationType.Error)
    );
    Set(dfBusy, false)
)
