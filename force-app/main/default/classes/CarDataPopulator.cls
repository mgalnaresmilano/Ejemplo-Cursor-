/**
 * Clase para poblar datos de ejemplo en el objeto Car__c
 * Desde LWC: seedDemoCarsIfEmpty(). También Developer Console / anónimo: populateSampleData()
 */
public with sharing class CarDataPopulator {

    /**
     * Si no hay coches, inserta los de demostración. Llamado desde la galería.
     * @return número de coches insertados (0 si ya había al menos uno)
     */
    @AuraEnabled
    public static Integer seedDemoCarsIfEmpty() {
        if (!Car__c.SObjectType.getDescribe().isCreateable()) {
            throw new AuraHandledException('No tienes permiso para crear coches. Pide acceso de creación en Car__c.');
        }
        if (!Schema.sObjectType.Car__c.fields.Marca__c.isCreateable()) {
            throw new AuraHandledException('Faltan permisos de campo en Car__c para cargar la demostración.');
        }
        Integer existing = Database.countQuery('SELECT COUNT() FROM Car__c');
        if (existing > 0) {
            return 0;
        }
        populateSampleData();
        return 8;
    }
    
    public static void populateSampleData() {
        List<Car__c> cars = new List<Car__c>();
        
        cars.add(new Car__c(
            Marca__c = 'Tesla',
            Modelo__c = 'Model 3',
            Ano__c = 2024,
            Precio__c = 45000,
            Color__c = 'Blanco Perla',
            Combustible__c = 'Eléctrico',
            Kilometraje__c = 0,
            Descripcion__c = 'El Tesla Model 3 es un sedán eléctrico de lujo con autonomía de hasta 600 km. Incluye sistema de conducción autónoma, pantalla táctil central y diseño minimalista.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1560958089-b8a1929cea89?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'BMW',
            Modelo__c = 'Serie 3',
            Ano__c = 2023,
            Precio__c = 42000,
            Color__c = 'Azul Estelar',
            Combustible__c = 'Híbrido',
            Kilometraje__c = 15000,
            Descripcion__c = 'BMW Serie 3 híbrida con motor de 320 CV. Elegancia y rendimiento alemán en un vehículo versátil y tecnológico.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1555215695-3004980ad54e?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Mercedes-Benz',
            Modelo__c = 'Clase C',
            Ano__c = 2023,
            Precio__c = 48500,
            Color__c = 'Negro Obsidiana',
            Combustible__c = 'Gasolina',
            Kilometraje__c = 8500,
            Descripcion__c = 'Mercedes-Benz Clase C con diseño elegante y tecnología MBUX. Interior lujoso y confortable para viajes largos.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1618843479313-40f8afb4b4d8?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Audi',
            Modelo__c = 'A4',
            Ano__c = 2022,
            Precio__c = 38000,
            Color__c = 'Gris Nardo',
            Combustible__c = 'Diésel',
            Kilometraje__c = 25000,
            Descripcion__c = 'Audi A4 diésel con motor TDI eficiente. Tecnología quattro y diseño deportivo característico de la marca.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1605559424843-9e4c228bf1c2?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Ford',
            Modelo__c = 'Mustang Mach-E',
            Ano__c = 2024,
            Precio__c = 52000,
            Color__c = 'Rojo Velocity',
            Combustible__c = 'Eléctrico',
            Kilometraje__c = 500,
            Descripcion__c = 'Ford Mustang Mach-E, el futuro eléctrico del icónico Mustang. Potencia, estilo y cero emisiones.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1603584173870-7f23fdae1b7a?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Volkswagen',
            Modelo__c = 'Golf GTI',
            Ano__c = 2023,
            Precio__c = 35000,
            Color__c = 'Rojo Tornado',
            Combustible__c = 'Gasolina',
            Kilometraje__c = 12000,
            Descripcion__c = 'Volkswagen Golf GTI, el hot hatch legendario. Deportividad pura con 245 CV y tracción delantera.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1606664515524-ed2f786a0bd6?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Toyota',
            Modelo__c = 'RAV4 Hybrid',
            Ano__c = 2023,
            Precio__c = 39500,
            Color__c = 'Blanco',
            Combustible__c = 'Híbrido',
            Kilometraje__c = 18000,
            Descripcion__c = 'Toyota RAV4 Hybrid, SUV compacto con tecnología híbrida. Espacioso, eficiente y fiable para toda la familia.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?w=800'
        ));
        
        cars.add(new Car__c(
            Marca__c = 'Porsche',
            Modelo__c = '911 Carrera',
            Ano__c = 2024,
            Precio__c = 125000,
            Color__c = 'Gris Platino',
            Combustible__c = 'Gasolina',
            Kilometraje__c = 0,
            Descripcion__c = 'Porsche 911 Carrera, el deportivo icónico. Motor boxer de 385 CV, diseño atemporal y prestaciones excepcionales.',
            Imagen_URL__c = 'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=800'
        ));
        
        try {
            insert cars;
            System.debug('✅ Se insertaron ' + cars.size() + ' coches correctamente.');
        } catch (Exception e) {
            System.debug('❌ Error al insertar coches: ' + e.getMessage());
            throw e;
        }
    }

    /**
     * Inserta coches con datos aleatorios (marcas, modelos, años, precios, etc.).
     * @param howMany mínimo 30 recomendado; por defecto 30 si es null o &lt; 1
     */
    public static Integer insertRandomCars(Integer howMany) {
        if (howMany == null || howMany < 1) {
            howMany = 30;
        }
        if (howMany > 500) {
            howMany = 500;
        }

        List<String> marcas = new List<String>{
            'Seat', 'Peugeot', 'Renault', 'Citroën', 'Opel', 'Fiat', 'Hyundai', 'Kia',
            'Mazda', 'Nissan', 'Honda', 'Volvo', 'Skoda', 'Dacia', 'MINI', 'Jeep',
            'Cupra', 'Alfa Romeo', 'Lexus', 'MG', 'Subaru', 'Suzuki', 'Ford', 'Toyota'
        };
        List<String> modelos = new List<String>{
            'Leon', '308', 'Clio', 'C4', 'Corsa', '500', 'Tucson', 'Sportage', 'CX-5', 'Qashqai',
            'Civic', 'XC40', 'Octavia', 'Sandero', 'Cooper', 'Compass', 'Formentor', 'Giulia', 'NX', 'ZS',
            'Outback', 'Vitara', 'Focus', 'Corolla', 'Astra', '208', 'Megane', 'C3', 'i30', 'Niro',
            'MX-5', 'Juke', 'CR-V', 'V60', 'Superb', 'Duster', 'Countryman', 'Renegade', 'Born', 'Stelvio',
            'UX', '4', 'Forester', 'Swift', 'Puma', 'Yaris', 'Arona', '2008', 'Captur', 'Berlingo'
        };
        List<String> colores = new List<String>{
            'Blanco Nieve', 'Negro Azabache', 'Gris Grafito', 'Azul Metálico', 'Rojo Pasión',
            'Plata Luna', 'Verde Bosque', 'Beige Arena', 'Marrón Tierra', 'Naranja Sunset',
            'Blanco Perlado', 'Gris Titanio', 'Azul Marino', 'Rojo Carmesí', 'Negro Mate'
        };
        List<String> combustibles = new List<String>{
            'Gasolina', 'Diésel', 'Híbrido', 'Eléctrico'
        };
        List<String> imagenes = new List<String>{
            'https://images.unsplash.com/photo-1494976388531-d1058494cdd8?w=800',
            'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=800',
            'https://images.unsplash.com/photo-1552519507-da3b142c6e3d?w=800',
            'https://images.unsplash.com/photo-1583121274602-3e2820c69888?w=800',
            'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?w=800',
            'https://images.unsplash.com/photo-1606664515524-ed2f786a0bd6?w=800',
            'https://images.unsplash.com/photo-1617814076367-b759c7d7e738?w=800',
            'https://images.unsplash.com/photo-1609521263047-f8f205293f24?w=800',
            'https://images.unsplash.com/photo-1568605117036-5fe5e7bab0b7?w=800',
            'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?w=800',
            'https://images.unsplash.com/photo-1511919884226-fd3cad34687c?w=800',
            'https://images.unsplash.com/photo-1489825584146-d61644d6295d?w=800',
            'https://images.unsplash.com/photo-1553440569-bcc63803a83d?w=800',
            'https://images.unsplash.com/photo-1492144534655-ae79c964c9d7?w=800',
            'https://images.unsplash.com/photo-1580273916550-e323be2ae537?w=800'
        };

        List<Car__c> nuevos = new List<Car__c>();

        for (Integer i = 0; i < howMany; i++) {
            Integer r1 = Math.abs(Crypto.getRandomInteger());
            Integer r2 = Math.abs(Crypto.getRandomInteger());
            Integer r3 = Math.abs(Crypto.getRandomInteger());
            String marca = marcas[idxMod(r1, marcas.size())];
            String modelo = modelos[idxMod(r2 + i, modelos.size())];
            Integer ano = 2018 + idxMod(r1 + r3, 8);
            Decimal precio = 14500 + idxMod(idxMod(r1, 1000) * 79 + idxMod(r2, 500), 78000);
            if (precio < 12000) {
                precio = 12000;
            }
            String color = colores[idxMod(idxMod(r2, 500) * 11 + idxMod(r1, 500), colores.size())];
            String comb = combustibles[idxMod(idxMod(r3, 500) * 13 + i, combustibles.size())];
            Decimal km = comb == 'Eléctrico' && idxMod(r1, 3) == 0
                ? idxMod(idxMod(r1, 1000) + idxMod(r2, 500), 8000)
                : idxMod(idxMod(r1, 2000) + idxMod(r2, 2000) + idxMod(r3, 2000), 185000);
            String textoDesc =
                marca +
                ' ' +
                modelo +
                ' (' +
                String.valueOf(ano) +
                '). Vehículo en buen estado, revisión al día. ' +
                (comb == 'Eléctrico'
                    ? 'Cero emisiones locales, ideal ciudad.'
                    : (comb == 'Híbrido' ? 'Consumo contenido y etiqueta ECO.' : 'Listo para carretera y uso diario.'));

            nuevos.add(
                new Car__c(
                    Marca__c = marca,
                    Modelo__c = modelo,
                    Ano__c = ano,
                    Precio__c = precio,
                    Color__c = color,
                    Combustible__c = comb,
                    Kilometraje__c = km,
                    Descripcion__c = textoDesc,
                    Imagen_URL__c = imagenes[idxMod(idxMod(r1, 200) * 5 + idxMod(r3, 200), imagenes.size())]
                )
            );
        }

        insert nuevos;
        System.debug('✅ insertRandomCars: ' + nuevos.size() + ' registros.');
        return nuevos.size();
    }

    private static Integer idxMod(Integer x, Integer n) {
        if (n == null || n <= 0) {
            return 0;
        }
        Integer m = Math.mod(x, n);
        while (m < 0) {
            m += n;
        }
        return m;
    }
}
