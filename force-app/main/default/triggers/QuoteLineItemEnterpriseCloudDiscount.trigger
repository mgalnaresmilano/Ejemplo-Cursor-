trigger QuoteLineItemEnterpriseCloudDiscount on QuoteLineItem(before insert, before update) {
    EnterpriseCloudQuoteLineDiscount.applyFromTrigger(Trigger.new, Trigger.oldMap);
}
