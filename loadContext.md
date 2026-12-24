# **Transport Management System – Load Form Technical Solution**

This technical design is based on all the business requirements we have agreed upon. It will serve as the implementation blueprint for the next phase of our existing TransportManagement extension.

The design continues to use:

- Microsoft Dynamics 365 Business Central as the backend and database.
- AL for backend development.
- Power Apps for the driver's application.
- Microsoft Entra ID for authentication.
- Standard Business Central Sales Orders.
- The existing TransportManagement extension, with separate folders for each new module.

**No implementation code is included at this stage.**

# **1. System architecture**

**Business Central — Administrator**

Manage drivers, transport requests, loads and sales orders

### **TransportManagement Extension**

Truck Driver Management

Transport Requests

Load Form Management

Sales Order Integration

Scale Ticket Management

Delivery Form Management

**Central Business Logic**

Validation · Transactions · Record locking · Access control

**Standard BC Tables**

Customers, Items, Sales Header, Sales Line

**Custom Tables**

Drivers, Requests, Loads, Scale Tickets, Delivery Forms

**Secured Business Central APIs**

Microsoft Entra ID authentication and driver-level authorisation

**Power Apps — Truck Driver**

My Loads · Sales Orders · Scale Tickets · Delivery Forms

# **2. Complete database design**

## **2.1 Database relationship diagram**

PK = Primary Key · FK = Logical foreign key · N = Multiple records

### **Database summary**

| Table                   | Type                     | Action           |
| ----------------------- | ------------------------ | ---------------- |
| Truck Driver            | Custom                   | Create           |
| Transport Load Form     | Custom                   | Create           |
| Transport Request       | Custom, existing         | Modify           |
| Sales Header (36)       | Standard BC              | Extend           |
| Sales Line (37)         | Standard BC              | Reuse            |
| Scale Ticket            | Custom                   | Create           |
| Delivery Form           | Custom                   | Create           |
| Load Assignment History | Custom                   | Create           |
| Transport Setup         | Custom or existing setup | Create or extend |

We do not need a separate quantity allocation or Load Line table because every Transport Request belongs entirely to one Load Form at a time.

## **2.2 Truck Driver table**

Proposed table ID: `50300`

| Field ID | Field                   | Data type |
| -------- | ----------------------- | --------- |
| 1        | Driver ID               | Code[20]  |
| 2        | First Name              | Text[100] |
| 3        | Last Name               | Text[100] |
| 4        | Driver Type             | Enum      |
| 5        | Rate Per Mile           | Decimal   |
| 6        | Additional Percentage   | Decimal   |
| 7        | Microsoft Entra User ID | GUID      |
| 8        | Email                   | Text[250] |
| 9        | Phone No.               | Text[50]  |
| 10       | Active                  | Boolean   |
| 11       | BC User Security ID     | GUID      |

### **Keys**

- Primary key: Driver ID.
- Secondary key: BC User Security ID.
- Secondary key: Driver Type + Active.
- Built-in SystemId: API record identifier.

### **Validations**

- Driver ID automatically generated, e.g. `DRV-00001`.
- Driver Type must be Contractor, Driver or Trucker.
- Rate Per Mile cannot be negative.
- Additional Percentage must be between 0 and 100.
- A Microsoft account cannot be assigned to multiple active driver records in the same company.
- Inactive drivers are unavailable for new load assignments.
- Drivers with historical records cannot be deleted.

The BC User Security ID is proposed as an additional field to reliably connect the authenticated Business Central user with the Truck Driver record.

## **2.3 Transport Load Form table**

Proposed table ID: `50400`

| Field ID | Field                   | Data type |
| -------- | ----------------------- | --------- |
| 1        | Load Form ID            | Code[20]  |
| 2        | Truck Driver ID         | Code[20]  |
| 3        | Truck No.               | Text[50]  |
| 4        | Load Date               | Date      |
| 5        | Status                  | Enum      |
| 6        | Processing Started At   | DateTime  |
| 7        | Processing Started By   | GUID      |
| 8        | Completed At            | DateTime  |
| 9        | Cancellation Reason     | Text[250] |
| 10       | Cancelled At            | DateTime  |
| 11       | Cancelled By            | GUID      |
| 12       | First Form Completed At | DateTime  |

### **Keys**

- Primary key: Load Form ID.
- Secondary key: Truck Driver ID + Status.
- Secondary key: Load Date + Status.

### **Validations**

- Truck Driver is mandatory.
- Truck No. is mandatory.
- At least one Transport Request is mandatory.
- Driver must be active.
- Load Form ID is automatically generated, e.g. `LF-00001`.
- Cancelled or completed loads cannot be modified through ordinary editing.

The Processing Started At and First Form Completed At values will preserve the relevant editing restrictions even if other unprocessed requests are subsequently removed.

## **2.4 Existing Transport Request table**

Existing table ID: `50200`

