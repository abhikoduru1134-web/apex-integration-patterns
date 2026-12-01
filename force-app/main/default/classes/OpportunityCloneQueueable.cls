/**
 * Queueable worker: clones OpportunityContactRoles from source to shell.
 * Bulk-safe: single SOQL, single DML, no queries in loops.
 * Reuses existing Contacts (does not duplicate Contact records) —
 * cloning the role link is the safe default; deep-copying Contacts
 * would create the very duplicates the merge batch exists to clean up.
 */
public with sharing class OpportunityCloneQueueable implements Queueable {

    private final Id sourceOpportunityId;
    private final Id targetOpportunityId;

    public OpportunityCloneQueueable(Id sourceOpportunityId, Id targetOpportunityId) {
        this.sourceOpportunityId = sourceOpportunityId;
        this.targetOpportunityId = targetOpportunityId;
    }

    public void execute(QueueableContext context) {
        List<OpportunityContactRole> roles = [
            SELECT ContactId, Role, IsPrimary
            FROM OpportunityContactRole
            WHERE OpportunityId = :sourceOpportunityId
            WITH USER_MODE
        ];
        if (roles.isEmpty()) {
            return;
        }
        List<OpportunityContactRole> clones = new List<OpportunityContactRole>();
        for (OpportunityContactRole r : roles) {
            clones.add(new OpportunityContactRole(
                OpportunityId = targetOpportunityId,
                ContactId = r.ContactId,
                Role = r.Role,
                IsPrimary = r.IsPrimary
            ));
        }
        // Partial success: one bad role should not lose the rest.
        Database.insert(clones, false);
    }
}
