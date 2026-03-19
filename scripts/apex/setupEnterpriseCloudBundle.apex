/**
 * Script anónimo para configurar el bundle "Servicio de Software Enterprise Cloud"
 * en Revenue Cloud.
 *
 * Ejecutar con:
 *   sf apex run --file scripts/apex/setupEnterpriseCloudBundle.apex
 *
 * Este script:
 *   1. Crea los 4 productos (Bundle + 3 módulos)
 *   2. Crea los Pricebooks Standard y Premium
 *   3. Crea las entradas de precio (12 total)
 *   4. Crea los schedules de descuento por volumen
 *   5. Ejecuta un ejemplo de cálculo de precio
 *   6. Ejecuta un ejemplo de validación de configuración
 */

System.debug('══════════════════════════════════════════════════════════════');
System.debug('  SETUP: Servicio de Software Enterprise Cloud - Revenue Cloud');
System.debug('══════════════════════════════════════════════════════════════');

// ─── PASO 1: Crear productos, pricebooks y precios ───────────────────
System.debug('\n▶ Paso 1: Configurando catálogo de productos...');
EnterpriseCloudBundleSetup.SetupResult setup = EnterpriseCloudBundleSetup.run();

if (setup.success) {
    System.debug('✅ ' + setup.message);
    System.debug('   Bundle:    ' + setup.bundleProduct.Name + ' (Id: ' + setup.bundleProduct.Id + ')');
    System.debug('   Analytics: ' + setup.analyticsProduct.Name + ' (Id: ' + setup.analyticsProduct.Id + ')');
    System.debug('   API:       ' + setup.apiProduct.Name + ' (Id: ' + setup.apiProduct.Id + ')');
    System.debug('   Security:  ' + setup.securityProduct.Name + ' (Id: ' + setup.securityProduct.Id + ')');
} else {
    System.debug('❌ ERROR: ' + setup.message);
}

// ─── PASO 2: Verificar Custom Metadata desplegada ─────────────────────
System.debug('\n▶ Paso 2: Verificando Custom Metadata...');

List<Country_Tax_Rate__mdt> taxes = Country_Tax_Rate__mdt.getAll().values();
System.debug('   Tasas impositivas configuradas: ' + taxes.size());
for (Country_Tax_Rate__mdt t : taxes) {
    System.debug('   → ' + t.Country_Name__c + ' (' + t.Country_Code__c + '): '
        + t.Tax_Rate__c + '% ' + t.Tax_Name__c);
}

List<Volume_Discount_Tier__mdt> tiers = [
    SELECT Tier_Name__c, Min_Users__c, Max_Users__c, Discount_Percentage__c
    FROM Volume_Discount_Tier__mdt ORDER BY Min_Users__c
];
System.debug('   Niveles de descuento por volumen: ' + tiers.size());
for (Volume_Discount_Tier__mdt t : tiers) {
    String maxStr = t.Max_Users__c != null ? String.valueOf(t.Max_Users__c.intValue()) : '∞';
    System.debug('   → ' + t.Tier_Name__c + ': '
        + t.Min_Users__c.intValue() + '-' + maxStr + ' users = '
        + t.Discount_Percentage__c + '% descuento');
}

List<Promotion_Rule__mdt> promos = Promotion_Rule__mdt.getAll().values();
System.debug('   Reglas de promoción: ' + promos.size());
for (Promotion_Rule__mdt p : promos) {
    System.debug('   → ' + p.Promotion_Name__c + ': ' + p.Discount_Percentage__c + '% ('
        + p.Contract_Type__c + ') [' + (p.Is_Active__c ? 'ACTIVA' : 'INACTIVA') + ']');
}

// ─── PASO 3: Ejemplo de validación de configuración ──────────────────
System.debug('\n▶ Paso 3: Validando configuración de ejemplo...');

EnterpriseCloudConfigValidator.ConfigOption validConfig = new EnterpriseCloudConfigValidator.ConfigOption();
validConfig.includeAnalytics       = true;
validConfig.includeApiIntegration  = true;
validConfig.includeAdvancedSecurity = true;

EnterpriseCloudConfigValidator.ValidationResult validResult =
    EnterpriseCloudConfigValidator.validate(validConfig);
System.debug('   Config (Analytics+API+Security): '
    + (validResult.isValid ? '✅ VÁLIDA' : '❌ INVÁLIDA'));

EnterpriseCloudConfigValidator.ConfigOption invalidConfig = new EnterpriseCloudConfigValidator.ConfigOption();
invalidConfig.includeAnalytics       = false;
invalidConfig.includeApiIntegration  = true;
invalidConfig.includeAdvancedSecurity = false;

EnterpriseCloudConfigValidator.ValidationResult invalidResult =
    EnterpriseCloudConfigValidator.validate(invalidConfig);
System.debug('   Config (API sin Analytics): '
    + (invalidResult.isValid ? '✅ VÁLIDA' : '❌ INVÁLIDA (esperado)'));
for (String err : invalidResult.errors) {
    System.debug('   → Error: ' + err);
}

// ─── PASO 4: Ejemplo de cálculo de precio ─────────────────────────────
System.debug('\n▶ Paso 4: Calculando precio de ejemplo...');

EnterpriseCloudPricingService.PricingRequest req = new EnterpriseCloudPricingService.PricingRequest();
req.numberOfUsers          = 150;
req.subscriptionType       = 'Premium';
req.contractType           = 'Annual';
req.countryCode            = 'ES';
req.includeAnalytics       = true;
req.includeApiIntegration  = true;
req.includeAdvancedSecurity = true;

EnterpriseCloudPricingService.PricingResult pricing =
    EnterpriseCloudPricingService.calculatePrice(req);

System.debug('\n' + pricing.breakdown);

// ─── PASO 5: Ejemplo cotización mensual sin opcionales ─────────────────
System.debug('\n▶ Paso 5: Cotización básica (solo bundle, 30 usuarios, Standard, Monthly, US)...');

EnterpriseCloudPricingService.PricingRequest basicReq = new EnterpriseCloudPricingService.PricingRequest();
basicReq.numberOfUsers          = 30;
basicReq.subscriptionType       = 'Standard';
basicReq.contractType           = 'Monthly';
basicReq.countryCode            = 'US';
basicReq.includeAnalytics       = false;
basicReq.includeApiIntegration  = false;
basicReq.includeAdvancedSecurity = false;

EnterpriseCloudPricingService.PricingResult basicPricing =
    EnterpriseCloudPricingService.calculatePrice(basicReq);

System.debug('\n' + basicPricing.breakdown);

System.debug('\n══════════════════════════════════════════════════════════════');
System.debug('  ✅ SETUP COMPLETO - Enterprise Cloud listo para cotizaciones');
System.debug('══════════════════════════════════════════════════════════════');