Add the following fields:

| Proposed field ID | Field        | Data type |
| ----------------- | ------------ | --------- |
| 35                | Load Form ID | Code[20]  |
| 36                | Assigned At  | DateTime  |

The field IDs must be checked against the latest deployed table before implementation.

### **Business rules**

- Empty Load Form ID means the request is unassigned.
- Populated Load Form ID means the request is assigned and read-only.
- Load Form ID can only be updated by the controlled load management process.
- Existing Sales Order No. remains completely unchanged.
- Add a secondary key on Load Form ID for efficient retrieval.

Because we own the existing Transport Request table, we can extend its definition directly without introducing an unnecessary table extension.

## **2.5 Standard Sales Header extension**

Standard table ID: `36`

Proposed table extension ID: `50500`

| Proposed field ID | Field                | Data type |
| ----------------- | -------------------- | --------- |
| 50500             | Load Form ID         | Code[20]  |
| 50501             | Transport Request ID | Integer   |

### **Additional requirements**

- Both fields are populated automatically.
- Both are read-only to ordinary users.
- Add appropriate lookup and navigation functionality.
- Protect fields originating from the Transport Request.
- Apply transport-specific restrictions only to generated transport Sales Orders.
- Existing ordinary Sales Orders remain unaffected.

The standard Sales Order number series will generate order numbers. We will not introduce a separate numbering process for transportation Sales Orders.

## **2.6 Scale Ticket table**

Proposed table ID: `50600`

| Field ID | Field                | Data type |
| -------- | -------------------- | --------- |
| 1        | Scale Ticket ID      | Code[20]  |
| 2        | Sales Order No.      | Code[20]  |
| 3        | Load Form ID         | Code[20]  |
| 4        | Status               | Enum      |
| 5        | Started At           | DateTime  |
| 6        | Started By           | GUID      |
| 7        | Completed At         | DateTime  |
| 8        | Completed By         | GUID      |
| 9        | Sales Order SystemId | GUID      |
| 10       | Cancelled At         | DateTime  |

### **Keys**

- Primary key: Scale Ticket ID.
- Unique secondary key: Sales Order SystemId.
- Secondary key: Load Form ID + Status.

Scale Ticket IDs will follow a formatted sequence, e.g. `ST-00001`.

The actual scale measurement and ticket information fields will be added after gathering the detailed Scale Ticket requirements.

## **2.7 Delivery Form table**

Proposed table ID: `50700`

| Field ID | Field                | Data type |
| -------- | -------------------- | --------- |
| 1        | Delivery Form ID     | Code[20]  |
| 2        | Sales Order No.      | Code[20]  |
| 3        | Load Form ID         | Code[20]  |
| 4        | Status               | Enum      |
| 5        | Started At           | DateTime  |
| 6        | Started By           | GUID      |
| 7        | Completed At         | DateTime  |
| 8        | Completed By         | GUID      |
| 9        | Sales Order SystemId | GUID      |
| 10       | Cancelled At         | DateTime  |

### **Keys**

- Primary key: Delivery Form ID.
- Unique secondary key: Sales Order SystemId.
- Secondary key: Load Form ID + Status.

Delivery Form IDs will follow a formatted sequence, e.g. `DF-00001`.

Keeping both the Sales Order No. and its SystemId will provide human-readable references and reliable technical identification. Business Central's built-in SystemId is a unique, immutable record identifier.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



## **2.8 Load Assignment History table**

Proposed table ID: `50401`

| Field ID | Field                | Data type              |
| -------- | -------------------- | ---------------------- |
| 1        | Entry No.            | Integer, AutoIncrement |
| 2        | Load Form ID         | Code[20]               |
| 3        | Transport Request ID | Integer                |
| 4        | Sales Order No.      | Code[20]               |
| 5        | Sales Order SystemId | GUID                   |
| 6        | Scale Ticket ID      | Code[20]               |
| 7        | Delivery Form ID     | Code[20]               |
| 8        | Assignment Status    | Enum                   |
| 9        | Assigned At          | DateTime               |
| 10       | Assigned By          | GUID                   |
| 11       | Released At          | DateTime               |
| 12       | Released By          | GUID                   |
| 13       | Release Reason       | Text[250]              |

Assignment statuses:

- Assigned
- Removed
- Cancelled

This table preserves previous assignments even after the current Load Form ID is cleared from the Transport Request.

## **2.9 Transport Setup**

A central setup record will hold the number series used by the extension.

| Configuration      | Example format |
| ------------------ | -------------- |
| Truck Driver Nos.  | DRV-00001      |
| Load Form Nos.     | LF-00001       |
| Scale Ticket Nos.  | ST-00001       |
| Delivery Form Nos. | DF-00001       |

I recommend formatted Business Central number series rather than manually calculating the next available number.

# **3. Proposed AL object allocation**

