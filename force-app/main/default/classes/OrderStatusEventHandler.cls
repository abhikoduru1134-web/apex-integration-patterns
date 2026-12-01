/**
 * Subscriber handler for Order_Status__e (invoked by OrderStatusEventTrigger).
 * Bulk-safe: collects IDs first, one SOQL, one DML.
 * Illustrative downstream action: stamp the Order with latest status.
 * Replace Order__c / Status__c with your org's objects/fields.
 */
public with sharing class OrderStatusEventHandler {

    public static void handle(List<Order_Status__e> events) {
        Map<Id, String> latestByOrder = new Map<Id, String>();
        for (Order_Status__e evt : events) {
            try {
                latestByOrder.put(Id.valueOf(evt.Order_Id__c), evt.Status__c);
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'Skipping event with bad Order_Id__c: ' + evt.Order_Id__c);
            }
        }
        if (latestByOrder.isEmpty()) return;

        List<Order> orders = [
            SELECT Id, Status FROM Order WHERE Id IN :latestByOrder.keySet() WITH USER_MODE
        ];
        for (Order o : orders) {
            o.Status = latestByOrder.get(o.Id);
        }
        // Partial success: one locked record should not lose the batch.
        Database.update(orders, false);
    }
}
