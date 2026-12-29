# Start, save and complete a delivery

| Button | Where | What it does |
| --- | --- | --- |
| Start | Delivery forms, Pending card | Asks for confirmation, sets the delivery to In Progress and opens it. |
| View | Delivery forms, Pending card | Opens the form read-only. |
| Continue | Delivery forms, In Progress card | Opens the form for editing. |
| Save draft | Inside the form | Saves the entries to Business Central, even with fields missing. The form stays open. |
| Complete delivery | Inside the form | Checks everything, asks for confirmation, saves, completes the delivery and locks the form. |

Business Central completes the load when its last open delivery is completed. The load then leaves My loads.

## 1. Create the flows

The app needs five flows. This section covers `DeliveryFormSave`, `DeliveryFormStart` and `DeliveryFormComplete`. The scale ticket photo flows have their own guides: [DeliveryFormAttach](../workflows/DeliveryFormAttach.md) and [DeliveryFormDetach](../workflows/DeliveryFormDetach.md). Keep the names exactly as written.

### DeliveryFormSave

1. **Trigger: Power Apps (V2).** Add three **Text** inputs in this order: `deliveryId`, `revision`, `payload`.
2. Add **Dynamics 365 Business Central → Run action (V3)** and rename it `Run save`.
   - Environment and company: the ones the app uses. API category: `transport/driver/v1.0`.
   - Action name: the `deliveryForms` action ending in `save`.
   - Record ID: `deliveryId`. expectedRevision: `revision`. payload: `payload`.
   - **Settings → Retry policy → None**.
3. After `Run save`, add **Respond to a Power App or flow** with two **Text** outputs: `ok` = `true` and `message` = `Saved`.
4. Add a **parallel branch** after `Run save` with a second **Respond to a Power App or flow** and the same two outputs. Set `ok` = `false`, and `message` to this expression:

   ```text
   coalesce(body('Run_save')?['error']?['message'], body('Run_save')?['message'], 'Business Central rejected the request.')
   ```

   In its **Run after** settings, select only **has failed** and **has timed out**.
5. Save the flow. On its details page, open **Run only users** and set the Business Central connection to **Provided by run-only user**. Business Central identifies the driver from this connection.

### DeliveryFormStart and DeliveryFormComplete

For each one, open `DeliveryFormSave`, choose **Save as**, enter the new name, then change the copy:

1. In `Run save`, change **Action name** to the `deliveryForms` action ending in `startDelivery` or `completeDelivery`. Set Record ID to `deliveryId` and expectedRevision to `revision` again if they were cleared.
2. In the trigger, delete the `payload` input. Only `deliveryId` and `revision` remain, in that order.
3. Keep the step name `Run save`, because the error message expression uses it.
4. Save, **turn the flow on** (copies start turned off) and set **Run only users** as in step 5 above.

If the two actions are not in the list, the Business Central environment does not have the update yet.

## 2. Add the flows to the app

In Power Apps Studio, open the **Power Automate** pane, choose **Add flow** and add all the flows. Under **Data**, refresh `deliveryForms` and add `scaleTicketImages` and `scaleTicketImageContents`. Then follow **Updating the existing app** in [MIGRATION.md](MIGRATION.md).

## 3. Test as a mapped driver

| Test | Expected |
| --- | --- |
| Tap View on a Pending delivery | The form opens read-only. Business Central still shows Pending. |
| Tap Start, then Cancel | Nothing changes. |
| Tap Start, then confirm | The form opens for editing. Business Central shows In Progress for the delivery and the load. |
| Check Time start after starting | It matches the driver's local time. If it is off by whole hours, the time zone needs correcting. |
| Tap Time end, choose a time, then Cancel | The old value stays. |
| Tap Time end, choose a time, then Set time | The box shows the chosen time, and it is still there after Save draft and reopening. |
| Check Truck, Trailer and their descriptions | They match the load in Business Central and cannot be edited. |
| Enter only a wait time and tap Save draft | It saves and the form stays open. |
| Enter 15.5 as the wait time | A message below the field asks for whole minutes. Nothing is sent. |
| Open a delivery in the app, complete it in Business Central, then tap Save draft in the app | The app returns to the delivery forms and says it is already completed. |
| Save draft twice in a row | Both saves succeed. |
| Close the app, reopen it and tap Continue | The saved entries come back. |
| Type letters in Odometer start and tap Save draft | The Miles section opens with a message below the field. Nothing is sent. |
| Tap Complete delivery with fields missing | The first section with a problem opens. Other sections show how many entries to fix. |
| Correct a marked entry | Its message disappears. |
| Enter a delivered quantity above the ordered quantity and tap Save draft | The Products section opens with "Can't be more than the ordered 2." below the field. An equal quantity is accepted. |
| Enter 12000 as the last load odometer and 12500 as Odometer start | Miles since last load shows 500. Complete delivery asks for a reason. The value is still there after Save draft and reopening. |
| Enter an At delivery reading below Odometer start | Total miles shows a dash. |
| View a load, go back, then view a different load | A Loading box covers the screen, and only the new load's delivery forms appear. |
| Type a tare weight without saving, then add a photo of the scale ticket | The photo appears in the list and in Business Central. The tare weight is still there, and Save draft succeeds. |
| Tap Remove on a photo, then Cancel | The photo stays. |
| Tap Remove on a photo, then confirm | The photo is gone from the app and Business Central. |
| Choose a photo over 5 MB | The app refuses it and nothing is sent. |
| Turn off the connection and add a photo, then turn it on and tap Try again | The photo is attached once. |
| View a completed delivery with a photo | The photo is listed, without Add photo or Remove. |
| Tap a photo name, on an open and on a completed delivery | The photo opens in a window that fits its shape. X, or a tap anywhere, returns to the form, with unsaved entries still there. |
| Complete a valid delivery | Business Central shows Completed. The card shows View. |
| Complete the last delivery on a load | The app returns to My loads and the load is gone. |
| Change the form in Business Central while it is open in the app, then Save draft | The save is refused and the entries stay on the screen. |

## Behavior to know

- Entries that were not saved are lost when the driver leaves the form or closes the app.
- Photos are attached or removed immediately, without Save draft. They are optional and stay attached if the driver discards the other entries.
- The app lists attached photos by file name. Tap a name to view the photo, also on a completed delivery.
- If someone changes the form in Business Central while it is open in the app, the driver must reopen it before saving.
- Start and end times are required to complete. Business Central fills an empty start time when the delivery is started.
- A saved date or time can be changed but not cleared.
- A time of 00:00 shows as empty when the form is reopened, because the app cannot tell it from a missing time.
- Wood species and product notes are not entered in the app yet.
