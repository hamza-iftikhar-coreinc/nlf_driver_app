# Delivery receipt for the organization Canvas App

> **Current setup:** use [MIGRATION.md](MIGRATION.md) to install or update the app and [SaveSetup.md](SaveSetup.md) for the flows and tests. File 02 needs driverLoads, deliveryForms, products, stateMiles and three flows. Files 04, 06, 08 and 10 to 14 are older versions. Sections below that describe a two-table screen or drafts kept in the app are out of date.

The default screen requires only driverLoads and deliveryForms. It reads the receipt header and saved mileage total. Per-state entries are manual and Products reports that details are unavailable until a product source is connected. Drafts are local to the current session.

## Restore the two-table app

If the company, driver or vehicle fields show errors after pasting a screen, restore [06-dfOpen.OnSelect.fx](06-dfOpen.OnSelect.fx) in **dfList → dfOpen → OnSelect**. Keep all existing controls. Return to My loads and reopen the receipt to reload the header. Do not run OnStart while you have session drafts.

Files 02 and 05 must always embed file 06. Run `Test-DeliveryFormDefaults.ps1` before distributing the app files. This check fails if either default YAML depends on the optional connector or differs from the working Open formula.

## Optional upgrade for automatic products and state mileage

[Configure DriverReceipts and find your company ID](ExpandedReceipt.md) before changing the app. Keep the two galleries, the Products section and the existing startup formula. Add the connector under Data and replace only **dfList → dfOpen → OnSelect** with [file 08](08-dfOpen.Expanded.OnSelect.fx). Confirm the environment and set the company GUID in the first two lines. File 06 keeps the app usable while the connector is being configured.

## If Connect says “EntitySet products cannot be found”

The expanded setup needs no standalone products connection. Keep driverLoads and deliveryForms and follow the upgrade instructions above. The checks below are optional diagnostics.

The standard [items (v2.0) table](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/api-reference/v2.0/resources/dynamics_item) contains the item catalog. It cannot identify this receipt's lines or quantities. Keep the Products gallery bound to `dfProductRows`.

For the Business Central developer, [DriverReceiptChecks.postman_collection.json](DriverReceiptChecks.postman_collection.json) compares the published API routes. It contains GET requests only. Use the same tenant, environment, company and mapped driver as Power Apps. Set the collection variables `bcTenantId`, `bcEnvironment`, `bcCompanyId` and `receiptNo` (an assigned receipt, initially DLV0005). Configure collection authorization with that driver's delegated Business Central OAuth connection. Keep tokens local. Run all five requests in order with the [Postman Collection Runner](https://learning.postman.com/docs/collections/running-collections/intro-to-collection-runs/) and continue after failed assertions. The receipt lookup supplies a GUID within the run.

- **01** checks for entity set and navigation declarations in the published metadata. A declaration alone does not verify routing.
- **02** must find exactly one assigned receipt. If it fails, check the company, driver and receipt first. Requests 03 and 04 skip without a resolved GUID.
- **03** checks the expanded receipt. If it succeeds, [configure DriverReceipts](ExpandedReceipt.md) and use file 08. A successful response with an empty products array means that the API returned no lines for that receipt.
- **04** checks the nested products route separately. If only this route works, the connector needs a separate child request before it can populate products.
- **05** checks the standalone filtered request. If it fails while 03 succeeds, use the expanded connector. If 05 succeeds but Connect fails, verify the exact environment, company and identity in the Power Apps connection and test with a fresh connection before using file 10. A 401 or 403 requires checking authentication or permissions.

Share only the HTTP status, error code and product count for diagnosis. Keep receipt data and access tokens private.

## Add Products to an existing screen

Keep the app, Screen1, dfReceipt and both existing Business Central tables. Save a copy of Studio edits before upgrading. Select one formula based on the connection.

