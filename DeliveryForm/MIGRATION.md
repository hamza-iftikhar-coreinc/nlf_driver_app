# Set up the delivery app in a new account

`02-DeliveryForm.yaml` contains the whole current screen: loads, delivery forms, products, state miles, and the Start, Save Draft and Complete Delivery buttons. Connections and the flow belong to the account, so create them first.

1. **Business Central:** the target environment needs the extension version with the driver API and its driver actions, including scale ticket photos (1.0.0.20 or later). Map each driver to their own Business Central user and give them the **DRIVER TICKET IMAGES** permission set.
2. **App:** in Power Apps, create a blank canvas app in the new account. Keep the default `Screen1` empty.
3. **Data:** add these six tables from **Dynamics 365 Business Central → your environment → your company → `transport/driver/v1.0`**:
   - `driverLoads`
   - `deliveryForms`
   - `products`
   - `stateMiles`
   - `scaleTicketImages`
   - `scaleTicketImageContents` (used to open one photo)

   Each must appear as `name (transport/driver/v1.0)`. If Studio adds a suffix such as `_1`, remove the duplicate and add the table again.
4. **Flows:** create `DeliveryFormSave`, `DeliveryFormStart` and `DeliveryFormComplete` with section 1 of [SaveSetup.md](SaveSetup.md), using the new environment and company. Then create [`DeliveryFormAttach`](../workflows/DeliveryFormAttach.md) and [`DeliveryFormDetach`](../workflows/DeliveryFormDetach.md) for the photos. Add all five in the app's Power Automate pane.
5. **App → OnStart:** paste `01-App.OnStart.fx`.
6. **Screen:** select `Screen1` in Tree view, copy all of `02-DeliveryForm.yaml` and press **Ctrl+V**. Paste it once.
7. Choose **App → … → Run OnStart**, then open App checker. It should show no formula errors.
8. Test with section 3 of [SaveSetup.md](SaveSetup.md), then save, publish and share the app and the flows with the drivers.

The screen contains no company ID, password or account name, so nothing in the file needs editing.

## Updating the existing app

1. Complete the Data and Flows steps above, then save a copy of the app.
2. Replace **App → OnStart** with `01-App.OnStart.fx`.
3. On a blank test screen, paste `00-PasteTest.yaml`. A date picker, a time box that opens a picker and an **Add Photo** button should appear without errors. In preview, choose a photo. Line B should show a large number and start with `data:image`. Delete the test screen.
4. Delete `dfReceipt`, paste `02-DeliveryForm.yaml` onto `Screen1` and choose **Run OnStart**.

 This discards any changes made to the screen in Studio.

## Changing the text and control size

Every text, button, input and card size follows the **Size** property of `dfBrand`. It ends with `* 0.65` for wide screens and `* 0.78` for phones. Raise or lower those two numbers to resize the whole app, and make the same change in file 02.

## Changing the app later

If a formula changes in Studio, update it here too. Files 15 to 18 hold the open, save and complete, confirmation, and photo formulas, and file 02 contains a copy of each. They belong to the buttons `dfLoader`, `dfSaver`, `dfAskYes` and `dfAttacher` (all hidden except `dfAskYes`). Files 11 to 14 are older versions. Run `Test-DeliveryFormDefaults.ps1` to confirm that the button formulas match.
