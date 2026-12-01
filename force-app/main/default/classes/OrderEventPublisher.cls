/**
 * Publishes Order_Status__e Platform Events.
 * Publishers stay decoupled: downstream systems subscribe independently,
 * and a subscriber failure never rolls back the source transaction.
 */
public with sharing class OrderEventPublisher {

    public static Database.SaveResult publishStatus(Id orderId, String status) {
        if (orderId == null || String.isBlank(status)) {
            throw new IllegalArgumentException('orderId and status are required.');
        }
        Order_Status__e evt = new Order_Status__e(
            Order_Id__c = String.valueOf(orderId),
            Status__c = status
        );
        return EventBus.publish(evt);
    }

    /** Bulk publish with per-event results. */
    public static List<Database.SaveResult> publishStatuses(Map<Id, String> orderIdToStatus) {
        List<Order_Status__e> events = new List<Order_Status__e>();
        for (Id orderId : orderIdToStatus.keySet()) {
            events.add(new Order_Status__e(
                Order_Id__c = String.valueOf(orderId),
                Status__c = orderIdToStatus.get(orderId)
            ));
        }
        return EventBus.publish(events);
    }
}
