# Delivery Forms connection and sandbox checks

The [API page](APIs/MyDeliveryForms.Api.al) exposes the receipt header for the signed-in driver's assignments. It supports list and single-record reads. There is no write or submission endpoint. The API returns stored mileage totals without computing them. It does not include per-state mileage rows or office fields.

## Publish and configure

1. On the Business Central development PC, copy the entire `src/DeliveryForms` folder into this extension. Download symbols, build the extension and publish to the sandbox. Check the configured environment and company before assigning access.
2. Give a trusted administrator with existing access to the BC Users page the `DELIVERY MAP ADMIN` permission set in the target company. Keep it separate from driver permissions. Anyone who can edit mappings can change whose receipts an account sees.
3. Open **Delivery Driver Access** through Tell Me. Use the User Security ID lookup to choose the driver's BC account. Enter the Truck Driver ID that appears on the forms and enable the row. Each company has its own one-to-one mapping. Keep driver IDs unique over time to avoid exposing historical receipts to a new driver.
4. Grant the driver `DELIVERY DRIVER` in that company, in addition to normal Business Central sign-in and connector access. This role grants indirect table reads through the API. Check that other roles do not grant unrelated access to all receipts.
5. Use the driver's own Business Central connection for each test. An unconfigured or disabled user should be denied. A mapped user with no assigned records should see an empty list. This release does not insert test data.

## Canvas app

Open the new app in Power Apps Studio. Select **Data → Add data → Dynamics 365 Business Central**. Sign in, choose **sandbox**, the company, the custom API category for `transport/management/v1.0` and **My Delivery Forms** (`myDeliveryForms`). If you use the built-in connector you can select the company by name.

Set a gallery's Items to the data source name shown in Studio, for example `myDeliveryForms`. For its title use `ThisItem.deliveryFormId` and for the subtitle use `ThisItem.customer`. If Studio uses display names, select the equivalent fields in the formula editor. Set a display form's Item to `Gallery1.Selected` when the gallery is named Gallery1. No driver ID filter is needed in the app.

## Direct HTTP checks

Use a delegated Business Central access token for the account under test. Never store it in source control. Replace the placeholders with GUIDs without braces. Use the company ID from the selected company and the form's returned `id` for the detail route. The human-readable `deliveryFormId` is a separate value.

```http
GET https://api.businesscentral.dynamics.com/v2.0/sandbox/api/transport/management/v1.0/companies({companyId})/myDeliveryForms
GET https://api.businesscentral.dynamics.com/v2.0/sandbox/api/transport/management/v1.0/companies({companyId})/myDeliveryForms({id})
```

## Acceptance checks before sharing

Use two non-admin users, A and B, with distinct enabled mappings and at least one sandbox receipt each. A fixture must supply a unique Delivery Form ID, a distinct nonzero Sales Order SystemId, a Load Form ID and the corresponding Truck Driver ID. The user mapping does not create a receipt.

| Check | Expected result |
| --- | --- |
| List as A and then as B | Each list shows only that driver's forms. |
| Read A's form by its returned id as A | Same form and fields as in the list. |
| Read B's form by id as A | No record returned. A denial or not-found response is acceptable. |
| List as A with a filter for B's truckDriverId | No records for B, including when using a count query. |
| Disable A's mapping and refresh the connection | No new reads for A. |
| Try to edit the mapping as a driver | No setup access. |
| Send POST, PATCH or DELETE on disposable sandbox data as a driver | No write allowed. Verify that the data is unchanged. |
| Inspect the response | No office fields or user security IDs. |

See Microsoft's [Canvas app connection guide](https://learn.microsoft.com/en-us/dynamics365/business-central/across-how-use-financials-data-source-powerapps) and [API URL structure](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/webservices/api-endpoint-structure).
