@IsTest
private class OpportunityCloneServiceTest {

    @TestSetup
    static void setup() {
        Account acc = new Account(Name = 'Synthetic Clone Account');
        insert acc;
        Contact c = new Contact(FirstName = 'Pat', LastName = 'Example', AccountId = acc.Id, Email = 'pat@example.com');
        insert c;
        Opportunity opp = new Opportunity(
            Name = 'Synthetic Opp', AccountId = acc.Id,
            StageName = 'Qualification', CloseDate = Date.today().addDays(10), Amount = 5000
        );
        insert opp;
        insert new OpportunityContactRole(OpportunityId = opp.Id, ContactId = c.Id, Role = 'Decision Maker', IsPrimary = true);
    }

    @IsTest
    static void clonesShellAndRoles() {
        Opportunity src = [SELECT Id FROM Opportunity WHERE Name = 'Synthetic Opp' LIMIT 1];
        Test.startTest();
        Id shellId = OpportunityCloneService.cloneOpportunityShell(src.Id);
        Test.stopTest(); // forces Queueable execution

        Opportunity shell = [SELECT Name, StageName FROM Opportunity WHERE Id = :shellId];
        System.assertEquals('Synthetic Opp (Clone)', shell.Name);
        System.assertEquals('Prospecting', shell.StageName);
        Integer roleCount = [SELECT COUNT() FROM OpportunityContactRole WHERE OpportunityId = :shellId];
        System.assertEquals(1, roleCount, 'Queueable should clone the contact role');
    }

    @IsTest
    static void rejectsNullSource() {
        try {
            OpportunityCloneService.cloneOpportunityShell(null);
            System.assert(false, 'Expected CloneException');
        } catch (OpportunityCloneService.CloneException e) {
            System.assert(e.getMessage().contains('required'));
        }
    }
}
