/**
 * Controlador Apex para el componente LWC "Galería de coches" (carGallery).
 *
 * - Expone métodos que el LWC puede llamar con @wire o imperativemente.
 * - "with sharing": respeta las reglas de uso compartido del usuario (solo ve registros
 *   a los que su perfil/permisos le dan acceso).
 */
public with sharing class CarController {

    /**
     * Devuelve hasta 50 coches para pintar la galería.
     *
     * @AuraEnabled       → visible desde Lightning / LWC.
     * cacheable=true     → Salesforce puede cachear el resultado (ideal para @wire);
     *                      el LWC lo usa en carGallery.js con @wire(getCars).
     *
     * Campos devueltos: los que muestra la tarjeta y el modal (marca, modelo, precio,
     * imagen URL, etc.).
     */
    @AuraEnabled(cacheable = true)
    public static List<Car__c> getCars() {
        try {
            // Consulta todos los coches visibles para el usuario, del más caro al más barato.
            return [
                SELECT
                    Id,
                    Name,
                    Marca__c,
                    Modelo__c,
                    Ano__c,
                    Precio__c,
                    Color__c,
                    Combustible__c,
                    Kilometraje__c,
                    Descripcion__c,
                    Imagen_URL__c
                FROM Car__c
                ORDER BY Precio__c DESC
                LIMIT 50
            ];
        } catch (Exception e) {
            // El LWC recibe un error controlado en lugar del stack trace crudo.
            throw new AuraHandledException('Error al obtener coches: ' + e.getMessage());
        }
    }

    /**
     * Misma lista de coches pero filtrando por tipo de combustible (opcional).
     *
     * Hoy la galería filtra en el cliente (JavaScript); este método queda por si quieres
     * filtrar en servidor con menos registros o reutilizarlo en otro LWC.
     *
     * @param fuelType  Ej.: "Gasolina", "Diésel", "Híbrido", "Eléctrico", o "Todos"
     *                  → si es null, vacío o "Todos", no se aplica filtro WHERE.
     */
    @AuraEnabled(cacheable = true)
    public static List<Car__c> getCarsByFuel(String fuelType) {
        try {
            // Se arma la query en texto para añadir el WHERE solo cuando hace falta.
            String query =
                'SELECT Id, Name, Marca__c, Modelo__c, Ano__c, Precio__c, ' +
                'Color__c, Combustible__c, Kilometraje__c, Descripcion__c, ' +
                'Imagen_URL__c FROM Car__c';

            if (String.isNotBlank(fuelType) && fuelType != 'Todos') {
                query += ' WHERE Combustible__c = :fuelType';
            }

            query += ' ORDER BY Precio__c DESC LIMIT 50';

            // :fuelType en la query dinámica está enlazado de forma segura (no concatenación directa).
            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Error al filtrar coches: ' + e.getMessage());
        }
    }
}
