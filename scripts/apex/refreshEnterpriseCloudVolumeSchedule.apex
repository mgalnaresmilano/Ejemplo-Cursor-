// Elimina el schedule antiguo de volumen y recrea tiers desde Custom Metadata.
// Útil tras cambiar Volume_Discount_Tier__mdt (p. ej. 20→10%, 80→30%).
// sf apex run --file scripts/apex/refreshEnterpriseCloudVolumeSchedule.apex
List<PriceAdjustmentSchedule> oldSched = [
    SELECT Id FROM PriceAdjustmentSchedule WHERE Name = 'Enterprise Cloud Volume Discount' LIMIT 5
];
if (!oldSched.isEmpty()) {
    delete oldSched;
}
PriceAdjustmentSchedule volumeSchedule = new PriceAdjustmentSchedule(
    Name             = 'Enterprise Cloud Volume Discount',
    Description      = '1–19 usuarios 0%; 20–79 10%; 80+ 30%',
    AdjustmentMethod = 'Range'
);
insert volumeSchedule;
List<PriceAdjustmentTier> tiers = new List<PriceAdjustmentTier>();
for (Volume_Discount_Tier__mdt tier : [
    SELECT Min_Users__c, Max_Users__c, Discount_Percentage__c
    FROM Volume_Discount_Tier__mdt ORDER BY Min_Users__c ASC
]) {
    tiers.add(new PriceAdjustmentTier(
        PriceAdjustmentScheduleId = volumeSchedule.Id,
        TierType       = 'AdjustmentPercentage',
        LowerBound     = tier.Min_Users__c,
        UpperBound     = tier.Max_Users__c,
        TierValue      = -tier.Discount_Percentage__c
    ));
}
insert tiers;
System.debug('Schedule recreado con ' + tiers.size() + ' tiers');
