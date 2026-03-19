@IsTest
private class EnterpriseCloudBundleSetupTest {

    @IsTest
    static void testRunCreatesProductsAndPricing() {
        Test.startTest();
        EnterpriseCloudBundleSetup.SetupResult result = EnterpriseCloudBundleSetup.run();
        Test.stopTest();

        System.assertEquals(true, result.success, 'Setup debe completarse sin error: ' + result.message);
        System.assertNotEquals(null, result.bundleProduct.Id, 'Bundle debe tener Id');
        System.assertNotEquals(null, result.analyticsProduct.Id, 'Analytics debe tener Id');
        System.assertNotEquals(null, result.apiProduct.Id, 'API debe tener Id');
        System.assertNotEquals(null, result.securityProduct.Id, 'Security debe tener Id');

        List<Product2> products = [
            SELECT Id, Name, ProductCode, Family, IsActive
            FROM Product2
            WHERE Family = 'Enterprise Cloud'
        ];
        System.assertEquals(4, products.size(), 'Deben existir 4 productos');

        for (Product2 p : products) {
            System.assertEquals(true, p.IsActive, 'Todos los productos deben estar activos');
        }
    }

    @IsTest
    static void testRunCreatesPricebookEntries() {
        Test.startTest();
        EnterpriseCloudBundleSetup.SetupResult result = EnterpriseCloudBundleSetup.run();
        Test.stopTest();

        System.assertEquals(true, result.success, result.message);
        System.assertEquals(8, result.pricebookEntries.size(),
            '8 PBE: 4 productos × 2 selling models (Term Monthly + Term Annual)');
    }

    @IsTest
    static void testRunIdempotent() {
        EnterpriseCloudBundleSetup.run();

        Test.startTest();
        EnterpriseCloudBundleSetup.SetupResult result = EnterpriseCloudBundleSetup.run();
        Test.stopTest();

        System.assertEquals(true, result.success, 'Segunda ejecución debe funcionar: ' + result.message);

        List<Product2> products = [
            SELECT Id FROM Product2 WHERE Family = 'Enterprise Cloud'
        ];
        System.assertEquals(4, products.size(), 'No deben duplicarse productos');
    }

    @IsTest
    static void testRunCreatesPriceAdjustmentSchedule() {
        Test.startTest();
        EnterpriseCloudBundleSetup.SetupResult result = EnterpriseCloudBundleSetup.run();
        Test.stopTest();

        System.assertEquals(true, result.success, result.message);

        List<PriceAdjustmentSchedule> schedules = [
            SELECT Id, Name FROM PriceAdjustmentSchedule
            WHERE Name = 'Enterprise Cloud Volume Discount'
        ];
        System.assertEquals(1, schedules.size(), 'Debe existir 1 schedule de ajuste de volumen');
    }
}
