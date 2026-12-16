import test from "node:test";
import assert from "node:assert/strict";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);
const FEMockserver = require("@sap-ux/fe-mockserver-core").default;

const SERVICE_PATH = "/sap/opu/odata4/sap/zui_purchasereq_o4/srvd/sap/zui_purchasereq_o4/0001";

async function startMockServer() {
  const mockserver = new FEMockserver({
    services: [
      {
        urlPath: SERVICE_PATH,
        metadataPath: path.resolve(__dirname, "../webapp/localService/metadata.xml"),
        mockdataPath: path.resolve(__dirname, "../webapp/localService/mockdata"),
        generateMockData: false
      }
    ]
  });
  await mockserver.isReady;

  const router = mockserver.getRouter();
  const server = http.createServer((req, res) => {
    router(req, res, () => {
      res.statusCode = 404;
      res.end("Not Found");
    });
  });

  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const { port } = server.address();
  return {
    baseUrl: `http://127.0.0.1:${port}${SERVICE_PATH}`,
    close: () => new Promise((resolve) => server.close(resolve))
  };
}

test("OData V4 $metadata exposes entities, associations, and bound RAP actions", async () => {
  const srv = await startMockServer();
  try {
    const res = await fetch(`${srv.baseUrl}/$metadata`);
    assert.equal(res.status, 200);
    const xml = await res.text();
    assert.match(xml, /EntitySet Name="PurchaseRequisition"/);
    assert.match(xml, /EntitySet Name="PurchaseRequisitionItem"/);
    assert.match(xml, /Action Name="submit" IsBound="true"/);
    assert.match(xml, /Action Name="approve" IsBound="true"/);
    assert.match(xml, /Action Name="reject" IsBound="true"/);
  } finally {
    await srv.close();
  }
});

test("PurchaseRequisition collection expands _Item and line totals match header TotalAmount", async () => {
  const srv = await startMockServer();
  try {
    const res = await fetch(`${srv.baseUrl}/PurchaseRequisition?$expand=_Item&$orderby=ReqId asc`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.value.length, 6);

    for (const req of body.value) {
      assert.ok(Array.isArray(req._Item) && req._Item.length > 0, `${req.ReqId} must have line items`);
      const sum = req._Item.reduce((acc, item) => acc + Number(item.NetAmount), 0);
      assert.equal(sum.toFixed(2), Number(req.TotalAmount).toFixed(2), `${req.ReqId} item sum matches header`);
      assert.ok(Number(req.TotalAmount) <= Number(req.BudgetLimit), `${req.ReqId} within cost-center budget`);
    }
  } finally {
    await srv.close();
  }
});

test("Bound actions enforce status lifecycle: submit -> reject requires note -> approve locks actions", async () => {
  const srv = await startMockServer();
  const ns = "com.sap.gateway.srvd.zui_purchasereq_o4.v0001";
  try {
    const openKey = "PurchaseRequisition(11111111-1111-4111-8111-111111111106)";

    // Cannot approve directly from Open
    const prematureApprove = await fetch(`${srv.baseUrl}/${openKey}/${ns}.approve`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ decision_note: "Too early" })
    });
    assert.equal(prematureApprove.status, 400);

    // Submit transitions Open -> Pending Approval
    const submitRes = await fetch(`${srv.baseUrl}/${openKey}/${ns}.submit`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({})
    });
    assert.equal(submitRes.status, 200);
    const submitted = await submitRes.json();
    assert.equal(submitted.Status, "P");
    assert.equal(submitted.ApproveEnabled, true);
    assert.equal(submitted.SubmitEnabled, false);

    // Reject without decision_note fails with 400
    const emptyReject = await fetch(`${srv.baseUrl}/${openKey}/${ns}.reject`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ decision_note: "   " })
    });
    assert.equal(emptyReject.status, 400);

    // Approve transitions Pending Approval -> Approved and disables actions
    const approveRes = await fetch(`${srv.baseUrl}/${openKey}/${ns}.approve`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ decision_note: "Approved for Q1 onboarding" })
    });
    assert.equal(approveRes.status, 200);
    const approved = await approveRes.json();
    assert.equal(approved.Status, "A");
    assert.equal(approved.ApproveEnabled, false);
    assert.equal(approved.RejectEnabled, false);
    assert.ok(approved.DecidedAt);
  } finally {
    await srv.close();
  }
});