| Data available | Formula for dfList → dfOpen → OnSelect |
| --- | --- |
| Updated DriverReceipts connector | [08-dfOpen.Expanded.OnSelect.fx](08-dfOpen.Expanded.OnSelect.fx) reads products and state mileage in the same receipt request. See [connector setup](ExpandedReceipt.md). |
| Power Apps successfully connects to products under transport/driver/v1.0 | Use the same environment, company and driver connection. Use [10-dfOpen.ProductTable.OnSelect.fx](10-dfOpen.ProductTable.OnSelect.fx) for real products with manual state entry. Check its quoted table name against Data. |
| Only driverLoads and deliveryForms, with no expanded action | [06-dfOpen.OnSelect.fx](06-dfOpen.OnSelect.fx) keeps the form usable and reports product details as unavailable. It cannot retrieve the lines. Choose one of the options above for live products. |

1. Replace the entire **dfOpen → OnSelect** formula with the chosen file. Paste plain text without an initial equals sign. For file 08 set the environment and company GUID in the first two lines.
2. If the Products section is missing, select **Screen1 → dfReceipt → dfReceiptScroll** in Tree view. Paste [09-dfSectionProducts.yaml](09-dfSectionProducts.yaml) once as a child. Place **dfSectionProducts** between **dfSectionDelivery** and **dfSectionReview** in the scroll container.
3. Start from **My loads** in preview and reopen a receipt. Check the product count, product numbers, quantities and units against the same receipt in Business Central. No OnStart change is needed.

## Connect in Power Apps Studio

The full [02-DeliveryForm.yaml](02-DeliveryForm.yaml) and [05-dfList.yaml](05-dfList.yaml) include file 06. They work without the custom connector. Skip file 09 when using the full screen.

