@IsTest
private class SecureAndBulkTest {

    @TestSetup
    static void setup() {
        Account a1 = new Account(Name = 'Synthetic Alpha', Industry = 'Technology', BillingCity = 'Austin');
        Account a2 = new Account(Name = 'Synthetic Beta', Industry = 'Technology', BillingCity = 'Dallas');
        insert new List<Account>{ a1, a2 };
        insert new List<Contact>{
            new Contact(FirstName = 'A', LastName = 'One', AccountId = a1.Id, Email = 'a.one@example.com'),
            new Contact(FirstName = 'B', LastName = 'Two', AccountId = a1.Id, Email = 'b.two@example.com'),
            new Contact(FirstName = 'C', LastName = 'Three', AccountId = a2.Id, Email = 'c.three@example.com')
        };
    }

    @IsTest
    static void searchByNameFindsSynthetic() {
        List<Account> results = SecureAccountSearch.searchByName('Synthetic Alpha');
        System.assertEquals(1, results.size());
    }

    @IsTest
    static void dynamicSearchRejectsBadField() {
        try {
            SecureAccountSearch.searchByIndustry('Technology', new List<String>{ 'Id', 'Secret_Field__c' });
            System.assert(false, 'Expected IllegalArgumentException for non-allow-listed field');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('not allowed'));
        }
    }

    @IsTest
    static void bulkGroupingWorks() {
        Set<Id> ids = new Map<Id, Account>([SELECT Id FROM Account WHERE Name LIKE 'Synthetic%']).keySet();
        Map<Id, List<Contact>> grouped = BulkSafeExamples.contactsByAccount(ids);
        Integer total = 0;
        for (List<Contact> cs : grouped.values()) total += cs.size();
        System.assertEquals(3, total);
    }

    @IsTest
    static void publishEventSucceeds() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Synthetic Alpha' LIMIT 1];
        // Use Account Id as a stand-in order identifier for publish-only coverage.
        Database.SaveResult sr = OrderEventPublisher.publishStatus(acc.Id, 'Activated');
        System.assertEquals(true, sr.isSuccess());
    }
}
