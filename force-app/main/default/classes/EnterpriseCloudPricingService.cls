/**
 * Motor de precios para "Servicio de Software Enterprise Cloud".
 *
 * Calcula el precio total de una cotización considerando:
 *   1. Precio base según tipo de suscripción (Standard / Premium)
 *   2. Descuento por volumen (mismo % sobre bundle y cada módulo): 1–19 → 0 %, 20–79 → 10 %, 80+ → 30 %
 *   3. Promociones temporales solo para contratos anuales (Custom Metadata)
 *   4. Impuestos según el país del cliente (Custom Metadata)
 */
public with sharing class EnterpriseCloudPricingService {

    public class PricingRequest {
        @AuraEnabled public Integer numberOfUsers;
        @AuraEnabled public String subscriptionType;     // 'Standard' o 'Premium'
        @AuraEnabled public String contractType;          // 'Annual' o 'Monthly'
        @AuraEnabled public String countryCode;           // ISO alpha-2
        @AuraEnabled public Boolean includeAnalytics;
        @AuraEnabled public Boolean includeApiIntegration;
        @AuraEnabled public Boolean includeAdvancedSecurity;
    }

    public class PricingResult {
        @AuraEnabled public Decimal basePrice;
        @AuraEnabled public Decimal volumeDiscountPercent;
        @AuraEnabled public Decimal volumeDiscountAmount;
        @AuraEnabled public Decimal promotionDiscountPercent;
        @AuraEnabled public Decimal promotionDiscountAmount;
        @AuraEnabled public Decimal subtotal;
        @AuraEnabled public Decimal taxRate;
        @AuraEnabled public String  taxName;
        @AuraEnabled public Decimal taxAmount;
        @AuraEnabled public Decimal totalPrice;
        @AuraEnabled public Decimal pricePerUser;
        @AuraEnabled public Decimal annualTotal;
        @AuraEnabled public String  breakdown;
        @AuraEnabled public List<LineItem> lineItems;
    }

    public class LineItem {
        @AuraEnabled public String  productName;
        @AuraEnabled public Decimal unitPrice;
        @AuraEnabled public Integer quantity;
        @AuraEnabled public Decimal lineTotal;
        @AuraEnabled public Boolean isOptional;
        @AuraEnabled public Boolean isIncluded;
        /** Parte del dto. volumen que corresponde a esta línea (mismo % que el total) */
        @AuraEnabled public Decimal lineVolumeDiscountAmount;
        /** Línea tras dto. volumen (antes de promos e impuestos) */
        @AuraEnabled public Decimal lineSubtotalAfterVolume;
    }

    private static final Map<String, Map<String, Decimal>> PRICES = new Map<String, Map<String, Decimal>>{
        'Standard' => new Map<String, Decimal>{
            'Bundle'    => 50.00,
            'Analytics' => 20.00,
            'API'       => 15.00,
            'Security'  => 25.00
        },
        'Premium' => new Map<String, Decimal>{
            'Bundle'    => 80.00,
            'Analytics' => 30.00,
            'API'       => 25.00,
            'Security'  => 40.00
        }
    };

    @AuraEnabled
    public static PricingResult calculatePrice(PricingRequest request) {
        validateRequest(request);

        PricingResult result = new PricingResult();
        result.lineItems = new List<LineItem>();

        Map<String, Decimal> priceMap = PRICES.get(request.subscriptionType);
        if (priceMap == null) {
            throw new AuraHandledException(
                'Tipo de suscripción no válido: ' + request.subscriptionType
            );
        }

        addLineItem(result, 'Servicio Enterprise Cloud (Base)', priceMap.get('Bundle'),
            request.numberOfUsers, false, true);

        addLineItem(result, 'Módulo Analytics', priceMap.get('Analytics'),
            request.numberOfUsers, true, request.includeAnalytics);

        addLineItem(result, 'Módulo Integración API', priceMap.get('API'),
            request.numberOfUsers, true, request.includeApiIntegration);

        addLineItem(result, 'Módulo Seguridad Avanzada', priceMap.get('Security'),
            request.numberOfUsers, true, request.includeAdvancedSecurity);

        result.basePrice = 0;
        for (LineItem li : result.lineItems) {
            if (li.isIncluded) {
                result.basePrice += li.lineTotal;
            }
        }

        result.volumeDiscountPercent = getVolumeDiscount(request.numberOfUsers);
        result.volumeDiscountAmount  = result.basePrice * (result.volumeDiscountPercent / 100);
        Decimal pct = result.volumeDiscountPercent / 100;
        for (LineItem li : result.lineItems) {
            if (li.isIncluded) {
                li.lineVolumeDiscountAmount   = li.lineTotal * pct;
                li.lineSubtotalAfterVolume    = li.lineTotal - li.lineVolumeDiscountAmount;
            } else {
                li.lineVolumeDiscountAmount   = 0;
                li.lineSubtotalAfterVolume    = 0;
            }
        }
        Decimal afterVolume = result.basePrice - result.volumeDiscountAmount;

        result.promotionDiscountPercent = 0;
        result.promotionDiscountAmount  = 0;
        if (request.contractType == 'Annual') {
            result.promotionDiscountPercent = getPromotionDiscount(request.contractType);
            result.promotionDiscountAmount  = afterVolume * (result.promotionDiscountPercent / 100);
        }
        result.subtotal = afterVolume - result.promotionDiscountAmount;

        Country_Tax_Rate__mdt taxConfig = getTaxRate(request.countryCode);
        result.taxRate   = taxConfig != null ? taxConfig.Tax_Rate__c : 0;
        result.taxName   = taxConfig != null ? taxConfig.Tax_Name__c : 'N/A';
        result.taxAmount = result.subtotal * (result.taxRate / 100);

        result.totalPrice  = result.subtotal + result.taxAmount;
        result.pricePerUser = request.numberOfUsers > 0
            ? (result.totalPrice / request.numberOfUsers).setScale(2, RoundingMode.HALF_UP)
            : 0;

        result.annualTotal = request.contractType == 'Annual'
            ? result.totalPrice * 12
            : result.totalPrice;

        result.breakdown = buildBreakdown(request, result);

        return result;
    }

    private static void validateRequest(PricingRequest request) {
        if (request == null) {
            throw new AuraHandledException('La solicitud de precio no puede ser nula.');
        }
        if (request.numberOfUsers == null || request.numberOfUsers < 1) {
            throw new AuraHandledException('El número de usuarios debe ser al menos 1.');
        }
        if (String.isBlank(request.subscriptionType)) {
            throw new AuraHandledException('El tipo de suscripción es obligatorio.');
        }
        if (String.isBlank(request.contractType)) {
            throw new AuraHandledException('El tipo de contrato es obligatorio.');
        }

        if (request.includeApiIntegration == true && request.includeAnalytics != true) {
            throw new AuraHandledException(
                'No se puede activar Integración API sin el módulo Analytics. '
                + 'Active primero el módulo Analytics.'
            );
        }
    }

    private static void addLineItem(
        PricingResult result, String name, Decimal unitPrice,
        Integer qty, Boolean isOptional, Boolean isIncluded
    ) {
        LineItem li   = new LineItem();
        li.productName = name;
        li.unitPrice   = unitPrice;
        li.quantity    = qty;
        li.lineTotal   = unitPrice * qty;
        li.isOptional  = isOptional;
        li.isIncluded  = isIncluded;
        result.lineItems.add(li);
    }

    /**
     * % descuento por volumen (1–19 → 0, 20–79 → 10, 80+ → 30). Usado en quotes vía trigger.
     */
    public static Decimal getVolumeDiscountPercent(Integer numberOfUsers) {
        if (numberOfUsers == null || numberOfUsers < 1) {
            return 0;
        }
        return getVolumeDiscount(numberOfUsers);
    }

    /**
     * Tramos (Volume_Discount_Tier__mdt): mayor Min_Users que aplique gana (80+ > 20–79 > 1–19).
     */
    @TestVisible
    private static Decimal getVolumeDiscount(Integer numberOfUsers) {
        for (Volume_Discount_Tier__mdt tier : [
            SELECT Discount_Percentage__c, Min_Users__c, Max_Users__c
            FROM Volume_Discount_Tier__mdt
            ORDER BY Min_Users__c DESC
        ]) {
            Boolean inRange = numberOfUsers >= tier.Min_Users__c
                && (tier.Max_Users__c == null || numberOfUsers <= tier.Max_Users__c);
            if (inRange) {
                return tier.Discount_Percentage__c;
            }
        }
        return 0;
    }

    @TestVisible
    private static Decimal getPromotionDiscount(String contractType) {
        Decimal maxDiscount = 0;
        Date today = Date.today();

        for (Promotion_Rule__mdt promo : Promotion_Rule__mdt.getAll().values()) {
            if (promo.Is_Active__c != true) continue;
            if (promo.Contract_Type__c != contractType && promo.Contract_Type__c != 'Any') continue;

            Boolean inDateRange = true;
            if (promo.Start_Date__c != null && today < promo.Start_Date__c) inDateRange = false;
            if (promo.End_Date__c != null && today > promo.End_Date__c) inDateRange = false;

            if (inDateRange && promo.Discount_Percentage__c > maxDiscount) {
                maxDiscount = promo.Discount_Percentage__c;
            }
        }

        return maxDiscount;
    }

    @TestVisible
    private static Country_Tax_Rate__mdt getTaxRate(String countryCode) {
        if (String.isBlank(countryCode)) return null;

        for (Country_Tax_Rate__mdt tax : Country_Tax_Rate__mdt.getAll().values()) {
            if (tax.Country_Code__c == countryCode && tax.Is_Active__c == true) {
                return tax;
            }
        }
        return null;
    }

    private static String buildBreakdown(PricingRequest req, PricingResult res) {
        String nl = '\n';
        String b = '═══ COTIZACIÓN ENTERPRISE CLOUD ═══' + nl;
        b += 'Suscripción: ' + req.subscriptionType + ' | Contrato: ' + req.contractType + nl;
        b += 'Usuarios: ' + req.numberOfUsers + ' | País: ' + req.countryCode + nl;
        b += '───────────────────────────────────' + nl;

        for (LineItem li : res.lineItems) {
            String status = li.isIncluded ? '✓' : '✗';
            String optional = li.isOptional ? ' (opcional)' : ' (incluido)';
            b += status + ' ' + li.productName + optional + nl;
            if (li.isIncluded) {
                b += '  ' + li.unitPrice + ' €/user × ' + li.quantity + ' = '
                    + li.lineTotal + ' €/mes' + nl;
                if (res.volumeDiscountPercent > 0) {
                    b += '  → dto. volumen ' + res.volumeDiscountPercent + '% en línea: -'
                        + li.lineVolumeDiscountAmount + ' € → '
                        + li.lineSubtotalAfterVolume + ' €/mes' + nl;
                }
            }
        }

        b += '───────────────────────────────────' + nl;
        b += 'Precio base mensual:    ' + res.basePrice + ' €' + nl;

        if (res.volumeDiscountPercent > 0) {
            b += 'Dto. volumen total (' + res.volumeDiscountPercent + '%): -'
                + res.volumeDiscountAmount + ' €' + nl;
        }
        if (res.promotionDiscountPercent > 0) {
            b += 'Dto. promoción (' + res.promotionDiscountPercent + '%): -'
                + res.promotionDiscountAmount + ' €' + nl;
        }

        b += 'Subtotal:               ' + res.subtotal + ' €' + nl;

        if (res.taxRate > 0) {
            b += res.taxName + ' (' + res.taxRate + '%):       +'
                + res.taxAmount + ' €' + nl;
        }

        b += '═══════════════════════════════════' + nl;
        b += 'TOTAL MENSUAL:          ' + res.totalPrice + ' €' + nl;
        b += 'Precio por usuario:     ' + res.pricePerUser + ' €/user/mes' + nl;

        if (req.contractType == 'Annual') {
            b += 'TOTAL ANUAL:            ' + res.annualTotal + ' €' + nl;
        }

        return b;
    }
}
