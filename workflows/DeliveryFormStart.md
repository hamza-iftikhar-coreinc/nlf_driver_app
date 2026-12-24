# DeliveryFormStart

Changes a delivery from Pending to In Progress, so the driver can enter details.

The app calls it when the driver taps **Start** on a delivery card and confirms. The form then opens for editing.

| | |
| --- | --- |
| Type | Instant cloud flow, called from the driver app |
| Business Central action | `deliveryForm-startDelivery` |
| Inputs | Two, all Text |
| Outputs | `ok` and `message`, both Text |

The name must be exactly `DeliveryFormStart`, because the app calls the flow by name.

## Before you start

- Work in the same Power Platform environment as the app.
- The Business Central extension with the `transport/driver/v1.0` API must be installed in the Business Central environment you use.
- You need a Business Central connection.

## Create the flow

**Shortcut:** if you already have one of the other two flows, use **Save as** on its details page. Rename the copy `DeliveryFormStart`, change **Action name** to `deliveryForm-startDelivery` and the success `message` to `Started`. If you copied `DeliveryFormSave`, delete the `payload` input. Check that the Id and ExpectedRevision values are still filled in, then **turn the flow on**, because copies start turned off. Finish with step 6.

### 1. Create it and add the trigger

1. Go to [make.powerautomate.com](https://make.powerautomate.com) and choose **Create → Instant cloud flow**.
2. Name it `DeliveryFormStart`, select **When Power Apps calls a flow (V2)** and choose **Create**.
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
| Action name | `deliveryForm-startDelivery` |
| Id | `deliveryId` from the trigger |
| ExpectedRevision | `revision` from the trigger |

Pick the trigger values from the dynamic content list (the lightning icon). Don't type their names. If ExpectedRevision isn't showing, choose **Advanced parameters → Show all**.

4. In the step's **Settings**, set **Retry policy** to **None**.

### 3. Add the success reply

Below `Run save`, add **Respond to a Power App or flow** with two **Text** outputs:

| Output | Value |
| --- | --- |
| `ok` | `true` |
| `message` | `Started` |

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

1. In Power Apps Studio, open the **Power Automate** pane, choose **Add flow** and select `DeliveryFormStart`.
2. If you change the flow's inputs or outputs later, refresh it in this pane.
3. When you share the app with drivers, share the flow with them as run-only users too.

## How the app uses it

The call is in the confirmation button `dfAskYes` (file `17-dfAskYes.OnSelect.fx`):

```powerfx
DeliveryFormStart.Run(Text(dfSelectedDeliveryId), Text(dfFresh.revision))
```

The app treats the call as successful only when `ok` is the text `true`. Otherwise it shows `message` to the driver.

## What Business Central checks

- The delivery must belong to a load assigned to the signed-in driver, and the load must still be open.
- The form's details must be initialized, and its status must be Pending.
- `revision` must match the current one.
- Business Central records who started the delivery and when, and sets the load to In Progress.
- If Time start is empty, Business Central fills it in from its own clock.

Calling it again on a delivery that is already In Progress changes nothing and returns no error.

## Test it

Test from the app, signed in as a user mapped to the driver on the load. Running the flow by hand needs a real delivery id and its current revision.

1. Tap **Start** on a Pending delivery, then **Cancel**. Nothing should change.
2. Tap **Start** again and confirm. The form should open for editing.
3. In Business Central, the delivery and its load should both be In Progress.
4. Check that Time start matches the driver's local time. If it is off by whole hours, the time zone needs correcting.

## If something goes wrong

Open the failed run in the flow's run history and select `Run save` to see the full reply from Business Central.

| Problem | Cause and fix |
| --- | --- |
| `deliveryForm-startDelivery` isn't in the Action name list | The API category is wrong, or the environment doesn't have the latest extension. |
| "The Delivery Form changed after it was read" | Someone else changed the form, so the revision is old. Open the form again. |
| "not mapped to an active truck driver" | The user has no active driver mapping in Business Central, or step 6 was missed. |
| "not available to your driver account" | The load belongs to another driver, or step 6 was missed. |
| The app shows an error on `DeliveryFormStart.Run` | The flow isn't in the app, its name is different, or its inputs are missing or in the wrong order. |
| Always "Business Central rejected the request." | The step isn't named `Run save`, or Business Central sent no message. Check the run history. |
| The call timed out | The delivery may still have started. Refresh the list: if the card shows **Continue**, it did. If not, tap **Start** again. |
