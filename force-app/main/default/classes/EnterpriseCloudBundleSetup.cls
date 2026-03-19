/**
 * Configura el catálogo de productos Revenue Cloud para el bundle
 * "Servicio de Software Enterprise Cloud".
 *
 * Crea Product2 (padre + hijos), entradas de Pricebook, relaciones de bundle
 * y reglas de ajuste de precio por volumen.
 *
 * Uso: EnterpriseCloudBundleSetup.run();
 */
public with sharing class EnterpriseCloudBundleSetup {

    private static final String BUNDLE_NAME     = 'Servicio de Software Enterprise Cloud';
    private static final String ANALYTICS_NAME   = 'Módulo Analytics';
    private static final String API_NAME         = 'Módulo Integración API';
    private static final String SECURITY_NAME    = 'Módulo Seguridad Avanzada';
    private static final String PRODUCT_FAMILY   = 'Enterprise Cloud';

    /** Imágenes catálogo (estilo tech / QuantumBit): URLs HTTPS cuadradas para DisplayUrl */
    private static final String IMG_BUNDLE =
        'https://images.unsplash.com/photo-1544197150-b99a580bb7a8?w=400&h=400&fit=crop&q=80';
    private static final String IMG_ANALYTICS =
        'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=400&h=400&fit=crop&q=80';
    private static final String IMG_API =
        'https://images.unsplash.com/photo-1555949963-ff9fe0c870eb?w=400&h=400&fit=crop&q=80';
    private static final String IMG_SECURITY =
        'https://images.unsplash.com/photo-1563013544-824ae1b704d3?w=400&h=400&fit=crop&q=80';

    public class SetupResult {
        public Product2 bundleProduct;
        public Product2 analyticsProduct;
        public Product2 apiProduct;
        public Product2 securityProduct;
        public Pricebook2 standardPricebook;
        public Pricebook2 premiumPricebook;
        public List<PricebookEntry> pricebookEntries;
        public Integer childComponentsCreated;
        public Boolean success;
        public String message;
    }

    @AuraEnabled
    public static SetupResult run() {
        SetupResult result = new SetupResult();
        Savepoint sp = Database.setSavepoint();

        try {
            cleanExistingData();

            Map<String, Product2> products = createProducts();
            result.bundleProduct    = products.get('bundle');
            result.analyticsProduct = products.get('analytics');
            result.apiProduct       = products.get('api');
            result.securityProduct  = products.get('security');

            createSellingModelOptions(products);

            result.pricebookEntries = createPricebookEntries(products);

            createBundleStructure(products);
            result.childComponentsCreated = 3;

            createProductCatalogEntry(products);

            createPriceAdjustmentSchedules();

            result.success = true;
            result.message = 'Bundle "' + BUNDLE_NAME + '" configurado correctamente con '
                + result.pricebookEntries.size() + ' entradas de precio y '
                + result.childComponentsCreated + ' child products vinculados.';
        } catch (Exception e) {
            Database.rollback(sp);
            result.success = false;
            result.message = 'Error en setup: ' + e.getMessage() + ' | ' + e.getStackTraceString();
        }

        return result;
    }

    /**
     * Asigna DisplayUrl (imagen catálogo) a los 4 productos Enterprise Cloud ya existentes.
     * Ejecutar: EnterpriseCloudBundleSetup.applyProductImagesToExistingProducts();
     */
    @AuraEnabled
    public static void applyProductImagesToExistingProducts() {
        Map<String, String> codeToUrl = new Map<String, String>{
            'EC-BUNDLE-001'    => IMG_BUNDLE,
            'EC-ANALYTICS-001' => IMG_ANALYTICS,
            'EC-API-001'       => IMG_API,
            'EC-SECURITY-001'  => IMG_SECURITY
        };
        List<Product2> prods = [
            SELECT Id, ProductCode FROM Product2
            WHERE ProductCode IN :codeToUrl.keySet()
        ];
        for (Product2 p : prods) {
            p.DisplayUrl = codeToUrl.get(p.ProductCode);
        }
        if (!prods.isEmpty()) {
            update prods;
        }
    }

    private static void cleanExistingData() {
        List<Id> productIds = new List<Id>();
        for (Product2 p : [SELECT Id FROM Product2 WHERE Family = :PRODUCT_FAMILY LIMIT 200]) {
            productIds.add(p.Id);
        }

        if (!productIds.isEmpty()) {
            List<ProductRelatedComponent> existingComps = [
                SELECT Id FROM ProductRelatedComponent
                WHERE ParentProductId IN :productIds OR ChildProductId IN :productIds
                LIMIT 200
            ];
            if (!existingComps.isEmpty()) {
                delete existingComps;
            }

            List<ProductComponentGroup> existingGroups = [
                SELECT Id FROM ProductComponentGroup
                WHERE ParentProductId IN :productIds
                LIMIT 200
            ];
            if (!existingGroups.isEmpty()) {
                delete existingGroups;
            }

            List<ProductCategoryProduct> existingCatProds = [
                SELECT Id FROM ProductCategoryProduct
                WHERE ProductId IN :productIds
                LIMIT 200
            ];
            if (!existingCatProds.isEmpty()) {
                delete existingCatProds;
            }

            List<PricebookEntry> existingPBEs = [
                SELECT Id FROM PricebookEntry
                WHERE Product2Id IN :productIds
                LIMIT 200
            ];
            if (!existingPBEs.isEmpty()) {
                delete existingPBEs;
            }

            List<ProductSellingModelOption> existingPSMO = [
                SELECT Id FROM ProductSellingModelOption
                WHERE Product2Id IN :productIds
                LIMIT 200
            ];
            if (!existingPSMO.isEmpty()) {
                delete existingPSMO;
            }
        }

        List<PriceAdjustmentSchedule> existingSchedules = [
            SELECT Id FROM PriceAdjustmentSchedule
            WHERE Name LIKE '%Enterprise Cloud%'
            LIMIT 200
        ];
        if (!existingSchedules.isEmpty()) {
            delete existingSchedules;
        }

        if (!productIds.isEmpty()) {
            delete [SELECT Id FROM Product2 WHERE Id IN :productIds];
        }

        List<Pricebook2> customPBs = [
            SELECT Id FROM Pricebook2
            WHERE Name IN ('Enterprise Cloud Standard', 'Enterprise Cloud Premium')
            AND IsStandard = false
            LIMIT 10
        ];
        if (!customPBs.isEmpty()) {
            delete customPBs;
        }

        List<ProductCategory> existingCats = [
            SELECT Id FROM ProductCategory
            WHERE Name = 'Enterprise Cloud Software'
            LIMIT 5
        ];
        if (!existingCats.isEmpty()) {
            delete existingCats;
        }
    }

    private static Map<String, Product2> createProducts() {
        List<TaxPolicy> tps = [SELECT Id FROM TaxPolicy LIMIT 1];
        List<BillingPolicy> bps = [SELECT Id FROM BillingPolicy LIMIT 1];
        Id taxPolicyId     = tps.isEmpty() ? null : tps[0].Id;
        Id billingPolicyId = bps.isEmpty() ? null : bps[0].Id;

        Product2 bundle = new Product2(
            Name                 = BUNDLE_NAME,
            ProductCode          = 'EC-BUNDLE-001',
            Family               = PRODUCT_FAMILY,
            Type                 = 'Bundle',
            ConfigureDuringSale  = 'Allowed',
            DecompositionScope   = 'OrderLineItem',
            Description          = 'Servicio de software Enterprise Cloud. Bundle principal que incluye '
                + 'módulos de Analytics, Integración API y Seguridad Avanzada.',
            IsActive             = true,
            StockKeepingUnit     = 'EC-BUNDLE',
            DisplayUrl           = IMG_BUNDLE
        );
        if (taxPolicyId != null) {
            bundle.TaxPolicyId = taxPolicyId;
        }
        if (billingPolicyId != null) {
            bundle.BillingPolicyId = billingPolicyId;
        }

        Product2 analytics = new Product2(
            Name             = ANALYTICS_NAME,
            ProductCode      = 'EC-ANALYTICS-001',
            Family           = PRODUCT_FAMILY,
            Description      = 'Módulo de Analytics avanzado: dashboards, reportes en tiempo real, '
                + 'análisis predictivo y exportación de datos.',
            IsActive         = true,
            StockKeepingUnit = 'EC-ANALYTICS',
            DisplayUrl       = IMG_ANALYTICS
        );
        if (taxPolicyId != null) {
            analytics.TaxPolicyId = taxPolicyId;
        }
        if (billingPolicyId != null) {
            analytics.BillingPolicyId = billingPolicyId;
        }

        Product2 api = new Product2(
            Name             = API_NAME,
            ProductCode      = 'EC-API-001',
            Family           = PRODUCT_FAMILY,
            Description      = 'Módulo de Integración API: conectores REST/SOAP, webhooks, '
                + 'middleware y gestión de endpoints. Requiere módulo Analytics activo.',
            IsActive         = true,
            StockKeepingUnit = 'EC-API',
            DisplayUrl       = IMG_API
        );
        if (taxPolicyId != null) {
            api.TaxPolicyId = taxPolicyId;
        }
        if (billingPolicyId != null) {
            api.BillingPolicyId = billingPolicyId;
        }

        Product2 security = new Product2(
            Name             = SECURITY_NAME,
            ProductCode      = 'EC-SECURITY-001',
            Family           = PRODUCT_FAMILY,
            Description      = 'Módulo de Seguridad Avanzada: SSO, MFA, cifrado AES-256, '
                + 'auditoría de acceso y cumplimiento GDPR/SOC2.',
            IsActive         = true,
            StockKeepingUnit = 'EC-SECURITY',
            DisplayUrl       = IMG_SECURITY
        );
        if (taxPolicyId != null) {
            security.TaxPolicyId = taxPolicyId;
        }
        if (billingPolicyId != null) {
            security.BillingPolicyId = billingPolicyId;
        }

        List<Product2> allProducts = new List<Product2>{ bundle, analytics, api, security };
        insert allProducts;

        return new Map<String, Product2>{
            'bundle'    => bundle,
            'analytics' => analytics,
            'api'       => api,
            'security'  => security
        };
    }

    private static Map<String, Pricebook2> createPricebooks() {
        Id stdPbId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;

        Pricebook2 standardPB = new Pricebook2(
            Name        = 'Enterprise Cloud Standard',
            Description = 'Lista de precios para suscripción Standard del Enterprise Cloud',
            IsActive    = true
        );

        Pricebook2 premiumPB = new Pricebook2(
            Name        = 'Enterprise Cloud Premium',
            Description = 'Lista de precios para suscripción Premium del Enterprise Cloud',
            IsActive    = true
        );

        insert new List<Pricebook2>{ standardPB, premiumPB };

        return new Map<String, Pricebook2>{
            'std_system' => new Pricebook2(Id = stdPbId),
            'standard'   => standardPB,
            'premium'    => premiumPB
        };
    }

    /**
     * Precios base por usuario/mes:
     *   Standard (Term Monthly):  Bundle 50, Analytics 20, API 15, Security 25
     *   Premium  (Term Annual):   Bundle 80, Analytics 30, API 25, Security 40
     *
     * Cada PricebookEntry se vincula a un ProductSellingModel para que
     * Revenue Cloud pueda resolver el pricing y no dé error de PricingModel null.
     */
    private static List<PricebookEntry> createPricebookEntries(
        Map<String, Product2> products
    ) {
        Id stdPbId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;

        ProductSellingModel termAnnual = [
            SELECT Id FROM ProductSellingModel WHERE Name = 'Term Annual' LIMIT 1
        ];
        ProductSellingModel termMonthly = [
            SELECT Id FROM ProductSellingModel WHERE Name = 'Term Monthly' LIMIT 1
        ];

        Map<String, Decimal> monthlyPrices = new Map<String, Decimal>{
            'bundle'    => 50.00,
            'analytics' => 20.00,
            'api'       => 15.00,
            'security'  => 25.00
        };

        Map<String, Decimal> annualPrices = new Map<String, Decimal>{
            'bundle'    => 80.00,
            'analytics' => 30.00,
            'api'       => 25.00,
            'security'  => 40.00
        };

        List<PricebookEntry> stdEntries = new List<PricebookEntry>();
        for (String key : products.keySet()) {
            stdEntries.add(new PricebookEntry(
                Pricebook2Id          = stdPbId,
                Product2Id            = products.get(key).Id,
                ProductSellingModelId = termMonthly.Id,
                UnitPrice             = monthlyPrices.get(key),
                IsActive              = true
            ));
            stdEntries.add(new PricebookEntry(
                Pricebook2Id          = stdPbId,
                Product2Id            = products.get(key).Id,
                ProductSellingModelId = termAnnual.Id,
                UnitPrice             = annualPrices.get(key),
                IsActive              = true
            ));
        }
        insert stdEntries;

        return stdEntries;
    }

    /**
     * Crea schedules de ajuste de precio (descuentos por volumen)
     * usando el objeto estándar PriceAdjustmentSchedule de Revenue Cloud.
     */
    private static void createPriceAdjustmentSchedules() {
        PriceAdjustmentSchedule volumeSchedule = new PriceAdjustmentSchedule(
            Name             = 'Enterprise Cloud Volume Discount',
            Description      = '1–19 usuarios 0%; 20–79 usuarios 10%; 80+ usuarios 30% (mismo % bundle e hijos)',
            AdjustmentMethod = 'Range'
        );
        insert volumeSchedule;

        List<PriceAdjustmentTier> tiers = new List<PriceAdjustmentTier>();

        for (Volume_Discount_Tier__mdt tier : [
            SELECT Tier_Name__c, Min_Users__c, Max_Users__c, Discount_Percentage__c
            FROM Volume_Discount_Tier__mdt
            ORDER BY Min_Users__c ASC
        ]) {
            PriceAdjustmentTier pat = new PriceAdjustmentTier(
                PriceAdjustmentScheduleId = volumeSchedule.Id,
                TierType       = 'AdjustmentPercentage',
                LowerBound     = tier.Min_Users__c,
                UpperBound     = tier.Max_Users__c,
                TierValue = -tier.Discount_Percentage__c
            );
            tiers.add(pat);
        }

        if (!tiers.isEmpty()) {
            insert tiers;
        }
    }

    /**
     * Crea la estructura de bundle en Revenue Cloud:
     *   - ProductComponentGroup: agrupa los módulos opcionales
     *   - ProductRelatedComponent: vincula cada child product al bundle parent
     *
     * Usa el ProductRelationshipType "Bundle to Bundle Component Relationship"
     * que ya existe en el org.
     */
    private static void createBundleStructure(Map<String, Product2> products) {
        ProductRelationshipType bundleRelType = [
            SELECT Id FROM ProductRelationshipType
            WHERE MainProductRoleCat = 'Bundle'
            AND AssociatedProductRoleCat = 'BundleComponent'
            LIMIT 1
        ];

        Id parentId = products.get('bundle').Id;

        ProductComponentGroup analyticsGroup = new ProductComponentGroup(
            Name = 'Analytics', ParentProductId = parentId, Sequence = 1
        );
        ProductComponentGroup apiGroup = new ProductComponentGroup(
            Name = 'Integración API', ParentProductId = parentId, Sequence = 2
        );
        ProductComponentGroup securityGroup = new ProductComponentGroup(
            Name = 'Seguridad Avanzada', ParentProductId = parentId, Sequence = 3
        );
        insert new List<ProductComponentGroup>{ analyticsGroup, apiGroup, securityGroup };

        List<ProductRelatedComponent> components = new List<ProductRelatedComponent>();

        components.add(new ProductRelatedComponent(
            ParentProductId            = parentId,
            ChildProductId             = products.get('analytics').Id,
            ProductRelationshipTypeId  = bundleRelType.Id,
            ProductComponentGroupId    = analyticsGroup.Id,
            IsComponentRequired        = false,
            IsDefaultComponent         = true,
            IsQuantityEditable         = true,
            DoesBundlePriceIncludeChild = false,
            Quantity                   = 1,
            Sequence                   = 1
        ));

        components.add(new ProductRelatedComponent(
            ParentProductId            = parentId,
            ChildProductId             = products.get('api').Id,
            ProductRelationshipTypeId  = bundleRelType.Id,
            ProductComponentGroupId    = apiGroup.Id,
            IsComponentRequired        = false,
            IsDefaultComponent         = true,
            IsQuantityEditable         = true,
            DoesBundlePriceIncludeChild = false,
            Quantity                   = 1,
            Sequence                   = 1
        ));

        components.add(new ProductRelatedComponent(
            ParentProductId            = parentId,
            ChildProductId             = products.get('security').Id,
            ProductRelationshipTypeId  = bundleRelType.Id,
            ProductComponentGroupId    = securityGroup.Id,
            IsComponentRequired        = false,
            IsDefaultComponent         = true,
            IsQuantityEditable         = true,
            DoesBundlePriceIncludeChild = false,
            Quantity                   = 1,
            Sequence                   = 1
        ));

        insert components;
    }

    /**
     * Asigna productos a categorías del catálogo:
     *   - Bundle padre → categoría "Bundle" (ya existente)
     *   - Child products → categoría "Enterprise Cloud Software" (nueva)
     */
    private static void createProductCatalogEntry(Map<String, Product2> products) {
        List<ProductCatalog> catalogs = [
            SELECT Id FROM ProductCatalog
            WHERE Name = 'QuantumBit Software'
            LIMIT 1
        ];
        if (catalogs.isEmpty()) {
            return;
        }

        ProductCategory bundleCategory = [
            SELECT Id FROM ProductCategory WHERE Name = 'Bundle' LIMIT 1
        ];

        insert new ProductCategoryProduct(
            ProductCategoryId = bundleCategory.Id,
            ProductId         = products.get('bundle').Id
        );

        ProductCategory childCategory = new ProductCategory(
            Name       = 'Enterprise Cloud Software',
            CatalogId  = catalogs[0].Id
        );
        insert childCategory;

        List<ProductCategoryProduct> childCatProducts = new List<ProductCategoryProduct>();
        for (String key : new List<String>{ 'analytics', 'api', 'security' }) {
            childCatProducts.add(new ProductCategoryProduct(
                ProductCategoryId = childCategory.Id,
                ProductId         = products.get(key).Id
            ));
        }
        insert childCatProducts;
    }

    /**
     * Vincula cada producto a ProductSellingModel(s) para que:
     *   - La ruedecita de configuración esté activa (azul) en el catálogo
     *   - Se pueda añadir a quotes sin error de PricingModel null
     *
     * Usa los modelos "Term Annual" y "Term Monthly" ya existentes en el org.
     */
    private static void createSellingModelOptions(Map<String, Product2> products) {
        ProductSellingModel termAnnual = [
            SELECT Id FROM ProductSellingModel
            WHERE Name = 'Term Annual' AND Status = 'Active'
            LIMIT 1
        ];
        ProductSellingModel termMonthly = [
            SELECT Id FROM ProductSellingModel
            WHERE Name = 'Term Monthly' AND Status = 'Active'
            LIMIT 1
        ];

        List<ProductSellingModelOption> options = new List<ProductSellingModelOption>();

        for (Product2 p : products.values()) {
            options.add(new ProductSellingModelOption(
                Product2Id            = p.Id,
                ProductSellingModelId = termAnnual.Id
            ));
            options.add(new ProductSellingModelOption(
                Product2Id            = p.Id,
                ProductSellingModelId = termMonthly.Id
            ));
        }

        insert options;
    }
}
