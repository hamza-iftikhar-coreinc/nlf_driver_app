# Driver API field mapping

The galleries use driverLoads and deliveryForms. The default Open formula (file 06) uses only those two tables. All versions assign dfHeader from deliveryForms. File 08 reads child rows into dfExpandedReceipt through DriverReceipts version 1.1. Both connections must use the same environment, company and delegated driver identity. See [connector setup](ExpandedReceipt.md) and the API definitions in `src/DriverApp/APIs`.

## Reading a receipt

| Studio control | GET entity | Selection |
| --- | --- | --- |
| `dfLoadList.Items` | `driverLoads` | Items is `colDfLoads`, a copy filled by OnStart, **Refresh** and **My Loads**, so scrolling doesn't wait for the server. The server scopes loads to the driver. Sorted by `loadDate`, then `loadFormId`, newest first. Show `loadFormId`, `truckNo`, `driverName`, `loadDate`, `deliveryFormCount` and `status`. `dfLoadOpen` stores `id` in `dfSelectedLoadId`. |
| `dfList.Items` | `deliveryForms` | Filter by the selected `loadFormId`. Show `deliveryFormId`, `salesOrderNo`, `customerName`, `farmName` or destination, `deliveryAddress`, `receiptDate` and `status`. |
| `dfOpen.OnSelect` | `deliveryForms` | Capture `ThisItem.id` in `dfSelectedDeliveryId`, refresh the load and receipt and check the returned parent GUID. |
| `dfStateTotal.Text` | `deliveryForms` | Show the saved `stateMilesTotal` separately from the driver's local entries and delivery odometer miles. |

The screen uses the full Studio source names, including the API category, for example `Filter('deliveryForms (transport/driver/v1.0)' As formRow, formRow.loadFormId = dfLoad.loadFormId)`. The GET entity column lists the shorter HTTP names. The first gallery reads driverLoads. The second filters deliveryForms by the stored load code, corresponding to GET /driverLoads({loadId})/deliveryForms. File 08 calls `DriverReceipts.GetDelivery(dfBcEnvironment, dfBcCompanyId, Text(dfSelectedDeliveryId))`. The maker uses ListCompanies only during setup. The app checks the receipt GUID, receipt number, load GUID and load number before loading lines. The returned code fields are distinct from record GUIDs. The second gallery lists delivery forms directly and shows each `salesOrderNo`.

### Expanded receipt contract

