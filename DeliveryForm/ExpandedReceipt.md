# Connect the receipt in Power Apps

The existing app already has the two galleries and the Products section. Keep them. When setup is complete, the only formula to replace is **dfList → dfOpen → OnSelect**. The default two-table formula in [file 06](06-dfOpen.OnSelect.fx) can stay in place while you configure the connector.

## 1. Import DriverReceipts once

1. In [Power Apps](https://make.powerapps.com/) choose the same Power Platform environment as the Canvas App. Open **Solutions**, select a solution, then **New → Automation → Custom connector → Import an OpenAPI file**. See [Microsoft's import steps](https://learn.microsoft.com/en-us/connectors/custom-connectors/define-openapi-definition).
2. Choose [DriverReceipts.swagger.json](DriverReceipts.swagger.json) and name the connector **DriverReceipts**. Import the file as supplied. If an earlier version exists, update its definition and retain its organization authentication settings. Version 1.1 adds ListCompanies and changes GetDelivery to three arguments.
3. Have the organization's authorized maker configure [delegated Microsoft Entra OAuth](https://learn.microsoft.com/en-us/connectors/custom-connectors/azure-active-directory-authentication) under **Security** with the approved [Business Central app registration](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-develop-connect-apps). Select the organization's tenant, use the Business Central resource URL `https://api.businesscentral.dynamics.com` and register the generated redirect URI in Entra. Enter credentials only in the approved configuration interface. Each driver signs in with their own mapped account.
4. Save the connector and create a test connection with the same driver identity used by the app. Confirm the **Definition** tab shows two GET operations, **ListCompanies** and **GetDelivery**. No requests write to Business Central.

## 2. Find the company ID

In the connector's **Test** tab choose **ListCompanies**. Enter the Business Central environment name used by driverLoads. The project launch configuration suggests `sandbox`. Confirm it against the existing connection, since a Power Platform environment name can be different. Run the test. In the response's `value` array find the company used by both existing tables and copy that company's `id` without braces. Do not select the first company by default.

This calls [GET companies](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/api-reference/v2.0/api/dynamics_company_get) during setup only. The [environment-based URL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/webservices/api-endpoint-structure) uses the delegated tenant. You do not need the developer's Postman base URL.

## 3. Check an assigned receipt

Test **GetDelivery** with the same environment name, the company ID and the selected delivery's `id` GUID. To find that GUID with the existing app, open the receipt and use `Text(dfSelectedDeliveryId)` on a temporary label. Remove that label after testing. A printed number such as DLV0005 identifies the receipt to a person and does not go into the URL path.

```http
GET https://api.businesscentral.dynamics.com/v2.0/{environmentName}/api/transport/driver/v1.0/companies({companyId})/deliveryForms({deliveryId})?$expand=products,stateMiles
```

The [internal query parameter](https://learn.microsoft.com/en-us/connectors/custom-connectors/openapi-extensions) supplies the expansion automatically. Expect one receipt object containing `products` and `stateMiles` arrays. Verify the product count against the receipt. Check the total of the returned state rows against `stateMilesTotal`. An empty array is valid when the receipt has no corresponding lines. If an array is missing, inspect the outgoing request and deployed API response before going live.

## 4. Update the existing Canvas App

1. In Studio use **Data → Add data** to add **DriverReceipts**. Refresh its definition if upgrading. Keep the original driverLoads and deliveryForms tables. Neither the standard items catalog nor a separate products or stateMiles table is needed.
2. Select **dfList → dfOpen → OnSelect**. Paste [08-dfOpen.Expanded.OnSelect.fx](08-dfOpen.Expanded.OnSelect.fx) as plain text. At the top of that formula, set `dfBcEnvironment` to the verified environment and put the company GUID between the empty quotes in `Set(dfBcCompanyId, "")`. These are the only two setup values. The button checks the configuration before querying a receipt. The default full screen deliberately keeps file 06. Apply file 08 separately after connector setup. File 08 reads the header from deliveryForms and checks the expanded record against it before showing products or state rows.
3. Preview from **My loads** and reopen the receipt. Check Products and Miles by State. No OnStart change or screen replacement is needed for the existing app. Avoid running OnStart while you have session drafts.
4. Verify another receipt with no rows does not inherit the first one's lines. Wrong parent IDs, inconsistent state totals and more than four states must prevent opening an incomplete receipt. Matching local drafts take precedence for editable fields. Product lines stay read-only and reload on every open.

If Studio does not recognize GetDelivery or expects one argument, check the connection name and refresh the connector schema. Version 1.1 expects the environment, company GUID and delivery GUID. If setup is pending, use [file 06](06-dfOpen.OnSelect.fx) to open receipts with manual state entry and no product lines.
