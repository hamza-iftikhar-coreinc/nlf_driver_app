# DeliveryFormAttach

Attaches one scale ticket photo to a delivery in Business Central. The app calls it as soon as the driver chooses a photo.

| | |
| --- | --- |
| Type | Instant cloud flow, called from the driver app |
| Business Central action | `deliveryForm-uploadScaleTicketImage` |
| Inputs | Five, all Text |
| Outputs | `ok` and `message`, both Text |

The name must be exactly `DeliveryFormAttach`, because the app calls the flow by name.

## Before you start

- Business Central needs extension version **1.0.0.20** or later.
- Give each driver the **DRIVER TICKET IMAGES** permission set in Business Central. Without it, photos can't be attached, listed or removed. The rest of the app keeps working.
- [DeliveryFormSave](DeliveryFormSave.md) should already exist, because this flow starts as a copy of it.

## Create the flow

1. Open `DeliveryFormSave` in Power Automate, choose **Save as** and name the copy `DeliveryFormAttach`.
2. Open the copy for editing. In the trigger, delete `payload` and add the missing **Text** inputs, so the list is exactly this, in this order:

| Order | Name | What the app sends |
| --- | --- | --- |
| 1 | `deliveryId` | The id of the delivery form in Business Central |
| 2 | `revision` | The version of the form that the app last read |
| 3 | `requestId` | A new id for each photo. Trying again sends the same id, so the photo is not attached twice |
| 4 | `fileName` | For example `scale-ticket-20261228-101500.jpg` |
| 5 | `contentBase64` | The photo as Base64 text, without a `data:image` prefix |

3. In `Run save`, change **Action name** to `deliveryForm-uploadScaleTicketImage` and set the fields. Pick the values from the dynamic content list. Keep the step name `Run save`, because the failure reply uses it.

| Field | Value |
| --- | --- |
| Environment, Company, API category | Same as `DeliveryFormSave` |
| Id | `deliveryId` |
| ExpectedRevision | `revision` |
| requestId | `requestId` |
| fileName | `fileName` |
| contentBase64 | `contentBase64` |

4. Check that **Settings → Retry policy** is still **None**.
5. In the success reply, change `message` to `Attached`. Leave `ok` and the failure reply as they are.
6. Save, then **turn the flow on**, because copies start turned off.
7. Under **Run only users**, set the Business Central connection to **Provided by run-only user**. Business Central identifies the driver from this connection.
8. In Power Apps Studio, open the **Power Automate** pane, choose **Add flow** and select `DeliveryFormAttach`. Share the flow with the drivers as run-only users.

## What Business Central checks

- The delivery must belong to a load assigned to the signed-in driver, and must not be Completed or Cancelled.
- The photo must be a JPG or PNG of at most 5 MB, and its content must match its file extension.
- `revision` must match the current one.

The photo is stored as an attachment on the delivery form and marked as a scale ticket. It shows under **Scale Ticket Images** on the delivery card. The run history of this flow contains the photo.
