/**
 * Governor-limit refactoring examples.
 * Anti-pattern (SOQL/DML inside loops) is shown in comments only —
 * production code below is the bulk-safe version.
 */
public with sharing class BulkSafeExamples {

    // ANTI-PATTERN (do not use):
    // for (Account a : accounts) {
    //     List<Contact> cs = [SELECT Id FROM Contact WHERE AccountId = :a.Id]; // SOQL in loop
    //     update cs; // DML in loop
    // }

    /**
     * Bulk-safe: one SOQL for all Accounts, group with Map<Id, List<Contact>>,
     * one DML. Wrapper collections (maps of lists) keep processing in memory.
     */
    public static Map<Id, List<Contact>> contactsByAccount(Set<Id> accountIds) {
        Map<Id, List<Contact>> grouped = new Map<Id, List<Contact>>();
        for (Id accountId : accountIds) grouped.put(accountId, new List<Contact>());
        for (Contact c : [
            SELECT Id, AccountId, FirstName, LastName, Email
            FROM Contact WHERE AccountId IN :accountIds WITH USER_MODE
        ]) {
            grouped.get(c.AccountId).add(c);
        }
        return grouped;
    }

    /** Bulk update: collect first, DML once, partial success. */
    public static List<Database.SaveResult> bulkUpdateDescriptions(Map<Id, String> accountIdToDescription) {
        List<Account> updates = new List<Account>();
        for (Id accountId : accountIdToDescription.keySet()) {
            updates.add(new Account(Id = accountId, Description = accountIdToDescription.get(accountId)));
        }
        return Database.update(updates, false);
    }
}
