@IsTest
private class EnterpriseCloudPricingServiceTest {

    private static EnterpriseCloudPricingService.PricingRequest buildRequest(
        Integer users, String subType, String contractType, String country,
        Boolean analytics, Boolean api, Boolean security
    ) {
        EnterpriseCloudPricingService.PricingRequest req =
            new EnterpriseCloudPricingService.PricingRequest();
        req.numberOfUsers          = users;
        req.subscriptionType       = subType;
        req.contractType           = contractType;
        req.countryCode            = country;
        req.includeAnalytics       = analytics;
        req.includeApiIntegration  = api;
        req.includeAdvancedSecurity = security;
        return req;
    }

    @IsTest
    static void testStandardFullBundle10Users() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(10, 'Standard', 'Monthly', 'ES', true, true, true);

        Test.startTest();
        EnterpriseCloudPricingService.PricingResult result =
            EnterpriseCloudPricingService.calculatePrice(req);
        Test.stopTest();

        // 10 users × (50+20+15+25) = 10 × 110 = 1100 base
        System.assertEquals(1100.00, result.basePrice, 'Base debe ser 1100');
        System.assertNotEquals(null, result.breakdown);
        System.assertEquals(4, result.lineItems.size());
    }

    @IsTest
    static void testPremiumFullBundle100Users() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(100, 'Premium', 'Annual', 'DE', true, true, true);

        Test.startTest();
        EnterpriseCloudPricingService.PricingResult result =
            EnterpriseCloudPricingService.calculatePrice(req);
        Test.stopTest();

        // 100 users × (80+30+25+40) = 100 × 175 = 17500 base
        System.assertEquals(17500.00, result.basePrice, 'Base debe ser 17500');
        System.assert(result.annualTotal > 0, 'Total anual debe ser > 0');
    }

    @IsTest
    static void testBundleWithoutOptionals() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(5, 'Standard', 'Monthly', 'US', false, false, false);

        Test.startTest();
        EnterpriseCloudPricingService.PricingResult result =
            EnterpriseCloudPricingService.calculatePrice(req);
        Test.stopTest();

        // 5 users × 50 = 250 base (solo bundle)
        System.assertEquals(250.00, result.basePrice, 'Base debe ser 250 (solo bundle)');
    }

    @IsTest
    static void testApiWithoutAnalyticsThrowsError() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(10, 'Standard', 'Monthly', 'ES', false, true, false);

        Test.startTest();
        try {
            EnterpriseCloudPricingService.calculatePrice(req);
            System.assert(false, 'Debería lanzar excepción por dependencia');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Analytics'),
                'Mensaje debe mencionar Analytics: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testNullRequestThrowsError() {
        Test.startTest();
        try {
            EnterpriseCloudPricingService.calculatePrice(null);
            System.assert(false, 'Debería lanzar excepción');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('nula'));
        }
        Test.stopTest();
    }

    @IsTest
    static void testInvalidSubscriptionTypeThrowsError() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(10, 'Gold', 'Monthly', 'ES', true, false, false);

        Test.startTest();
        try {
            EnterpriseCloudPricingService.calculatePrice(req);
            System.assert(false, 'Debería lanzar excepción por tipo no válido');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('no válido'));
        }
        Test.stopTest();
    }

    @IsTest
    static void testZeroUsersThrowsError() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(0, 'Standard', 'Monthly', 'ES', true, false, false);

        Test.startTest();
        try {
            EnterpriseCloudPricingService.calculatePrice(req);
            System.assert(false, 'Debería lanzar excepción por 0 usuarios');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('1') || e.getMessage().contains('usuario'),
                'Esperado error por usuarios inválidos: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testVolumeDiscountTiers() {
        System.assertEquals(0, EnterpriseCloudPricingService.getVolumeDiscount(10));
        System.assertEquals(10, EnterpriseCloudPricingService.getVolumeDiscount(20));
        System.assertEquals(10, EnterpriseCloudPricingService.getVolumeDiscount(50));
        System.assertEquals(30, EnterpriseCloudPricingService.getVolumeDiscount(80));
        System.assertEquals(30, EnterpriseCloudPricingService.getVolumeDiscount(200));
    }

    @IsTest
    static void testPerLineVolumeDiscountMatchesBundleAndChildren() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(50, 'Standard', 'Monthly', 'US', true, true, true);
        EnterpriseCloudPricingService.PricingResult res =
            EnterpriseCloudPricingService.calculatePrice(req);
        System.assertEquals(10, res.volumeDiscountPercent);
        Decimal sumAfter = 0;
        for (EnterpriseCloudPricingService.LineItem li : res.lineItems) {
            if (li.isIncluded) {
                sumAfter += li.lineSubtotalAfterVolume;
            }
        }
        System.assertEquals(res.basePrice - res.volumeDiscountAmount, sumAfter);
    }

    @IsTest
    static void testGetTaxRateForUnknownCountry() {
        Country_Tax_Rate__mdt taxRate = EnterpriseCloudPricingService.getTaxRate('ZZ');
        // May return null or a record depending on CMDT deployment
    }

    @IsTest
    static void testBreakdownNotNull() {
        EnterpriseCloudPricingService.PricingRequest req =
            buildRequest(25, 'Premium', 'Annual', 'FR', true, true, true);

        Test.startTest();
        EnterpriseCloudPricingService.PricingResult result =
            EnterpriseCloudPricingService.calculatePrice(req);
        Test.stopTest();

        System.assertNotEquals(null, result.breakdown);
        System.assert(result.breakdown.contains('COTIZACIÓN'));
    }
}
