@IsTest
private class ExternalAccountServiceTest {

    @IsTest
    static void createsWhenNoExternalId() {
        Account acc = new Account(Name = 'Synthetic Sync Account');
        insert acc;
        insert new Contact(FirstName = 'Jo', LastName = 'Example', AccountId = acc.Id, Email = 'jo@example.com');
        Test.setMock(HttpCalloutMock.class, new ExternalAccountMock());

        Test.startTest();
        ExternalAccountService.SyncResult result = ExternalAccountService.syncAccount(acc.Id);
        Test.stopTest();

        System.assertEquals(true, result.created);
        System.assertEquals('EXT-1001', result.externalId);
        Account after = [SELECT External_Account_Id__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals('EXT-1001', after.External_Account_Id__c);
    }

    @IsTest
    static void updatesWhenExternalIdExists() {
        Account acc = new Account(Name = 'Synthetic Sync Account 2', External_Account_Id__c = 'EXT-2002');
        insert acc;
        Test.setMock(HttpCalloutMock.class, new ExternalAccountMock());

        Test.startTest();
        ExternalAccountService.SyncResult result = ExternalAccountService.syncAccount(acc.Id);
        Test.stopTest();

        System.assertEquals(false, result.created);
        System.assertEquals('EXT-2002', result.externalId);
    }

    @IsTest
    static void throwsOnHttpError() {
        Account acc = new Account(Name = 'Synthetic Error Account');
        insert acc;
        ExternalAccountMock mock = new ExternalAccountMock();
        mock.statusCode = 500;
        Test.setMock(HttpCalloutMock.class, mock);
        try {
            ExternalAccountService.syncAccount(acc.Id);
            System.assert(false, 'Expected SyncException');
        } catch (ExternalAccountService.SyncException e) {
            System.assert(e.getMessage().contains('500'));
        }
    }
}
