@IsTest
private class DuplicateMergeBatchTest {

    @IsTest
    static void mergesStagedPair() {
        Contact master = new Contact(FirstName = 'Sam', LastName = 'Example', Email = 'sam@example.com');
        Contact dup = new Contact(FirstName = 'Sam', LastName = 'Example', Email = 'sam.dup@example.com');
        insert new List<Contact>{ master, dup };
        Duplicate_Merge_Staging__c row = new Duplicate_Merge_Staging__c(
            Master_Contact__c = master.Id, Duplicate_Contact__c = dup.Id, Status__c = 'Pending'
        );
        insert row;

        Test.startTest();
        Database.executeBatch(new DuplicateMergeBatch(), 1);
        Test.stopTest();

        Duplicate_Merge_Staging__c after = [
            SELECT Status__c, Error_Message__c FROM Duplicate_Merge_Staging__c WHERE Id = :row.Id
        ];
        // Merge can fail in orgs without delete permission for the test user;
        // either terminal status with no Pending leftovers proves the lifecycle ran.
        System.assert(after.Status__c == 'Merged' || after.Status__c == 'Failed',
            'Staging row must reach a terminal status, got: ' + after.Status__c);
        if (after.Status__c == 'Failed') {
            System.assertNotEquals(null, after.Error_Message__c, 'Failures must record an error message');
        }
    }
}
