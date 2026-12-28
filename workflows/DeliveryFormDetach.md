# DeliveryFormDetach

Removes one scale ticket photo from a delivery in Business Central. The app calls it when the driver taps **Remove** and confirms.

| | |
| --- | --- |
| Type | Instant cloud flow, called from the driver app |
| Business Central action | `deliveryForm-deleteScaleTicketImage` |
| Inputs | Three, all Text |
| Outputs | `ok` and `message`, both Text |

The name must be exactly `DeliveryFormDetach`, because the app calls the flow by name.

## Before you start

- Business Central needs extension version **1.0.0.20** or later.
- Give each driver the **DRIVER TICKET IMAGES** permission set in Business Central. Without it, photos can't be attached, listed or removed. The rest of the app keeps working.
- [DeliveryFormSave](DeliveryFormSave.md) should already exist, because this flow starts as a copy of it.

## Create the flow

1. Open `DeliveryFormSave` in Power Automate, choose **Save as** and name the copy `DeliveryFormDetach`.
2. Open the copy for editing. In the trigger, delete `payload` and add the missing **Text** inputs, so the list is exactly this, in this order:

| Order | Name | What the app sends |
| --- | --- | --- |
| 1 | `deliveryId` | The id of the delivery form in Business Central |
| 2 | `revision` | The version of the form that the app last read |
| 3 | `imageId` | The id of the photo in Business Central |

3. In `Run save`, change **Action name** to `deliveryForm-deleteScaleTicketImage` and set the fields. Pick the values from the dynamic content list. Keep the step name `Run save`, because the failure reply uses it.

| Field | Value |
| --- | --- |
| Environment, Company, API category | Same as `DeliveryFormSave` |
| Id | `deliveryId` |
| ExpectedRevision | `revision` |
| imageId | `imageId` |

4. Check that **Settings → Retry policy** is still **None**.
5. In the success reply, change `message` to `Removed`. Leave `ok` and the failure reply as they are.
6. Save, then **turn the flow on**, because copies start turned off.
7. Under **Run only users**, set the Business Central connection to **Provided by run-only user**. Business Central identifies the driver from this connection.
8. In Power Apps Studio, open the **Power Automate** pane, choose **Add flow** and select `DeliveryFormDetach`. Share the flow with the drivers as run-only users.

## What Business Central checks

- The delivery must belong to a load assigned to the signed-in driver, and must not be Completed or Cancelled.
- The photo must belong to that delivery and be marked as a scale ticket.
- `revision` must match the current one.
