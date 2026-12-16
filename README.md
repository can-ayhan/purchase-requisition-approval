# Purchase Requisition Approval App

Purchase requisition approval application built for the SAP BTP ABAP environment (ABAP Cloud) with the ABAP RESTful Application Programming Model (RAP) and SAP Fiori elements. Requesters raise multi-item requisitions against a cost center; the business object rolls up line amounts, checks the total against the cost center's budget, and routes valid requisitions for approval or rejection.

![Fiori elements list report](docs/list_report.png)

The ABAP package in `src/` is serialised in `abapGit` format (`ABAP_LANGUAGE_VERSION = 5`, ABAP for Cloud Development). A companion SAP Fiori elements application in `app/` serves the same OData V4 service contract (`ZUI_PURCHASEREQ_O4`) locally over `@sap-ux/ui5-middleware-fe-mockserver`, so the list report, object page, and approval actions can be run and tested without an active SAP BTP tenant.

## How it fits together

```mermaid
flowchart LR
    T["Database & draft tables<br/>zpr_req_hdr / zpr_req_itm<br/>zpr_cost_ctr"] --> I["CDS view entities<br/>ZI_PurchaseReqTP<br/>ZI_PurchaseReqItemTP"]
    I --> B["Managed RAP BO (strict 2)<br/>zbp_i_purchasereqtp<br/>zcl_pr_validator"]
    I --> C["Projection & UI annotations<br/>ZC_PurchaseReqTP<br/>ZC_PurchaseReqItemTP"]
    B --> S["OData V4 UI service<br/>ZUI_PURCHASEREQ_O4"]
    C --> S
    S --> F["SAP Fiori elements<br/>List Report & Object Page"]
```

| Layer | Objects | Responsibility |
|---|---|---|
| Persistence | `zpr_req_hdr`, `zpr_req_itm`, `zpr_cost_ctr` | Active requisition headers, line items, and cost-center budgets |
| Draft persistence | `zpr_req_hdr_d`, `zpr_req_itm_d` | RAP draft tables enabling stateless Fiori draft editing |
| Interface CDS | `ZI_PurchaseReqTP`, `ZI_PurchaseReqItemTP`, `ZI_PR_CostCenter`, `ZI_PR_StatusVH` | Root-child composition, cost-center association, status criticality |
| Projection & UI | `ZC_PurchaseReqTP`, `ZC_PurchaseReqItemTP`, `*.ddlx.asddlxs` | Transactional projection, value helps, search, Fiori elements facets and actions |
| Behavior & OO ABAP | `ZI_PurchaseReqTP.bdef`, `zbp_i_purchasereqtp`, `zcl_pr_validator`, `zcm_pr_messages` | Determinations, validations, feature control, `submit` / `approve` / `reject` actions |
| Service exposure | `ZUI_PURCHASEREQ_O4` (`srvd`, `srvb`) | OData V4 UI service definition and binding |

## Data model

```mermaid
erDiagram
    zpr_cost_ctr ||--o{ zpr_req_hdr : "cost_center"
    zpr_req_hdr ||--o{ zpr_req_itm : "req_uuid"
    zpr_cost_ctr {
        char10 cost_center PK
        char120 name
        curr15_2 budget_limit
        cuky5 currency_code
        char12 approver
    }
    zpr_req_hdr {
        raw16 req_uuid PK
        char10 req_id
        char120 description
        char12 requester
        char10 cost_center FK
        curr15_2 budget_limit
        curr15_2 total_amount
        cuky5 currency_code
        char1 status
        char12 approver
        char255 decision_note
        timestampl decided_at
    }
    zpr_req_itm {
        raw16 item_uuid PK
        raw16 req_uuid FK
        numc4 item_no
        char18 material
        char120 item_text
        char4 plant
        quan13_3 quantity
        unit3 uom
        curr15_2 unit_price
        curr15_2 net_amount
        dats delivery_date
    }
```

Keys are managed `RAW(16)` UUIDs (`numbering : managed`), while `assignReqId` assigns sequential human-readable numbers (`PR-000101`, `PR-000102`, ...) on save and `setItemDefaults` numbers line items in steps of ten (`0010`, `0020`, ...). Selecting or changing a cost center triggers `syncCostCenter` (with RAP `side effects`), copying the cost center's budget limit, currency, and designated approver onto the requisition header.

## Approval lifecycle and validations

