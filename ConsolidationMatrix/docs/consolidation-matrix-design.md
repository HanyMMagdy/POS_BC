# Consolidation Matrix (Business Central AL) - design (approved 2026-12-18)

## Intent
A page that shows G/L data from all selected companies in real time, so group figures can be read without a consolidation run or copied data.

## Goals
- Rows: G/L accounts (union of accounts across included companies). Columns: companies.
- Per company: Debit, Credit, Net Change (Debit - Credit); plus an "All Companies" total group and a posting-account footer.
- Negative values shown with a red BACK color.
- Filters: date range, account no., Income/Balance, posting accounts only, hide empty rows, Global Dimension 1/2, Business Unit.
- Click a cell: open that company's G/L Entries with the same filters.

## Non-goals / anti-goals
- No staging tables, no copying of ledger data, no eliminations/currency translation.
- Must not need a refresh job: every refresh reads live data.

## Constraints
- AL cannot set cell background color, so the matrix is drawn by a JavaScript control add-in; filters stay in AL.
- Object IDs 59150-59199 (assumed, same series as the Role Center charts extension).
- Users need read permission on G/L in each included company.

## Approaches
1. Native AL matrix page (32 column variables): red text only via StyleExpr, cannot do back color. Rejected.
2. JavaScript grid add-in fed by JSON built in AL (chosen): real red back color, sticky headers, two-level headers, drill-down event.
3. Staged consolidation table filled by a job: not real time. Rejected.

## Design
- Table 59150 Cons. Company (Company Name, Column Caption, Include, Sort Order); Page 59151 list with Load Companies.
- Enum 59154 Cons. Statement Filter (All / Income Statement / Balance Sheet).
- Codeunit 59152 Cons. Matrix Mgt.: builds account union via ChangeCompany, per cell reads G/L Account FlowFields Debit Amount / Credit Amount, returns JSON; DrillDown opens G/L Entries of the chosen company.
- Page 59153 Consolidation Matrix: filter groups + usercontrol; column toggles are client-side.
- ControlAddIn Cons. Matrix Grid (JS + CSS).
- Permission set 59155.

## Builder's calls
Leaving From Date empty gives balances to date; closing-date entries excluded unless the To Date is a closing date; account name/type/indentation taken from the first company that has the account.