We will continue using the same extension and preserve the existing object IDs.

| Module                  | Proposed range         |
| ----------------------- | ---------------------- |
| Transport Requests      | 50200–50299 (existing) |
| Truck Drivers           | 50300–50399            |
| Load Forms              | 50400–50499            |
| Sales Order Integration | 50500–50599            |
| Scale Tickets           | 50600–50699            |
| Delivery Forms          | 50700–50799            |
| Pickup Locations        | 50800–50899 (existing) |

These ranges are provisional. We must inspect `app.json` and the complete existing AL object inventory to ensure that the selected IDs are permitted and unused.

## **Proposed object listing**

| Object ID | Type            | Name                        |
| --------- | --------------- | --------------------------- |
| 50300     | Table           | Transport Truck Driver      |
| 50301     | Page            | Truck Driver List           |
| 50302     | Page            | Truck Driver Card           |
| 50303     | API Page        | Truck Driver API            |
| 50304     | Enum            | Transport Driver Type       |
| 50305     | Permission Set  | TRUCK DRIVER ADMIN          |
| 50400     | Table           | Transport Load Form         |
| 50401     | Table           | Load Assignment History     |
| 50402     | Page            | Transport Load List         |
| 50403     | Page            | Transport Load Card         |
| 50404     | Page            | Create Load Form            |
| 50405     | Page            | Load Request Subpage        |
| 50406     | Codeunit        | Load Form Management        |
| 50407     | Enum            | Transport Load Status       |
| 50408     | API Page        | Load Form API               |
| 50409     | Permission Set  | LOAD FORM ADMIN             |
| 50410     | Table           | Load Creation Buffer        |
| 50411     | Table           | Load Request Buffer         |
| 50412     | Page            | Load Request Buffer Subpage |
| 50413     | Page            | Select Transport Requests   |
| 50414     | Enum            | Load Assignment Status      |
| 50415     | Page            | Load Assignment History     |
| 50500     | Table Extension | Transport Sales Header      |
| 50501     | Page Extension  | Transport Sales Order       |
| 50502     | Codeunit        | Transport Sales Order Mgt.  |
| 50503     | API Page        | Transport Sales Order API   |
| 50504     | Codeunit        | Transport Sales Validation  |
| 50600     | Table           | Transport Scale Ticket      |
| 50601     | Page            | Scale Ticket Subpage        |
| 50602     | Page            | Scale Ticket Card           |
| 50603     | API Page        | Scale Ticket API            |
| 50604     | Codeunit        | Scale Ticket Management     |
| 50700     | Table           | Transport Delivery Form     |
| 50701     | Page            | Delivery Form Subpage       |
| 50702     | Page            | Delivery Form Card          |
| 50703     | API Page        | Delivery Form API           |
| 50704     | Codeunit        | Delivery Form Management    |

Common objects for Transport Setup, shared form statuses, driver security and additional permission sets will be allocated after checking the existing Common module.

# **4. Proposed AL project structure**

