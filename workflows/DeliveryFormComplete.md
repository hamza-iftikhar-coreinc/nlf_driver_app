# DeliveryFormComplete

Marks a delivery as Completed and locks the form. Drivers can't undo this in the app.

The app calls it when the driver taps **Complete delivery** and confirms. The app saves the entries with [DeliveryFormSave](DeliveryFormSave.md) first, reads the new revision, then calls this flow.

| | |
| --- | --- |
| Type | Instant cloud flow, called from the driver app |
| Business Central action | `deliveryForm-completeDelivery` |
| Inputs | Two, all Text |
| Outputs | `ok` and `message`, both Text |

The name must be exactly `DeliveryFormComplete`, because the app calls the flow by name.

## Before you start

- Work in the same Power Platform environment as the app.
- The Business Central extension with the `transport/driver/v1.0` API must be installed in the Business Central environment you use.
- You need a Business Central connection.

## Create the flow

**Shortcut:** if you already have one of the other two flows, use **Save as** on its details page. Rename the copy `DeliveryFormComplete`, change **Action name** to `deliveryForm-completeDelivery` and the success `message` to `Completed`. If you copied `DeliveryFormSave`, delete the `payload` input. Check that the Id and ExpectedRevision values are still filled in, then **turn the flow on**, because copies start turned off. Finish with step 6.

### 1. Create it and add the trigger

1. Go to [make.powerautomate.com](https://make.powerautomate.com) and choose **Create → Instant cloud flow**.
2. Name it `DeliveryFormComplete`, select **When Power Apps calls a flow (V2)** and choose **Create**.
3. Open the trigger and use **Add an input → Text** to add these inputs, in this order:

| Order | Name | What the app sends |
| --- | --- | --- |
| 1 | `deliveryId` | The id of the delivery form in Business Central |
| 2 | `revision` | The version of the form that the app last read |

The order matters, because the app sends the values by position.

### 2. Add the Business Central step

1. Add the action **Dynamics 365 Business Central → Run action (V3)**.
2. Rename the step to exactly `Run save`. The error message in step 4 uses this name.
3. Fill in the fields from top to bottom. The current setup uses the environment and company shown here. Always use the same ones as the app's tables.

| Field | Value |
| --- | --- |
| Environment | `SANDBOX` |
| Company | `Logistics TX` |
| API category | `transport/driver/v1.0` |
| Action name | `deliveryForm-completeDelivery` |
| Id | `deliveryId` from the trigger |
| ExpectedRevision | `revision` from the trigger |

Pick the trigger values from the dynamic content list (the lightning icon). Don't type their names. If ExpectedRevision isn't showing, choose **Advanced parameters → Show all**.

4. In the step's **Settings**, set **Retry policy** to **None**.

### 3. Add the success reply

Below `Run save`, add **Respond to a Power App or flow** with two **Text** outputs:

| Output | Value |
| --- | --- |
| `ok` | `true` |
| `message` | `Completed` |

### 4. Add the failure reply

1. Select the **+** between `Run save` and the success reply, choose **Add a parallel branch**, and add another **Respond to a Power App or flow**.
2. Add the same two **Text** outputs. Enter the `message` value as an expression (**fx**), not as plain text.

| Output | Value |
| --- | --- |
| `ok` | `false` |
| `message` | the expression below |

```text
coalesce(body('Run_save')?['error']?['message'], body('Run_save')?['message'], 'Business Central rejected the request.')
```

3. In this reply, open **Settings → Run after → Run save**. Tick only **Has failed** and **Has timed out**, and untick **Is successful**.

If there is no parallel branch option, add the second reply at the bottom of the flow. Then, under **Run after**, tick `Run save` and remove the first reply.

Output names must be lowercase and the same in both replies.

### 5. Save

The finished flow looks like this:

```text
When Power Apps calls a flow (V2)
        |
     Run save
      /     \
 success   failed or timed out
 ok=true   ok=false
```

### 6. Use the driver's own connection

1. On the flow's details page, find **Run only users** and choose **Edit**.
2. Set the Business Central connection to **Provided by run-only user** and save.

This is required. Business Central identifies the driver from this connection. With a shared connection, every call would run as the flow's owner.

### 7. Add it to the app

1. In Power Apps Studio, open the **Power Automate** pane, choose **Add flow** and select `DeliveryFormComplete`.
2. If you change the flow's inputs or outputs later, refresh it in this pane.
3. When you share the app with drivers, share the flow with them as run-only users too.

## How the app uses it

The call is in the hidden button `dfSaver` (file `16-dfSaver.OnSelect.fx`):

```powerfx
DeliveryFormComplete.Run(Text(dfSelectedDeliveryId), Text(dfHeader.revision))
```

The app treats the call as successful only when `ok` is the text `true`. Otherwise it shows `message` to the driver.

## What Business Central checks

- The delivery must belong to a load assigned to the signed-in driver, the load must be open, and the status must be In Progress.
- `revision` must match the current one.
- The date and Delivered to are required.
- At least one product needs a delivered quantity above 0.
- State miles must add up to the total miles.
- Odometer start and At delivery must both be filled in or both be empty. Odometer start is required if there is a last load reading.
- A contractor name is required if a contractor cut the wood, and a gross weight if there is a tare weight.
- If Time end is empty, Business Central fills it in from its own clock.
- When the last open delivery on a load is completed, Business Central completes the load too.

The app checks more than this. For example, it also requires the signature and both times.

Calling it again on a completed delivery changes nothing and returns no error.

## Test it

Test from the app, signed in as a user mapped to the driver on the load. Running the flow by hand needs a real delivery id and its current revision.

Use a test delivery, because completing it can't be undone in the app.

1. Tap **Complete delivery** with fields missing. The app should mark them, and nothing should be sent.
2. Fill in the form, tap **Complete delivery** and confirm. The app should show that the delivery is completed.
3. In Business Central, the status should be Completed. In the app, the card should show **View**.
4. Complete the last delivery on a load. The app should return to My loads, and the load should be gone.

## If something goes wrong

Open the failed run in the flow's run history and select `Run save` to see the full reply from Business Central.

| Problem | Cause and fix |
| --- | --- |
| `deliveryForm-completeDelivery` isn't in the Action name list | The API category is wrong, or the environment doesn't have the latest extension. |
| "The Delivery Form changed after it was read" | Someone else changed the form, so the revision is old. Open the form again. |
| "not mapped to an active truck driver" | The user has no active driver mapping in Business Central, or step 6 was missed. |
| "not available to your driver account" | The load belongs to another driver, or step 6 was missed. |
| The app shows an error on `DeliveryFormComplete.Run` | The flow isn't in the app, its name is different, or its inputs are missing or in the wrong order. |
| Always "Business Central rejected the request." | The step isn't named `Run save`, or Business Central sent no message. Check the run history. |
| The call timed out | The app reads the status again by itself. If the delivery was completed, it shows success. If not, the entries are already saved, so the driver can tap **Complete delivery** again. |
