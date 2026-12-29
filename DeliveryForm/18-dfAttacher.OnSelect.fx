// Hidden button that attaches or removes one scale ticket photo.
// dfPhotoAction is "Add" or "Remove". Trying again reuses dfPhotoId, so nothing is attached twice.
If(
    IsBlank(dfSelectedDeliveryId) || !dfCanEdit || IsBlank(dfHeader.revision) || IsBlank(dfPhotoId),
    Set(dfPhotoBusy, false);
    Set(dfBusy, false);
    Notify("Open a started delivery before changing its photos.", NotificationType.Error),

    Set(dfBusy, true);
    Set(dfPhotoBusy, true);
    Set(dfPhotoPending, true);
    // Use the current revision, so an out-of-date one can't block the photo or Try again.
    Set(dfReread, IfError(
        Refresh('deliveryForms (transport/driver/v1.0)'), false,
        Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)), false,
        !IsBlank(dfFresh.revision)
    ));
    // If someone else changed the details, stop. Taking the new revision would let the next save overwrite them.
    // In the revision, everything from the first product or state row on is unaffected by photos.
    Set(dfPhotoClash, dfReread && Text(dfFresh.revision) <> Text(dfHeader.revision) && With(
        {versions: ForAll(Table(dfHeader, dfFresh) As h, JSON({
            rows: Mid(Text(h.revision), Coalesce(Find("|p:", Text(h.revision)), Find("|s:", Text(h.revision)), Len(Text(h.revision)) + 1)),
            status: Text(h.status), loadFormId: h.loadFormId, driverId: h.driverId,
            trailerNo: h.trailerNo, receiptDate: Text(h.receiptDate), timeStart: Text(h.timeStart), timeEnd: Text(h.timeEnd),
            waitTimeMinutes: h.waitTimeMinutes, previousLoadOdometer: h.previousLoadOdometer,
            odometerStart: h.odometerStart, odometerAtDelivery: h.odometerAtDelivery,
            milesReasonShop: h.milesReasonShop, milesReasonFuel: h.milesReasonFuel,
            milesReasonEmptyReturn: h.milesReasonEmptyReturn, milesReasonOther: h.milesReasonOther,
            tractNo: h.tractNo, woodCutBy: Text(h.woodCutBy), cuttingContractor: h.cuttingContractor,
            notWeighed: h.notWeighed, scaleTicketNo: h.scaleTicketNo, scaleLocation: h.scaleLocation,
            grossWeight: h.grossWeight, tareWeight: h.tareWeight, baleCount: h.baleCount,
            deliveredTo: h.deliveredTo, farmNo: h.farmNo, houseNo: h.houseNo, driverSignature: h.driverSignature
        }, JSONFormat.Compact))},
        First(versions).Value <> Last(versions).Value
    ));
    If(dfReread && !dfPhotoClash, Set(dfHeader, dfFresh));
    Set(dfPhotoResult, If(
        !dfReread,
        {ok: "false", message: "Could not read this delivery form. Check your connection."},
        dfPhotoClash,
        {ok: "false", message: "This delivery was changed in Business Central after you opened it. Note your entries, then exit and open it again."},
        dfPhotoAction = "Remove",
        IfError(
            DeliveryFormDetach.Run(Text(dfSelectedDeliveryId), Text(dfHeader.revision), dfPhotoId),
            {ok: "false", message: FirstError.Message}
        ),
        IfError(
            DeliveryFormAttach.Run(Text(dfSelectedDeliveryId), Text(dfHeader.revision), dfPhotoId, dfPhotoName, dfPhotoData),
            {ok: "false", message: FirstError.Message}
        )
    ));
    // Every photo change also changes the revision that the next save needs.
    Set(dfPhotoReadError, "");
    // The list is read separately. If only the list fails, the driver can still save.
    Set(dfPhotosListed, IfError(
        Refresh('scaleTicketImages (transport/driver/v1.0)'),
        Set(dfPhotoReadError, "scaleTicketImages: " & FirstError.Message); false,
        ClearCollect(colDfPhotos, Sort(Filter('scaleTicketImages (transport/driver/v1.0)' As photo, photo.deliveryFormId = dfHeader.deliveryFormId), createdAt, SortOrder.Ascending)),
        Set(dfPhotoReadError, "scaleTicketImages: " & FirstError.Message); false,
        true
    ));
    // Read the form last, so it has the newest revision.
    Set(dfReread, IfError(
        Refresh('deliveryForms (transport/driver/v1.0)'),
        Set(dfPhotoReadError, "deliveryForms: " & FirstError.Message); false,
        Set(dfFresh, LookUp('deliveryForms (transport/driver/v1.0)' As receipt, receipt.id = dfSelectedDeliveryId)),
        Set(dfPhotoReadError, "deliveryForms: " & FirstError.Message); false,
        !IsBlank(dfFresh.revision)
    ));
    // After a timeout, the change may still have gone through. Only the list can show that.
    Set(dfPhotoDone, dfReread && !dfPhotoClash && (
        dfPhotoResult.ok = "true" ||
        (dfPhotosListed && If(
            dfPhotoAction = "Remove",
            CountIf(colDfPhotos As photo, Lower(Text(photo.id)) = Lower(dfPhotoId)) = 0,
            CountIf(colDfPhotos As photo, Lower(Text(photo.requestId)) = Lower(dfPhotoId)) > 0
        ))
    ));
    If(
        dfPhotoDone,
        Set(dfHeader, dfFresh);
        Set(dfPhotosRead, dfPhotosListed);
        If(dfPhotoAction = "Remove", RemoveIf(colDfPhotos, Lower(Text(id)) = Lower(dfPhotoId)));
        Set(dfPhotoPending, false);
        Set(dfPhotoData, "");
        Reset(dfPhotoPick);
        If(
            dfPhotosListed,
            Notify(If(dfPhotoAction = "Remove", "Photo removed.", "Photo attached to the delivery in Business Central."), NotificationType.Success),
            Notify("The photo was " & If(dfPhotoAction = "Remove", "removed", "attached") & ", but the photo list could not be loaded. You can still save. " & dfPhotoReadError, NotificationType.Warning, 10000)
        ),

        dfPhotoResult.ok = "true",
        Notify("The photo was " & If(dfPhotoAction = "Remove", "removed", "attached") & ", but the form could not be refreshed. Tap Try again before saving. " & dfPhotoReadError, NotificationType.Warning, 10000),

        Notify("The photo was not " & If(dfPhotoAction = "Remove", "removed. ", "attached. ") & dfPhotoResult.message & " Your other entries are still on this screen.", NotificationType.Error, 10000)
    );
    Set(dfPhotoBusy, false);
    Set(dfBusy, false)
)
