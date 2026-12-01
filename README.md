# Apex Integration Patterns

Sanitized Salesforce DX portfolio code demonstrating production Apex patterns: asynchronous cloning, batch data cleanup with staging, Named Credential callouts, Platform Events, and secure bulk-safe SOQL. All data is synthetic. No client code or org metadata is included.

## Problem
Sales teams repeatedly need the same heavy operations — clone an Opportunity with its contacts, merge duplicate Contacts in bulk, sync accounts to an external system, notify downstream systems of status changes — without hitting governor limits, leaking SOQL injection risk, or coupling Salesforce to external uptime.

## Architecture
- **OpportunityCloneService + OpportunityCloneQueueable** — synchronous shell clone, asynchronous related-record clone (Contacts via OpportunityContactRoles) to stay within limits.
- **DuplicateMergeBatch + Duplicate_Merge_Staging__c** — Batchable that processes staged master/duplicate pairs with a Status lifecycle (Pending → Merged/Failed), one pair per execute chunk, errors captured per row.
- **ExternalAccountService** — REST callout through a Named Credential (`External_Billing_System`): create when no external ID exists, update when it does. No endpoints or secrets in code.
- **OrderEventPublisher + OrderStatusEventHandler** — Platform Event publish/subscribe to decouple upstream changes from downstream processing.
- **SecureAccountSearch + BulkSafeExamples** — bind-variable SOQL (no string concatenation), field allow-listing, and SOQL/DML-outside-loops refactoring.

```
force-app/main/default/
  classes/   Apex + tests (each production class has a test class)
  objects/   Duplicate_Merge_Staging__c, Order_Status__e (Platform Event)
  triggers/  OrderStatusEventTrigger (thin trigger → handler)
```

## Decisions
- **Queueable over synchronous deep clone:** deep clones blow up CPU/SOQL on large contact sets; the shell returns fast and the Queueable does the heavy lifting with its own limits.
- **Staging object over in-memory dedupe:** merges are destructive and auditable — staging gives retry, reporting, and a paper trail per pair.
- **Named Credential over hardcoded endpoint/token:** secrets stay in Setup, code stays portable across sandboxes.
- **Platform Events over direct callouts for notifications:** publishers don't block on subscribers; failures don't roll back the source transaction.
- **Bind variables + allow-lists everywhere:** user input is never concatenated into SOQL. Dynamic SOQL (where unavoidable) validates field names against an allow-list.

## How to deploy
```bash
sf project deploy start --source-dir force-app --target-org <your-sandbox>
# Create Named Credential "External_Billing_System" in Setup (URL + auth) before testing callouts.
# Assign field-level security for Duplicate_Merge_Staging__c fields as needed.
```

## Test notes
```bash
sf apex run test --target-org <your-sandbox> --code-coverage --result-format human
```
Callout tests use `HttpCalloutMock` (`ExternalAccountMock`) — no real external calls in tests. Batch/Queueable tests use `Test.startTest()`/`Test.stopTest()` to force async execution. All test data is synthetic (`@example.com` emails, sample account names).

## Resume patterns shown (genericized)
Queueable Opportunity cloning · Batch duplicate-Contact merge with staging · REST account sync (create-or-update by external ID) · Platform Events / event-driven decoupling · SOQL-injection remediation · Governor-limit refactoring (SOQL/DML outside loops, wrapper collections). External system names, identifiers, and business rules from production work have been replaced with generic equivalents.
