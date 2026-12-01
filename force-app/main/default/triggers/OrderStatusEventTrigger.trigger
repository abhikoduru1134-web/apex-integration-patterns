trigger OrderStatusEventTrigger on Order_Status__e (after insert) {
    OrderStatusEventHandler.handle(Trigger.new);
}