```mermaid
stateDiagram-v2
    [*] --> Open : create
    Open --> Open : edit header & items
    Open --> PendingApproval : submit
    PendingApproval --> Approved : approve (optional note)
    PendingApproval --> Rejected : reject (mandatory note)
    Approved --> [*]
    Rejected --> [*]
```

Instance feature control (`get_instance_features`) locks editing, deletion, and item creation once a requisition leaves `Open` (`O`). `submit` is available only on `Open` requisitions; `approve` and `reject` (parameterised by abstract entity `ZA_PR_DecisionParam`) are available only while a requisition is `Pending Approval` (`P`).

![Fiori elements object page](docs/object_page.png)

Validations run on save and during draft `Prepare`, reporting structured T100 messages (`ZPR_MSG` via `zcm_pr_messages`) with `%state_area` and field highlighting (`%element`):

| Message | Rule | Trigger |
|---|---|---|
| `ZPR_MSG 001` | Requisition description cannot be blank | `validateHeader` |
| `ZPR_MSG 002` | Cost center must exist in `zpr_cost_ctr` | `validateHeader` |
| `ZPR_MSG 003` | Header `TotalAmount` cannot exceed the cost center's `BudgetLimit` | `validateBudget`, `submit`, `approve` |
| `ZPR_MSG 004` | Requisition must have at least one line item before submission or approval | `validateBudget`, `submit`, `approve` |
| `ZPR_MSG 005` | Line item `Quantity` must be greater than zero | `validateQuantityAndPrice` |
| `ZPR_MSG 006` | Line item `UnitPrice` must be greater than zero | `validateQuantityAndPrice` |
| `ZPR_MSG 007` | Line item `DeliveryDate` cannot be in the past on open requisitions | `validateDeliveryDate` |
| `ZPR_MSG 008` | Status code must belong to domain `ZPR_STATUS` (`O`, `P`, `A`, `R`) | `validateStatus` |
| `ZPR_MSG 009` | Action must match the current lifecycle state (`O -> P -> A \| R`) | `submit`, `approve`, `reject` |
| `ZPR_MSG 010` | Rejecting a requisition requires a non-empty `decision_note` | `reject` |

## ABAP Unit tests

Business rules are isolated in `zcl_pr_validator` and called from the RAP behavior pool `zbp_i_purchasereqtp`, allowing fast unit tests alongside transactional EML tests:

- **`zcl_pr_validator.clas.testclasses.abap`** (22 test methods): covers budget checks (below, exact limit, exceeded, zero budget), quantity and unit-price checks (positive, zero, negative), delivery-date checks, line and header roll-up arithmetic, item numbering, status validation, action transitions (`submit`, `approve`, `reject` with and without a decision note), and feature-control flags across all four states.
- **`zbp_i_purchasereqtp.clas.testclasses.abap`** (5 EML test methods): uses `cl_osql_test_environment` to stub the active and draft database tables and exercises `MODIFY ENTITIES` / `COMMIT ENTITIES` end-to-end—creating multi-item requisitions, rejecting over-budget and zero-quantity saves, running the `submit -> approve` flow, and enforcing mandatory notes on `reject`.

## Import into SAP BTP ABAP Environment

1. In Eclipse with ABAP Development Tools (ADT), create package `ZPR_APPROVAL` on an SAP BTP ABAP Environment system.
2. Link the package to this repository with the `abapGit` Eclipse plugin and pull all objects, then activate the inactive objects (`Ctrl+F3`).
3. Open `zcl_pr_seed_data` and press `F9` (*Run As -> ABAP Application (Console)*) to load the five sample cost centers and six purchase requisitions.
4. Open service binding `ZUI_PURCHASEREQ_O4`, click **Publish**, select entity `PurchaseRequisition`, and click **Preview** to open the Fiori elements application.

## Run the Fiori elements UI and checks locally

Requirements: Node.js 20+.

```bash
# Static analysis of the ABAP Cloud dictionary and classes
npx @abaplint/cli abaplint.json

# OData V4 service, line-total roll-up, and approval lifecycle tests
cd app
npm install
npm test

# Launch the SAP Fiori elements List Report and Object Page on http://localhost:8080
npm start
```

## Layout

```
.abapgit.xml       abapGit repository configuration (ABAP Cloud, /src/)
abaplint.json      ABAP Cloud static-analysis configuration
src/               ABAP Dictionary tables, CDS views, metadata extensions, RAP BDEFs, OO ABAP classes & ABAP Unit tests
app/               SAP Fiori elements (sap.fe) OData V4 preview app, mock server, and integration tests
docs/              screenshots of the Fiori elements list report and object page
```
