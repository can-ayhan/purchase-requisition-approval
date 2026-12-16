module.exports = {
  async executeAction(actionDefinition, actionData, keys, odataRequest) {
    const entries = await this.base.fetchEntries(keys, odataRequest);
    if (!entries || entries.length === 0) {
      this.throwError("Requisition not found", 404);
    }
    const current = { ...entries[0] };
    const nowIso = new Date().toISOString().replace(/\.\d{3}Z$/, "Z");

    if (actionDefinition.name === "submit") {
      if (current.Status !== "O") {
        this.throwError(`Cannot submit requisition ${current.ReqId} while status is ${current.StatusText}.`, 400);
      }
      if (Number(current.TotalAmount) <= 0) {
        this.throwError(`Add at least one line item before submitting ${current.ReqId}.`, 400);
      }
      if (Number(current.TotalAmount) > Number(current.BudgetLimit)) {
        this.throwError(
          `Total amount ${current.TotalAmount} ${current.CurrencyCode} exceeds cost center ${current.CostCenter} budget (${current.BudgetLimit}).`,
          400
        );
      }
      current.Status = "P";
      current.StatusText = "Pending Approval";
      current.StatusCriticality = 2;
      current.SubmitEnabled = false;
      current.ApproveEnabled = true;
      current.RejectEnabled = true;
      current.DeleteHidden = true;
    } else if (actionDefinition.name === "approve") {
      if (current.Status !== "P") {
        this.throwError(`Cannot approve requisition ${current.ReqId} while status is ${current.StatusText}.`, 400);
      }
      if (Number(current.TotalAmount) > Number(current.BudgetLimit)) {
        this.throwError(
          `Total amount ${current.TotalAmount} ${current.CurrencyCode} exceeds cost center ${current.CostCenter} budget (${current.BudgetLimit}).`,
          400
        );
      }
      current.Status = "A";
      current.StatusText = "Approved";
      current.StatusCriticality = 3;
      current.DecisionNote = (actionData && actionData.decision_note) || current.DecisionNote || "Approved";
      current.DecidedAt = nowIso;
      current.SubmitEnabled = false;
      current.ApproveEnabled = false;
      current.RejectEnabled = false;
      current.DeleteHidden = true;
    } else if (actionDefinition.name === "reject") {
      if (current.Status !== "P") {
        this.throwError(`Cannot reject requisition ${current.ReqId} while status is ${current.StatusText}.`, 400);
      }
      const note = actionData && typeof actionData.decision_note === "string" ? actionData.decision_note.trim() : "";
      if (!note) {
        this.throwError(`Provide a decision note when rejecting requisition ${current.ReqId}.`, 400);
      }
      current.Status = "R";
      current.StatusText = "Rejected";
      current.StatusCriticality = 1;
      current.DecisionNote = note;
      current.DecidedAt = nowIso;
      current.SubmitEnabled = false;
      current.ApproveEnabled = false;
      current.RejectEnabled = false;
      current.DeleteHidden = true;
    }

    await this.base.updateEntry(keys, current, odataRequest);
    return current;
  }
};
