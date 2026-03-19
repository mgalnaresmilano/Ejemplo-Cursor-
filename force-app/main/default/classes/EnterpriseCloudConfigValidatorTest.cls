@IsTest
private class EnterpriseCloudConfigValidatorTest {

    private static EnterpriseCloudConfigValidator.ConfigOption buildConfig(
        Boolean analytics, Boolean api, Boolean security
    ) {
        EnterpriseCloudConfigValidator.ConfigOption cfg =
            new EnterpriseCloudConfigValidator.ConfigOption();
        cfg.includeAnalytics       = analytics;
        cfg.includeApiIntegration  = api;
        cfg.includeAdvancedSecurity = security;
        return cfg;
    }

    @IsTest
    static void testValidFullBundle() {
        EnterpriseCloudConfigValidator.ConfigOption cfg = buildConfig(true, true, true);

        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validate(cfg);
        Test.stopTest();

        System.assertEquals(true, result.isValid, 'Full bundle debe ser válido');
        System.assertEquals(0, result.errors.size(), 'No debe haber errores');
    }

    @IsTest
    static void testApiWithoutAnalyticsInvalid() {
        EnterpriseCloudConfigValidator.ConfigOption cfg = buildConfig(false, true, false);

        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validate(cfg);
        Test.stopTest();

        System.assertEquals(false, result.isValid, 'API sin Analytics no debe ser válido');
        System.assert(result.errors.size() > 0, 'Debe tener errores de dependencia');
        System.assert(result.errors[0].contains('Analytics'));
        System.assertEquals(false, result.adjustedConfig.includeApiIntegration,
            'Adjusted config debe desactivar API');
    }

    @IsTest
    static void testNoOptionalsShowsWarning() {
        EnterpriseCloudConfigValidator.ConfigOption cfg = buildConfig(false, false, false);

        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validate(cfg);
        Test.stopTest();

        System.assertEquals(true, result.isValid, 'Sin opcionales sigue siendo válido');
        System.assert(result.warnings.size() > 0, 'Debe tener warnings');
    }

    @IsTest
    static void testAutoCorrectActivatesAnalytics() {
        EnterpriseCloudConfigValidator.ConfigOption cfg = buildConfig(false, true, false);

        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validateAndAutoCorrect(cfg);
        Test.stopTest();

        System.assertEquals(true, result.isValid, 'Auto-corrección debe ser válida');
        System.assertEquals(true, result.adjustedConfig.includeAnalytics,
            'Auto-corrección debe activar Analytics');
        System.assert(result.warnings.size() > 0, 'Debe tener warning de auto-corrección');
    }

    @IsTest
    static void testNullConfigValidation() {
        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validate(null);
        Test.stopTest();

        System.assertEquals(false, result.isValid, 'Config nula no es válida');
        System.assert(result.errors.size() > 0);
    }

    @IsTest
    static void testNullConfigAutoCorrect() {
        Test.startTest();
        EnterpriseCloudConfigValidator.ValidationResult result =
            EnterpriseCloudConfigValidator.validateAndAutoCorrect(null);
        Test.stopTest();

        System.assertEquals(false, result.isValid);
    }

    @IsTest
    static void testValidateBatch() {
        List<EnterpriseCloudConfigValidator.ConfigOption> configs =
            new List<EnterpriseCloudConfigValidator.ConfigOption>();
        configs.add(buildConfig(true, true, true));
        configs.add(buildConfig(false, true, false));

        Test.startTest();
        List<EnterpriseCloudConfigValidator.ValidationResult> results =
            EnterpriseCloudConfigValidator.validateBatch(configs);
        Test.stopTest();

        System.assertEquals(2, results.size());
        System.assertEquals(true, results[0].isValid);
        System.assertEquals(false, results[1].isValid);
    }

    @IsTest
    static void testDependencyMatrix() {
        Test.startTest();
        Map<String, List<String>> matrix =
            EnterpriseCloudConfigValidator.getDependencyMatrix();
        Test.stopTest();

        System.assertEquals(3, matrix.size());
        System.assertEquals(0, matrix.get('Analytics').size());
        System.assertEquals(1, matrix.get('API Integration').size());
        System.assertEquals('Analytics', matrix.get('API Integration')[0]);
        System.assertEquals(0, matrix.get('Advanced Security').size());
    }

    @IsTest
    static void testRecommendedConfig() {
        Test.startTest();
        EnterpriseCloudConfigValidator.ConfigOption cfg =
            EnterpriseCloudConfigValidator.getRecommendedConfig();
        Test.stopTest();

        System.assertEquals(true, cfg.includeAnalytics);
        System.assertEquals(true, cfg.includeApiIntegration);
        System.assertEquals(true, cfg.includeAdvancedSecurity);
    }
}