1. Sign in to [Power Apps](https://make.powerapps.com/) with the organization account and select the intended Power Platform environment. Create a blank Canvas App. For an existing app, make a copy and remove only the previous `dfReceipt` container and any unused starter layout from the target screen.
2. In **Data → Add data → Dynamics 365 Business Central**, sign in with the individual account mapped to the test driver. Choose the Business Central environment and company that contain the assigned load. Choose **transport/driver/v1.0**. Add both tables below. See [Microsoft's connection guide](https://learn.microsoft.com/en-us/dynamics365/business-central/across-how-use-financials-data-source-powerapps).
3. Verify both table names under Data. The screen uses `driverLoads (transport/driver/v1.0)` and `deliveryForms (transport/driver/v1.0)`. If Studio assigned a different name, choose that source from formula autocomplete and update its references throughout the YAML. Keep single quotes around names that include spaces or slashes.
4. Paste [01-App.OnStart.fx](01-App.OnStart.fx) into **App → OnStart** without adding an equals sign. This formula uses US separators. It creates the local draft collection and removes the starter row, so it works on a blank screen. If Studio flags `colDfDrafts` as unrecognized, check that the `ClearCollect` line appears immediately before `Clear`. Running OnStart discards all session drafts.
5. Copy all of [02-DeliveryForm.yaml](02-DeliveryForm.yaml) as plain text. Select the blank **Screen1** in Tree view and paste on the canvas with **Ctrl+V**. Use a single copy of `dfReceipt`.
6. Choose **App → … → Run OnStart**. Review App Checker. If Studio offsets the pasted container, set its X and Y to 0, Width to `Parent.Width` and Height to `Parent.Height`. Preview before sharing. The optional paste test is unnecessary for this setup.

These are Studio clipboard files. The ZIP, if supplied, is a source bundle and cannot be imported as a Canvas App package. The connector sign-in and source selection happen in the organization account. No credentials, access tokens or company IDs are embedded.

## If Studio says there is no data in your app

Keep the pasted screen. Select **Add data** from the top toolbar and follow steps 2 and 3. A signed-in Power Apps account and a pasted screen do not add tables. Confirm both appear under **Data** and choose the appropriate product connection above.

If an earlier OnStart formula shows an invalid argument under `Refresh([@driverLoads])`, replace it with the current startup file. It initializes local state and fills `colDfLoads`, which `dfLoadList` shows. The screen's Refresh button still requires the connected table. Once the connections are present, run OnStart and check App Checker. An empty list of assignments after a successful query is different from an empty Data pane.

## When My loads works but View load shows a Refresh error

The first gallery reads only the loads source. The **View load** button also refreshes delivery forms. Check **dfLoadOpen → OnSelect** for both references. Use the source names visible in the Data pane. For the current connector they look like this.

```powerfx
Refresh('driverLoads (transport/driver/v1.0)')
```

```powerfx
Refresh('deliveryForms (transport/driver/v1.0)')
```

These are individual calls within a longer formula. Keep the selection and assignment checks in place. To update the whole screen, back up any edits, delete only the old `dfReceipt` container, select the empty screen and paste the current YAML once. Keep the data sources and use the startup formula from the same version. Test **View load** and open one receipt to verify the saved mileage total.

## If Delivery forms shows Assigned or a date instead of a customer

Check **dfList → Items**. This is the gallery for delivery forms. **dfLoadList** is the separate loads gallery. Its Items must stay `colDfLoads`, which is filled from `driverLoads`. Confirm that both named tables appear under Data, then set the Items formula for **dfList** to `colDfForms`. **View load** fills this collection before the list opens, so tap it again afterwards.

The rows should display a receipt number, a customer or destination, and the receipt status. If the controls or button were remapped, save a copy of the app, delete only **dfList** inside **dfReceipt**, select **dfReceipt** and paste [05-dfList.yaml](05-dfList.yaml) once as a child. This restores the list and its Open button together. Keep **dfLoadList** and the rest of the screen. Skip this replacement if you already installed the latest complete screen.

## Repair just the Open button

1. Confirm **dfList → Items** uses the delivery forms formula above. Expand **dfList** and select its child **dfOpen**. The button needs a delivery form as its current row.
2. Choose **OnSelect** and use the formula matching your connection in the table above. The default screen uses file 06. Only file 08 requires connector configuration.
3. If Studio underlines a quoted table name, check it against **Data**. If it underlines a field on `ThisItem`, verify **dfList → Items** and the button location first. A missing table or field can cause errors in later formulas.
4. Preview from **My loads**, select **View load**, then open a receipt. A load with no matching receipts should show the empty list message.

If only **dfDraft → OnSelect** needs updating, use [04-dfDraft.OnSelect.fx](04-dfDraft.OnSelect.fx). Resolve any errors on **dfOpen → OnSelect** first. This button captures the selected delivery GUID used to save drafts.

## Before testing

- The organization needs the driver API group installed in the target company. The project targets TransportManagement 1.0.0.11. If the category is unavailable, verify the installed extension, environment, company and connection identity. Use the actual driver API group, not the earlier management API.
- The merged driver-form branch contains conflicting AL declarations for table 50700 and page 50703. Use an already deployed compatible driver API build or resolve those conflicts before deploying this branch. The screen changes do not alter AL.
- Map an active Truck Driver to the user's own Business Central account. Have dispatch assign an active load. Verify using the minimum access required by the organization. Avoid using a shared administrator connection.
- For the first check, a temporary gallery can use `'driverLoads (transport/driver/v1.0)'` for **Items** and `ThisItem.loadFormId` for an inner label's **Text**. An empty result can mean there are no active assigned loads. A connector error needs investigation.

## Acceptance checks

| Test | Expected result |
| --- | --- |
| Open My loads and choose Refresh | Only the signed-in driver's active loads appear. No sample assignments are created. |
| Select View load | Delivery forms show receipt numbers, customer names and the stored status. |
| Open a receipt | All seven sections expand. Products appears between Delivery and Review. Compare the saved state total, pickup, scale and delivery information against Business Central. |
| With a product source, open a receipt with three lines, then one with none | Rows sort by line number. Both quantities use the API unit. A zero displays as zero. The empty receipt shows a message and no stale rows. |
| With a product source, open a receipt with repeated product numbers | Distinct lines remain visible. Collapse and reopen Products without changing other inputs. |
| Edit an open receipt, collapse a section and save a draft | Resume restores the edited values in this session. Another receipt retains its own values. Business Central stays unchanged. |
| Check entries | The form identifies local input errors. A successful check does not submit or complete the delivery. |
| Open completed, cancelled or uninitialized work | Read-only controls. Dispatch can initialize eligible pending receipts in Business Central. |
| Close and reopen the app | The app reads Business Central again. No session edits survive. |
| Test with two drivers and a reassignment | Each driver sees only their active loads. A removed assignment cannot open an old local draft. |
| Test realistic data volumes | Verify all assigned forms arrive. Check delegation warnings and compare counts with the service. |

See [field mapping and limitations](03-FieldMapping.md) for the actual queries and data conversions.