**TransportManagement/**

**src/**

Common

Extend

TransportRequests

Extend

PickupLocations

Existing

CustomersManagement

Existing

TruckDrivers

New

LoadForms

New

SalesOrderIntegration

New

ScaleTickets

New

DeliveryForms

New

app.json

README.md

Each module will contain the relevant folders:

- Tables
- Pages
- APIs
- Codeunits
- Enums
- Permissions
- TableExtensions
- PageExtensions

We will only create folders where required.

# **5. Business Central pages and navigation**

## **5.1 Proposed navigation menu**

## **Transport Management**

Transport Requests

Truck Drivers

Load Forms

Sales Orders

Pickup Locations

Transport Setup

## **5.2 Page requirements**

| Page                        | Functionality                                                  |
| --------------------------- | -------------------------------------------------------------- |
| Transport Request List      | Select unassigned requests and generate loads                  |
| Transport Request Card      | View or edit depending on assignment                           |
| Truck Driver List           | View, search and manage drivers                                |
| Truck Driver Card           | Create, update and map Microsoft accounts                      |
| Create Load Form            | Review selected requests, select driver and enter truck number |
| Load Form List              | View and filter created loads                                  |
| Load Form Card              | Manage existing load and related records                       |
| Transport Request Selection | Select additional unassigned requests                          |
| Standard Sales Order        | Display transportation information and both forms              |
| Scale Ticket Card           | View detailed Scale Ticket                                     |
| Delivery Form Card          | View detailed Delivery Form                                    |
| Load Assignment History     | Review previous request assignments                            |

## **5.3 Load Form Card — proposed layout**

## **Load Form – LF-00001**

Assigned

Add Requests

Remove Requests

Change Driver

Change Truck

Cancel Load

**General Information**

Load Form ID

LF-00001

Load Date

21/12/2026

Truck Driver

John Smith

Truck No.

TX-1234

Requests

# **3**

Scale Tickets completed

# **0/3**

Deliveries completed

# **0/3**

**Associated Records**

| **Request** | **Sales Order** | **Scale Ticket** | **Delivery Form** |
| ----------- | --------------- | ---------------- | ----------------- |
| TR-101      | SO-00001        | Pending          | Pending           |
| TR-102      | SO-00002        | Pending          | Pending           |
| TR-103      | SO-00003        | Pending          | Pending           |

The associated records section will provide navigation directly to the relevant Transport Request, Sales Order, Scale Ticket and Delivery Form.

# **6. Load Form generation — technical workflow**

## **6.1 Before saving**

The existing Generate Load Form action will perform the following:

1. Retrieve the selected Transport Requests.
2. Validate that at least one request is selected.
3. Validate that all selected requests are currently unassigned.
4. Copy the selected request information into a temporary buffer.
5. Open the Create Load Form page.
6. Allow the user to select the driver and enter the truck number.

The temporary buffers are essential because we do not want Business Central's ordinary record editing behaviour to create a permanent Load Form prematurely. AL supports temporary tables that hold records in memory instead of persisting them to the database.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



## **6.2 When the user saves**

**User clicks Save Load Form**

Validate driver, truck number and selected requests

**Single database transaction**

1. Lock and revalidate selected Transport Requests.
2. Generate Load Form ID and create the Load Form.
3. Assign Transport Requests to the Load Form.
4. Create a standard Sales Order for each request.
5. Create the associated Scale Ticket and Delivery Form.
6. Record assignment history.
7. Commit only after every operation succeeds.

**Success**

Open the created Load Form

**Failure**

Roll back all business records and show the error

## **6.3 Concurrency protection**

Consider two administrators selecting the same Transport Request at the same time.

| Administrator A               | Administrator B             |
| ----------------------------- | --------------------------- |
| Selects TR-101                | Selects TR-101              |
| Opens Create Load Form        | Opens Create Load Form      |
| Saves Load Form               | Attempts to save afterwards |
| Request successfully assigned | Operation rejected          |

Backend revalidation and record locking must prevent both administrators from successfully assigning the same request. Business Central provides locking mechanisms for protecting read-before-write operations from conflicting transactions.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



The same protection must apply when adding requests, cancelling loads or submitting driver forms.

# **7. Standard Sales Order generation**

## **7.1 Sales Header mapping**

| Transport Request field | Sales Header field               |
| ----------------------- | -------------------------------- |
| Customer No.            | Sell-to Customer No.             |
| Bill-to Customer No.    | Bill-to Customer No.             |
| Ship-to Code            | Ship-to Code                     |
| PO No.                  | External Document No. (proposed) |
| Date Ordered            | Order Date                       |
| Requested Delivery Date | Requested Delivery Date          |
| Delivery Address        | Ship-to Address                  |
| City                    | Ship-to City                     |
| State                   | Ship-to County/State             |
| Contact                 | Ship-to Contact                  |
| Request ID              | Transport Request ID (custom)    |
| Load Form ID            | Load Form ID (custom)            |

## **7.2 Sales Line mapping**

| Transport Request field | Sales Line field                            |
| ----------------------- | ------------------------------------------- |
| Product No.             | Item No.                                    |
| Product                 | Description, using standard item validation |
| Quantity                | Quantity                                    |
| UOM                     | Unit of Measure Code                        |
| Requested Delivery Date | Requested Delivery Date, if applicable      |

Each Transport Request will create one Sales Header with its corresponding product Sales Line.

If a load contains five Transport Requests, it will contain five independent standard Sales Orders.

Sales prices, currency, taxes, posting groups, dimensions and discounts should follow standard Business Central validation and configuration. We will not calculate these independently in our extension.

### **Important implementation dependency**

Before developing automatic Sales Order creation, we must verify:

- All relevant Transport Requests contain valid Customer No. values.
- Product No. is deployed and correctly populated.
- Product-specific UOM codes are valid.
- Bill-to Customer and Ship-to Code mappings are correct.
- Required Sales Order number series and posting configuration exist.

If a selected request is missing the required master-data references, generating the complete load must fail with a clear message.

## **7.3 Sales Order posting**

Our Load Form process will only create open, unposted Sales Orders.

It will not:

- Automatically post shipments.
- Automatically post invoices.
- Automatically create financial transactions.
- Automatically adjust sales quantities using scale ticket measurements.

Those operations are separate processes and are outside the agreed scope for now.

We also need to preserve transportation references when the standard Sales Order is posted. This may require extending the posted Sales Shipment and Sales Invoice records or maintaining the relationship through a separate history mechanism.

# **8. Central backend services**

Rather than implementing business rules separately in every page or API, we will create central management codeunits.

| Codeunit                         | Responsibility                                        |
| -------------------------------- | ----------------------------------------------------- |
| Load Form Management             | Create, update, cancel and manage loads               |
| Transport Sales Order Management | Generate and safely remove eligible orders            |
| Transport Sales Validation       | Protect generated Sales Order fields and lines        |
| Scale Ticket Management          | Create, start, update and complete scale tickets      |
| Delivery Form Management         | Create, start, update and complete delivery forms     |
| Transport Driver Security        | Resolve authenticated user and validate driver access |

## **Load Form Management operations**

| Operation        | Responsibility                                           |
| ---------------- | -------------------------------------------------------- |
| Create Load Form | Create load and all related records                      |
| Add Requests     | Assign new requests and generate related records         |
| Remove Request   | Validate process status and release an eligible request  |
| Change Driver    | Validate editing restrictions and update assignment      |
| Change Truck No. | Validate editing restrictions and update truck reference |
| Cancel Load      | Validate and safely release every eligible request       |
| Start Processing | Permanently record the first processing activity         |
| Refresh Status   | Calculate the load status from related forms             |

All Business Central pages and APIs must call these same services.

This avoids inconsistent business behaviour between Business Central and Power Apps.

# **9. API design**

We will retain the existing custom API configuration.

| Property          | Value        |
| ----------------- | ------------ |
| API Publisher     | transport    |
| API Group         | management   |
| API Version       | v1.0         |
| Environment       | Sandbox      |
| Company           | Logistics TX |
| Record identifier | SystemId     |

The custom API base URL will remain:

`https://api.businesscentral.dynamics.com/v2.0/{{tenantId}}/Sandbox/api/transport/management/v1.0/companies({{companyId}})`

Using SystemId as the OData key also follows Microsoft's recommended custom API design approach.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



## **9.1 Proposed API endpoints**

| Endpoint                 | Method | Purpose                                            |
| ------------------------ | ------ | -------------------------------------------------- |
| `/truckDrivers`          | GET    | Retrieve truck drivers for administrators          |
| `/truckDrivers`          | POST   | Create truck driver                                |
| `/truckDrivers({id})`    | PATCH  | Update truck driver                                |
| `/loadForms`             | GET    | Retrieve loads for administrators                  |
| `/loadForms({id})`       | GET    | Retrieve load details                              |
| `/myLoads`               | GET    | Retrieve authenticated driver's assigned loads     |
| `/myLoadRequests`        | GET    | Retrieve requests for authenticated driver's loads |
| `/mySalesOrders`         | GET    | Retrieve the driver's associated orders            |
| `/myScaleTickets`        | GET    | Retrieve the driver's scale tickets                |
| `/myScaleTickets({id})`  | PATCH  | Update permitted scale ticket fields               |
| `/myDeliveryForms`       | GET    | Retrieve the driver's delivery forms               |
| `/myDeliveryForms({id})` | PATCH  | Update permitted delivery fields                   |

The existing `/transportRequests` endpoint will also be updated to expose the Load Form reference and enforce assignment-based editing restrictions.

## **9.2 Controlled business operations**

Some operations should not be implemented as unrestricted record updates.

| Operation                | Authorised role |
| ------------------------ | --------------- |
| Generate Load Form       | Administrator   |
| Add Transport Requests   | Administrator   |
| Remove Transport Request | Administrator   |
| Change Truck Driver      | Administrator   |
| Change Truck No.         | Administrator   |
| Cancel Load Form         | Administrator   |
| Start Scale Ticket       | Assigned driver |
| Complete Scale Ticket    | Assigned driver |
| Start Delivery Form      | Assigned driver |
| Complete Delivery Form   | Assigned driver |

For the first implementation, administrator actions will be available through Business Central pages. Driver operations can be exposed through controlled API actions.

The exact action URLs will be confirmed during development from the published API metadata and connector compatibility tests.

# **10. Authentication and permissions**

This is one of the most important parts of the driver application.

We will use individual Microsoft accounts so that backend access decisions are based on the authenticated user, not a Driver ID supplied by Power Apps.

Microsoft Business Central supports both delegated user authentication and service-to-service authentication. Delegated authentication uses the authenticated user's assigned permissions, whereas service-to-service uses the application's permissions.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



For the driver application, I recommend delegated user authentication.

**Driver opens Power Apps**

**Microsoft Entra ID**

Individual user authentication

**Business Central API**

Resolve authenticated BC User Security ID

**Truck Driver Mapping**

Identify active Truck Driver record

Access granted

**Own assigned loads**

LF-00001, LF-00004

Access denied

**Other drivers' loads**

LF-00002, LF-00003

## **10.1 Proposed permission sets**

| Permission Set     | Purpose                                        |
| ------------------ | ---------------------------------------------- |
| TRUCK DRIVER ADMIN | Manage drivers and Microsoft account mappings  |
| LOAD FORM ADMIN    | Create and manage Load Forms                   |
| TRANSPORT DRIVER   | Access assigned loads and complete forms       |
| TRANSPORT VIEW     | Read-only access to transportation information |

## **10.2 Role-based access matrix**

| Functionality               | Administrator          | Truck Driver | Read-only user |
| --------------------------- | ---------------------- | ------------ | -------------- |
| Manage truck drivers        | Yes                    | No           | No             |
| View all Load Forms         | Yes                    | No           | Yes            |
| View own assigned loads     | Yes                    | Yes          | Yes            |
| Create Load Forms           | Yes                    | No           | No             |
| Add or remove requests      | Yes\*                  | No           | No             |
| Change driver or truck      | Yes\*                  | No           | No             |
| Cancel Load Form            | Yes\*                  | No           | No             |
| View generated Sales Orders | Yes                    | Own only     | Yes            |
| Complete Scale Tickets      | No\*\*                 | Own only     | No             |
| Complete Delivery Forms     | No\*\*                 | Own only     | No             |
| Post Sales Orders           | Separate BC permission | No           | No             |
| View driver rates           | Yes                    | No           | Restricted     |

\\\* Subject to the agreed processing restrictions.

\\\*\* Administrator overrides are not currently included. We can define them later if required.

## **10.3 Driver security validations**

For every driver API operation, the backend must:

1. Identify the authenticated Business Central user.
2. Find their mapped Truck Driver record.
3. Verify that the driver is active.
4. Find the Load Form associated with the requested record.
5. Verify that the load is assigned to that driver.
6. Validate the current load and form statuses.
7. Allow only the permitted field changes.

A driver must not be able to retrieve another driver's record by manipulating an API URL, changing a GUID or submitting a different Driver ID.

We must not use a shared administrator connection for the driver Power Apps application. The driver's Business Central provisioning, licensing and Power Apps connection behaviour will need to be validated in Sandbox.

# **11. Complete business validation matrix**

| ID    | Validation rule                                                                         |
| ----- | --------------------------------------------------------------------------------------- |
| BR-01 | At least one Transport Request must be selected.                                        |
| BR-02 | Truck Driver is mandatory.                                                              |
| BR-03 | Truck No. is mandatory.                                                                 |
| BR-04 | Selected Truck Driver must be active.                                                   |
| BR-05 | A Transport Request can belong to only one active Load Form.                            |
| BR-06 | Selected requests must not already have a Load Form ID.                                 |
| BR-07 | Any combination of customers, products, pickup locations and destinations is allowed.   |
| BR-08 | Assigned Transport Requests are read-only.                                              |
| BR-09 | Exactly one standard Sales Order must be generated per assigned request.                |
| BR-10 | Exactly one Scale Ticket must be generated per Sales Order.                             |
| BR-11 | Exactly one Delivery Form must be generated per Sales Order.                            |
| BR-12 | Every related record must reference the correct Load Form ID.                           |
| BR-13 | Generated Sales Orders must initially be open and unposted.                             |
| BR-14 | Fields copied from Transport Requests must not be edited independently on Sales Orders. |
| BR-15 | No new requests can be added after driver processing starts.                            |
| BR-16 | A processed request cannot be removed.                                                  |
| BR-17 | An unprocessed request can be removed, subject to Sales Order validation.               |
| BR-18 | Driver and Truck No. cannot be changed once any related form has been completed.        |
| BR-19 | Entire load cancellation is prohibited once any related form has been completed.        |
| BR-20 | Successfully released requests become editable and available again.                     |
| BR-21 | Drivers can access only their assigned records.                                         |
| BR-22 | Driver Additional Percentage must remain between 0 and 100.                             |
| BR-23 | Failed load creation must not leave partially created business records.                 |
| BR-24 | Historical load assignments and cancellations must be retained.                         |
| BR-25 | Existing non-transport Sales Orders must remain unaffected.                             |
| BR-26 | Load, request and Sales Order references cannot be manually reassigned.                 |

# **12. Transaction management and data integrity**

The following operations should be atomic transactions:

- Creating a Load Form.
- Adding Transport Requests.
- Removing a Transport Request.
- Cancelling a Load Form.
- Completing a Scale Ticket or Delivery Form and updating load status.

Consider an administrator creating a Load Form containing five requests.

### **Illustrative transaction simulation**

Selected Transport Requests

## **5**

Simulate a failure during Sales Order creation

Transaction successful

# **1**

Load Form

# **5**

Assigned Requests

# **5**

Sales Orders

# **5**

Scale Tickets

# **5**

Delivery Forms

# **5**

History Entries

One Load Form and all associated records are created. All 5 requests become assigned and read-only.

During actual implementation, we must inspect the standard AL procedures and event subscribers involved in creating Sales Orders. Some AL invocation patterns introduce implicit commits, so a single-transaction design cannot be guaranteed merely by avoiding explicit Commit statements.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://learn.microsoft.com\&sz=32)

Microsoft Learn



This must be tested before accepting the transaction design.

We will also verify retry behaviour so that a repeated save request following a connection timeout cannot generate duplicate loads or orders.

# **13. Implementation phases**

I recommend dividing the development into the following manageable phases.

1. **Phase 1 — Existing system analysis**

   Review the current AL source code, deployed tables, object IDs, existing APIs, Generate Load Form action and permissions.

   Deliverable: Confirmed technical baseline and dependency list.
2. **Phase 2 — Truck Driver Management**

   Create Driver table, enum, number series, List page, Card page, account mapping, API and permissions.

   Deliverable: Working Truck Driver Management module.
3. **Phase 3 — Load Form foundation**

   Create Load Form table, statuses, assignment history, setup and Transport Request assignment fields.

   Deliverable: Load database structure and basic pages.
4. **Phase 4 — Standard Sales Order integration**

   Extend Sales Header, define transport field mapping and develop the Sales Order generation service.

   Deliverable: One valid open Sales Order generated from one Transport Request.
5. **Phase 5 — Scale Ticket and Delivery Form foundation**

   Create tables, relationships, statuses and automatic record creation. Expose sections on the standard Sales Order page.

   Deliverable: Pending forms linked to Sales Orders and Load Forms.
6. **Phase 6 — Generate Load Form workflow**

   Implement temporary selection buffers, Create Load Form page, Save action and transactional creation.

   Deliverable: Complete end-to-end Load Form generation.
7. **Phase 7 — Load management and record locking**

   Implement add/remove requests, driver changes, truck changes, request locking and cancellation.

   Deliverable: Complete administrator Load Management workflow.
8. **Phase 8 — Driver APIs and security**

   Implement user identity mapping, driver-specific endpoints and access validation.

   Deliverable: Secure API access tested using different driver accounts.
9. **Phase 9 — Driver Power Apps**

   Implement My Loads, Sales Orders, Scale Tickets and Delivery Forms.

   Deliverable: Working driver-facing application. Detailed form requirements must be completed before this phase.
10. **Phase 10 — Integration testing and deployment**

    Complete regression tests, security tests, transaction tests and user acceptance testing.

    Deliverable: Validated solution ready for controlled deployment.

# **14. Acceptance test plan**

## **14.1 Truck Driver Management**

| Test ID | Scenario                           | Expected result               |
| ------- | ---------------------------------- | ----------------------------- |
| DR-01   | Create new driver                  | Formatted Driver ID generated |
| DR-02   | Enter negative rate                | Validation error              |
| DR-03   | Enter percentage greater than 100  | Validation error              |
| DR-04   | Assign duplicate Microsoft account | Rejected                      |
| DR-05   | Select inactive driver for load    | Rejected                      |
| DR-06   | Update driver information          | Changes saved                 |
| DR-07   | Delete driver with load history    | Rejected                      |

## **14.2 Load Form creation**

| Test ID | Scenario                                   | Expected result                                   |
| ------- | ------------------------------------------ | ------------------------------------------------- |
| LF-01   | Generate load without selected requests    | Rejected                                          |
| LF-02   | Open create page and cancel                | No permanent records created                      |
| LF-03   | Save without Truck Driver                  | Rejected                                          |
| LF-04   | Save without Truck No.                     | Rejected                                          |
| LF-05   | Save with three valid requests             | One load and three of each related record created |
| LF-06   | Select already assigned request            | Rejected                                          |
| LF-07   | Group different customers and products     | Allowed                                           |
| LF-08   | Two administrators select the same request | Only one assignment succeeds                      |
| LF-09   | Sales Order generation fails               | All business changes rolled back                  |
| LF-10   | Retry save after connection interruption   | No duplicate records                              |

## **14.3 Record relationships and locking**

| Test ID | Scenario                                    | Expected result                              |
| ------- | ------------------------------------------- | -------------------------------------------- |
| RL-01   | Edit assigned Transport Request in BC       | Rejected                                     |
| RL-02   | Edit assigned Transport Request through API | Rejected                                     |
| RL-03   | Change Sales Order customer                 | Rejected for generated order                 |
| RL-04   | Change Sales Order product or quantity      | Rejected                                     |
| RL-05   | Insert additional product line manually     | Rejected if it violates the original request |
| RL-06   | Modify Load Form ID directly                | Rejected                                     |
| RL-07   | Retrieve Scale Tickets by Load Form ID      | Correct records returned                     |
| RL-08   | Retrieve Delivery Forms by Load Form ID     | Correct records returned                     |
| RL-09   | Edit an ordinary non-transport Sales Order  | Existing functionality unaffected            |
| RL-10   | Complete permitted Sales Order posting      | Historical transport links preserved         |

## **14.4 Load editing and cancellation**

| Test ID | Scenario                                              | Expected result                                 |
| ------- | ----------------------------------------------------- | ----------------------------------------------- |
| ED-01   | Add request before processing starts                  | Allowed                                         |
| ED-02   | Add request after processing starts                   | Rejected                                        |
| ED-03   | Remove unprocessed request before processing starts   | Allowed                                         |
| ED-04   | Remove processed request                              | Rejected                                        |
| ED-05   | Remove unprocessed request while another is completed | Allowed\*                                       |
| ED-06   | Change driver before any form is completed            | Allowed\*                                       |
| ED-07   | Change driver after form completion                   | Rejected                                        |
| ED-08   | Change truck after form completion                    | Rejected                                        |
| ED-09   | Cancel an entirely unprocessed load                   | Allowed\*                                       |
| ED-10   | Cancel load after any completed form                  | Rejected                                        |
| ED-11   | Reassign successfully released request                | Allowed                                         |
| ED-12   | Remove last remaining request                         | Require controlled load cancellation (proposed) |
| ED-13   | Attempt to remove posted Sales Order                  | Rejected by automatic removal process           |

\\\* Subject to all applicable Sales Order, form status and security validations.

## **14.5 Driver application security**

| Test ID | Scenario                                           | Expected result                  |
| ------- | -------------------------------------------------- | -------------------------------- |
| SC-01   | Driver A requests own loads                        | Own loads returned               |
| SC-02   | Driver A requests Driver B's load                  | Access denied                    |
| SC-03   | Driver modifies another driver's Scale Ticket      | Access denied                    |
| SC-04   | Driver completes own Delivery Form                 | Allowed                          |
| SC-05   | Inactive driver attempts API access                | Access denied                    |
| SC-06   | Unmapped Microsoft user accesses driver APIs       | Access denied                    |
| SC-07   | Administrator reassigns load                       | Previous driver's access removed |
| SC-08   | Driver accesses cancelled load through active list | Not returned                     |
| SC-09   | Driver directly calls administrator API            | Access denied                    |
| SC-10   | Driver tries to change Load Form references        | Rejected                         |

# **15. Scope of the first implementation**

To keep development manageable, I suggest the following division.

In scope

**Load Management**

- Truck Driver module
- Microsoft account mapping
- Generate Load Form
- Standard Sales Order creation
- Scale Ticket creation
- Delivery Form creation
- Load editing and cancellation
- Request locking
- Secured driver APIs

Later phase

**Additional operations**

- Driver payment calculations
- Mileage calculation
- Freight charges
- Route optimisation
- Truck master data
- Automatic invoicing
- GPS tracking
- Offline functionality
- Advanced reporting

The driver rate will be stored, but no automated payment calculation will be developed until the corresponding business rules are provided.

# **16. Outstanding technical decisions**

The core business architecture is agreed. The following items still require confirmation or technical investigation.

| Item                                          | Current position                                                     |
| --------------------------------------------- | -------------------------------------------------------------------- |
| Scale Ticket fields                           | Requirements pending                                                 |
| Delivery Form fields                          | Requirements pending                                                 |
| AL object and field IDs                       | Verify existing source code and app.json                             |
| Numbering formats                             | Proposed DRV, LF, ST and DF prefixes                                 |
| Driver licensing                              | Verify with client administrator                                     |
| Sales Order posting lifecycle                 | Finalise posting restrictions and historical references              |
| Driver reassignment during partial form entry | Preserve audit history and validate new driver's access              |
| Removing the last request from a load         | Recommend cancelling the load                                        |
| Cancellation reason                           | Recommend mandatory                                                  |
| Completed Load Form status                    | Recommend automatic completion after all current forms are completed |
| Driver rate currency                          | Confirm before introducing payment calculations                      |

These are recommendations or implementation dependencies rather than newly confirmed business requirements.

# **17. Definition of done**

The Load Form backend phase will be considered complete when:

- Truck Drivers can be created and linked to Microsoft accounts.
- Users can select unassigned Transport Requests.
- Generate Load Form opens a temporary creation page.
- Driver and truck number are mandatory.
- Each selected request generates one standard Sales Order.
- Each Sales Order generates one Scale Ticket and one Delivery Form.
- All related records contain the correct Load Form references.
- Assigned Transport Requests become read-only.
- Load editing and cancellation follow the agreed restrictions.
- Unprocessed requests can be safely released and reassigned.
- Driver APIs enforce server-side record ownership.
- Failed operations do not leave inconsistent records.
- Existing application functionality remains unaffected.
- Acceptance tests pass in the Business Central Sandbox.

## **Recommended starting point**

We should begin with **Phase 1 — Existing System Analysis**, followed by **Phase 2 — Truck Driver Management**.

Truck Driver Management has the fewest dependencies and is required for the Load Form creation process. We can develop and test it independently before modifying the existing Transport Request flow.

This technical solution is our proposed implementation baseline. We have not yet inspected the latest AL source code or deployed schema, so the object IDs, field IDs and specific API operations must be verified before implementation begins.