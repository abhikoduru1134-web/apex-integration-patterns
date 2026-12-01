/**
 * Synchronous shell clone for Opportunity.
 * Creates the shell Opportunity immediately, then enqueues a Queueable
 * to clone related Contacts (via OpportunityContactRoles) asynchronously.
 * Pattern: keep the user-facing transaction light; heavy related-record
 * work gets its own governor limits.
 */
public with sharing class OpportunityCloneService {

    public class CloneException extends Exception {}

    /**
     * @param sourceOpportunityId Opportunity to clone
     * @return Id of the new shell Opportunity
     */
    public static Id cloneOpportunityShell(Id sourceOpportunityId) {
        if (sourceOpportunityId == null) {
            throw new CloneException('Source Opportunity Id is required.');
        }
        // FLS/CRUD: only clone fields the running user can read/create.
        List<Opportunity> sources = [
            SELECT Id, Name, AccountId, StageName, CloseDate, Amount, Type, LeadSource
            FROM Opportunity
            WHERE Id = :sourceOpportunityId
            WITH USER_MODE
            LIMIT 1
        ];
        if (sources.isEmpty()) {
            throw new CloneException('Source Opportunity not found or not accessible.');
        }
        Opportunity src = sources[0];
        Opportunity shell = new Opportunity(
            Name = src.Name + ' (Clone)',
            AccountId = src.AccountId,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = src.Amount,
            Type = src.Type,
            LeadSource = src.LeadSource
        );
        insert shell;

        // Heavy work async: contacts + roles, chunked inside the Queueable.
        System.enqueueJob(new OpportunityCloneQueueable(sourceOpportunityId, shell.Id));
        return shell.Id;
    }
}
