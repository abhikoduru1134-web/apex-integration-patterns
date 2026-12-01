/**
 * Batch duplicate-Contact merge driven by Duplicate_Merge_Staging__c.
 * Each staging row = one (Master, Duplicate) pair with a Status lifecycle.
 * Scope size 1: Database.merge is one-pair-at-a-time by design; staging
 * rows record Merged/Failed + Error_Message__c for audit and retry.
 *
 * NOTE: Database.merge requires the running user to have delete access
 * on the duplicate. Run as an admin/integration user, not end users.
 */
public with sharing class DuplicateMergeBatch
    implements Database.Batchable<SObject>, Database.Stateful {

    public Integer mergedCount = 0;
    public Integer failedCount = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Master_Contact__c, Duplicate_Contact__c, Status__c, Error_Message__c
            FROM Duplicate_Merge_Staging__c
            WHERE Status__c = 'Pending'
            WITH USER_MODE
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Duplicate_Merge_Staging__c> scope) {
        List<Duplicate_Merge_Staging__c> updates = new List<Duplicate_Merge_Staging__c>();
        for (Duplicate_Merge_Staging__c row : scope) {
            try {
                Contact master = new Contact(Id = row.Master_Contact__c);
                Contact duplicate = new Contact(Id = row.Duplicate_Contact__c);
                Database.MergeResult result = Database.merge(master, duplicate, false);
                if (result.isSuccess()) {
                    row.Status__c = 'Merged';
                    row.Error_Message__c = null;
                    mergedCount++;
                } else {
                    row.Status__c = 'Failed';
                    row.Error_Message__c = String.valueOf(result.getErrors());
                    failedCount++;
                }
            } catch (Exception e) {
                row.Status__c = 'Failed';
                row.Error_Message__c = e.getMessage();
                failedCount++;
            }
            updates.add(row);
        }
        update updates;
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO,
            'DuplicateMergeBatch finished. Merged=' + mergedCount + ' Failed=' + failedCount);
    }

    /** Convenience launcher with safe scope size. */
    public static Id run() {
        return Database.executeBatch(new DuplicateMergeBatch(), 1);
    }
}
