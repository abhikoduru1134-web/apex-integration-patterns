/**
 * Secure SOQL patterns: bind variables only, allow-listed dynamic fields.
 * NEVER concatenate user input into SOQL — that is SOQL injection.
 * WITH USER_MODE enforces CRUD/FLS for the running user.
 */
public with sharing class SecureAccountSearch {

    // Only these fields may ever be selected dynamically.
    private static final Set<String> ALLOWED_FIELDS = new Set<String>{
        'Id', 'Name', 'Industry', 'BillingCity', 'BillingState', 'CreatedDate'
    };

    /** Static SOQL with bind variable — preferred pattern. */
    public static List<Account> searchByName(String nameFragment) {
        String pattern = '%' + String.escapeSingleQuotes(nameFragment == null ? '' : nameFragment) + '%';
        return [
            SELECT Id, Name, Industry, BillingCity, BillingState
            FROM Account
            WHERE Name LIKE :pattern
            WITH USER_MODE
            ORDER BY Name ASC
            LIMIT 200
        ];
    }

    /**
     * Dynamic SOQL done safely: field list validated against allow-list,
     * values always bound. Throws on any non-allow-listed field.
     */
    public static List<Account> searchByIndustry(String industry, List<String> requestedFields) {
        List<String> safeFields = new List<String>();
        for (String f : requestedFields) {
            if (!ALLOWED_FIELDS.contains(f)) {
                throw new IllegalArgumentException('Field not allowed: ' + f);
            }
            safeFields.add(f);
        }
        if (safeFields.isEmpty()) safeFields.add('Id');
        String soql = 'SELECT ' + String.join(safeFields, ', ')
            + ' FROM Account WHERE Industry = :industry WITH USER_MODE LIMIT 200';
        return Database.query(soql);
    }
}
