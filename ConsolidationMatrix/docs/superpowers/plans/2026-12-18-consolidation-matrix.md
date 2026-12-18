# Consolidation Matrix Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Business Central page showing G/L Debit, Credit and Net Change per company (columns) per G/L account (rows), live from all included companies, with filters and red back color for negatives.

**Architecture:** AL filter page + codeunit builds a JSON document by reading each company's G/L Account FlowFields via ChangeCompany; a JavaScript control add-in renders the grid and raises a drill-down event.

**Tech Stack:** AL (BC 21+ runtime, `area(Promoted)` actionrefs), JavaScript/CSS control add-in. No AL compiler is available in this workspace, so AL is reviewed by reading; the JS is tested with node + jsdom.

**Spec:** docs/consolidation-matrix-design.md

## Global Constraints

- Object IDs 59150-59199: table 59150, page 59151, codeunit 59152, page 59153, enum 59154, permission set 59155
- File layout under `src/`; add-in resources at `src/ControlAddIn/consgrid.js` and `consgrid.css`
- Net Change = Debit - Credit; negative value (|v| >= 0.005) gets CSS class `neg` (red background)
- Max 100 companies; no staging tables

## Review Focus

- No companies included: grid shows a message, no error
- Company in setup no longer exists: skipped
- Account only exists in some companies: shows blank/0 for the others
- Text in account names (`<`, `&`): rendered as text, never as HTML
- All three column toggles off: message instead of broken table

---

### Task 1: Company setup (table, list page, permission set)

**Files:** Create `src/ConsCompany.Table.al`, `src/ConsCompanies.Page.al`, `src/ConsMatrixPerm.PermissionSet.al`

**Interfaces:**
- Produces: table 59150 "Cons. Company" with fields "Company Name" Text[30] (PK), "Display Name" Text[30], "Include in Matrix" Boolean, "Sort Order" Integer (key Sort); `procedure LoadMissingCompanies()`; page "Cons. Companies"

- [ ] Implement table with TableRelation to Company.Name and `LoadMissingCompanies()` (adds every Company not yet listed, Include = true, Sort Order step 10)
- [ ] Implement list page with action "Load Companies" calling it
- [ ] Implement permission set with RIMD on the table, R on Company, G/L Account, G/L Entry

### Task 2: Calculation codeunit

**Files:** Create `src/ConsStatementFilter.Enum.al`, `src/ConsMatrixMgt.Codeunit.al`

**Interfaces:**
- Consumes: Task 1 table
- Produces: `SetFilters(FromDate: Date; ToDate: Date; AccountNoFilter: Text; StatementFilter: Enum "Cons. Statement Filter"; PostingOnly: Boolean; HideEmptyRows: Boolean; Dim1Filter: Text; Dim2Filter: Text; BusinessUnitFilter: Text)`, `BuildJson(): Text`, `DrillDown(CompanyName: Text[30]; AccountNo: Code[20])`
- JSON: `{from,to,companies:[{name,caption}],rows:[{no,name,type,indent,c:[[debit,credit],...],t:[debit,credit]}],foot:{c:[[d,c],...],t:[d,c]}}`

- [ ] Implement account union across included, existing companies; skip missing companies
- [ ] Implement per-cell read of "Debit Amount"/"Credit Amount" FlowFields after `Get`, with date and dimension flow filters set after the Get
- [ ] Implement footer sums over Posting accounts only; hide-empty rule drops rows with all-zero amounts
- [ ] Implement DrillDown: filter G/L Entry by account (Totaling for Total/End-Total), posting date, dimensions; `Page.Run(Page::"General Ledger Entries", GLEntry)` on the other company's record

### Task 3: JavaScript grid add-in

**Files:** Create `src/ControlAddIn/consgrid.js`, `src/ControlAddIn/consgrid.css`, `src/ConsMatrixGrid.ControlAddIn.al`; test `test/render.test.js`

**Interfaces:**
- Produces: JS globals `LoadMatrix(json: string)`, `SetColumns(d, c, n: boolean)`; events `ControlReady()`, `CellClicked(companyName: Text, accountNo: Text)`

- [ ] Write test (jsdom): loading sample JSON with 2 companies renders 2 company header cells; a net value of -50 yields a `td.neg`; empty companies list shows a message; a name `<b>x</b>` appears as text
- [ ] Run `node test/render.test.js` - expect FAIL (script missing)
- [ ] Implement grid: two-level sticky header, indent/bold by account type, textContent only, click delegation raising CellClicked
- [ ] Run test - expect PASS; `node --check` on the script

### Task 4: Filter page and package

**Files:** Create `src/ConsolidationMatrix.Page.al`; zip to `ConsolidationMatrix.zip`

**Interfaces:**
- Consumes: Tasks 2 and 3

- [ ] Implement page 59153: filter groups (OnValidate refreshes), column toggles (call SetColumns only), usercontrol triggers ControlReady/CellClicked, actions Refresh and Companies
- [ ] Read-through review of all AL files against the Global Constraints; zip and deliver