The driver API guide defines `GET /deliveryForms({deliveryId})?$expand=products,stateMiles`. The receipt is one object. Its `stateMiles` property is an array of records and `stateMilesTotal` is a decimal. Page 50601 links page 50603 by Delivery Form ID. The API also defines a standalone state entity set, but the app does not require that source. See [the driver API guide](https://github.com/ahmadnawaz121/nlf-transportation-hub/blob/dev/src/DriverApp/README.md) and [expanded receipt setup](ExpandedReceipt.md). Page 50601 also links product page 50602 by Delivery Form ID. The action requests both child arrays without a separate products or stateMiles table.

## Receipt fields

| Section | Power Apps controls | Business Central values |
| --- | --- | --- |
| Header | `dfBrand`, `dfTitle`, `dfSubtitle`, `dfMode` | `loadFormId` in the Delivery Forms title, `status` and `detailsInitialized` for Editing / Read only. `companyName` is no longer displayed. |
| Driver and truck | `dfDriver`, `dfVehicle`, `dfTruckDesc`, `dfTrailer`, `dfTrailerDesc` | All read-only. `driverName` or `driverId`; `vehicleNo` or load `truckNo`; load `truckAssetDescription`; load `trailerAssetNo` or `trailerNo` (the saved `trailerNo` comes first when the form is not editable); load `trailerAssetDescription`, blank if the trailer shown is not the one on the load. Saving still sends the trailer shown as `trailerNo`. |
| Time | `dfTripDate`, `dfStartPick`, `dfEndPick` (both open the `dfTimeCard` picker), `dfWaitMins` | `receiptDate`, `timeStart`, `timeEnd`, `waitTimeMinutes`. Hidden labels `dfTripDateText`, `dfStartTime` and `dfEndTime` hold the values to send. |
| Miles | `dfPrev`, `dfStartMiles`, `dfArrivalMiles`, `dfGap`, `dfTrip` | `previousLoadOdometer`, `odometerStart`, `odometerAtDelivery`, `milesSinceLastLoad`, `totalMiles`. The driver can enter `dfPrev`; an empty box is saved as 0. Read-only forms display stored totals. Open forms recalculate them. Zero readings represent missing entries. |
| Reasons | `dfShop`, `dfFuel`, `dfEmptyReturn`, `dfOther`, `dfReasonText` | `milesReasonShop`, `milesReasonFuel`, `milesReasonEmptyReturn`, `milesReasonOther`. The last field contains text. |
| State mileage | `dfStateList` with `dfStateCode`, `dfStateMiles`, `dfStateRemove`; `dfStateAdd` | `colDfStateRows` holds one row per state, loaded from `stateMiles.stateCode` and `stateMiles.miles`. Every save sends the full list. |
| Pickup | `dfOrigin`, `dfTract`, `dfCutNfh` or `dfCutContractor`, `dfCutter` | `pickupFrom`, `tractNo`, `woodCutBy`, `cuttingContractor` |
| Scale | `dfTicket`, `dfScalePlace`, `dfGross`, `dfTare`, `dfNet`, `dfUnweighed`, `dfBales` | `scaleTicketNo`, `scaleLocation`, `grossWeight`, `tareWeight`, `notWeighed`, `baleCount`. `dfNet` is gross minus tare and is not sent when saving; read-only forms show `netWeight`. The hint and net weight title use `weightUnit`. |
| Scale ticket photos | `dfPhotoPick`, `dfPhotoImage` (hands the chosen photo to the formula), `dfPhotoRetry`, `dfPhotoList` with `dfPhotoLabel` and `dfPhotoDrop` | `colDfPhotos` holds the rows of `scaleTicketImages` for this form. `dfAttacher` (file 18) sends changes through `DeliveryFormAttach` and `DeliveryFormDetach`, then reads the new `revision`. Tapping a file name reads that photo from `scaleTicketImageContents` and shows it in `dfViewPhoto`. |
| Delivery | `dfCustomer`, `dfFarm`, `dfRecipient`, `dfAddress`, `dfFarmNumber`, `dfHouseNumber`, `dfPO` | `customerName`, `farmName`, `deliveredTo`, `deliveryAddress` (display only), `farmNo`, `houseNo`, `poNo` |
| Products | `dfProductList`, `dfProductName`, `dfProductDetails`, `dfProductOrdered`, `dfProductUom`, `dfProductQty` | `products[]` sorted by numeric `lineNo`. Each row displays `description`, `productNo`, available `woodSpecies` and `productNotes`, plus `orderedQuantity`, `deliveredQuantity` and `unitOfMeasureCode`. The UOM dropdown has that one unit, already selected. It is not sent when saving, because the API rejects it. |
| Review | `dfSummary`, `dfReviewHint`, `dfSign`, `dfSignature` | Current entries. Ticking `dfSign` sends the driver name (`dfSigner`) as `driverSignature`. Business Central stamps `signedAt` and Signed By itself. |

## Limits and local behavior

- Only initialized In Progress forms can be edited. Pending forms are read-only until the driver taps Start. Confirm the actual status strings and date/time types in the organization's connector.
- `dfDraft` saves partial entries to Business Central. Unsaved entries are lost when the driver leaves the form.
- `dfFinish` checks all entries, saves them and completes the delivery. Problems go into `colDfErrors` and show in red `dfErr…` labels below the fields.
- Product rows must match the selected receipt GUID (deliveryId) and printed deliveryFormId. The list shows up to three rows at once and scrolls for additional rows. Rows are refreshed from the API on every open, including draft resume. No product edits or unit conversions occur.
- File 10 can read the driver products table filtered by deliveryFormId when that table is available. File 06 has no product source. Both show the saved state total and allow local state entries on editable receipts.
- The layout supports up to four state rows. With the expanded connector, a larger result shows a warning and prevents partial display. Check the organization's [Power Apps delegation](https://learn.microsoft.com/en-us/power-apps/maker/canvas-apps/delegation-overview) warnings and [collection limits](https://learn.microsoft.com/en-us/power-platform/power-fx/reference/function-clear-collect-clearcollect). For larger workloads use server-side paging or a connector that exposes the navigation calls.
