/**
 * Create-or-update sync to an external billing system via Named Credential.
 * - No external ID on the Account  -> POST create, store returned ID.
 * - External ID already present    -> PATCH update with contact details.
 * Endpoint + auth live in the Named Credential "External_Billing_System"
 * (Setup), never in code. Field External_Account_Id__c is illustrative —
 * map it to your org's external-ID field.
 */
public with sharing class ExternalAccountService {

    public class SyncException extends Exception {}

    private static final String NAMED_CREDENTIAL = 'callout:External_Billing_System';

    public class AccountPayload {
        public String name;
        public String externalId;
        public String contactEmail;
        public AccountPayload(String name, String externalId, String contactEmail) {
            this.name = name; this.externalId = externalId; this.contactEmail = contactEmail;
        }
    }

    public class SyncResult {
        public Boolean created;
        public String externalId;
        public SyncResult(Boolean created, String externalId) {
            this.created = created; this.externalId = externalId;
        }
    }

    /**
     * Syncs one Account. Call from a Queueable/Batch or @future(callout=true)
     * in production so the UI transaction never blocks on the callout.
     */
    public static SyncResult syncAccount(Id accountId) {
        List<Account> accounts = [
            SELECT Id, Name, External_Account_Id__c
            FROM Account WHERE Id = :accountId WITH USER_MODE LIMIT 1
        ];
        if (accounts.isEmpty()) {
            throw new SyncException('Account not found or not accessible.');
        }
        Account acc = accounts[0];
        String contactEmail = primaryContactEmail(accountId);
        AccountPayload payload = new AccountPayload(acc.Name, acc.External_Account_Id__c, contactEmail);

        Boolean isCreate = String.isBlank(acc.External_Account_Id__c);
        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CREDENTIAL + '/accounts' + (isCreate ? '' : '/' + EncodingUtil.urlEncode(acc.External_Account_Id__c, 'UTF-8')));
        req.setMethod(isCreate ? 'POST' : 'PATCH');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));
        req.setTimeout(20000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new SyncException('External sync failed: HTTP ' + res.getStatusCode() + ' ' + res.getBody());
        }
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        String returnedId = (String) body.get('externalId');
        if (isCreate && String.isNotBlank(returnedId)) {
            update new Account(Id = acc.Id, External_Account_Id__c = returnedId);
            return new SyncResult(true, returnedId);
        }
        return new SyncResult(false, acc.External_Account_Id__c);
    }

    private static String primaryContactEmail(Id accountId) {
        List<Contact> contacts = [
            SELECT Email FROM Contact
            WHERE AccountId = :accountId AND Email != null
            WITH USER_MODE ORDER BY CreatedDate ASC LIMIT 1
        ];
        return contacts.isEmpty() ? null : contacts[0].Email;
    }
}
