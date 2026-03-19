/**
 * Validador de configuración del bundle Enterprise Cloud.
 *
 * Reglas de negocio:
 *   - No se puede activar Integración API sin Analytics.
 *   - El bundle principal (base) siempre está activo.
 *   - Al desactivar Analytics, se desactiva automáticamente Integración API.
 *
 * Se integra con Revenue Cloud Product Configuration Rules y puede
 * invocarse desde Flows, LWC o directamente desde Apex.
 */
public with sharing class EnterpriseCloudConfigValidator {

    public class ConfigOption {
        @AuraEnabled public Boolean includeAnalytics       { get; set; }
        @AuraEnabled public Boolean includeApiIntegration   { get; set; }
        @AuraEnabled public Boolean includeAdvancedSecurity { get; set; }
    }

    public class ValidationResult {
        @AuraEnabled public Boolean isValid;
        @AuraEnabled public List<String> errors;
        @AuraEnabled public List<String> warnings;
        @AuraEnabled public ConfigOption adjustedConfig;
    }

    @AuraEnabled
    public static ValidationResult validate(ConfigOption config) {
        ValidationResult result = new ValidationResult();
        result.errors   = new List<String>();
        result.warnings = new List<String>();
        result.adjustedConfig = config.clone();

        if (config == null) {
            result.isValid = false;
            result.errors.add('La configuración no puede ser nula.');
            return result;
        }

        if (config.includeApiIntegration == true && config.includeAnalytics != true) {
            result.errors.add(
                'DEPENDENCIA: El módulo Integración API requiere que el módulo Analytics '
                + 'esté activo. Active Analytics primero o desactive Integración API.'
            );
            result.adjustedConfig.includeApiIntegration = false;
            result.warnings.add(
                'Se ha desactivado automáticamente Integración API por falta de dependencia.'
            );
        }

        if (config.includeAnalytics != true && config.includeApiIntegration != true
            && config.includeAdvancedSecurity != true) {
            result.warnings.add(
                'No se ha seleccionado ningún módulo opcional. El bundle solo incluirá '
                + 'el servicio base Enterprise Cloud.'
            );
        }

        result.isValid = result.errors.isEmpty();
        return result;
    }

    /**
     * Valida y auto-corrige la configuración: si falta Analytics pero se pidió API,
     * fuerza la activación de Analytics en lugar de rechazar.
     */
    @AuraEnabled
    public static ValidationResult validateAndAutoCorrect(ConfigOption config) {
        ValidationResult result = new ValidationResult();
        result.errors   = new List<String>();
        result.warnings = new List<String>();
        result.adjustedConfig = config.clone();

        if (config == null) {
            result.isValid = false;
            result.errors.add('La configuración no puede ser nula.');
            return result;
        }

        if (config.includeApiIntegration == true && config.includeAnalytics != true) {
            result.adjustedConfig.includeAnalytics = true;
            result.warnings.add(
                'AUTO-CORRECCIÓN: Se ha activado automáticamente el módulo Analytics '
                + 'porque es requisito para Integración API.'
            );
        }

        result.isValid = true;
        return result;
    }

    /**
     * Punto de entrada para Flows: recibe listas de Boolean y devuelve la validación.
     * Se usa desde un Flow de Screen o un Action en AgentForce.
     */
    @AuraEnabled
    public static List<ValidationResult> validateBatch(List<ConfigOption> configs) {
        List<ValidationResult> results = new List<ValidationResult>();
        for (ConfigOption config : configs) {
            results.add(validate(config));
        }
        return results;
    }

    /**
     * Devuelve la matriz de dependencias como mapa (para uso en LWC o AgentForce).
     * Clave = nombre del módulo, Valor = lista de módulos que requiere.
     */
    @AuraEnabled(cacheable = true)
    public static Map<String, List<String>> getDependencyMatrix() {
        return new Map<String, List<String>>{
            'Analytics'         => new List<String>(),
            'API Integration'   => new List<String>{ 'Analytics' },
            'Advanced Security' => new List<String>()
        };
    }

    /**
     * Devuelve la configuración mínima recomendada (todos los módulos activos).
     */
    @AuraEnabled(cacheable = true)
    public static ConfigOption getRecommendedConfig() {
        ConfigOption config = new ConfigOption();
        config.includeAnalytics       = true;
        config.includeApiIntegration   = true;
        config.includeAdvancedSecurity = true;
        return config;
    }
}
