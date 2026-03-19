# Ejemplo Cursor - Catálogo de Coches en Salesforce

Este proyecto demuestra la creación de una solución completa en Salesforce que incluye:
- Objeto personalizado para gestionar información de coches
- Componente Lightning Web Component (LWC) para visualización profesional
- FlexiPage para la home de la aplicación

## 📋 Componentes del Proyecto

### 1. Objeto Personalizado: Car__c
- **Campos principales:**
  - Marca (Text, requerido)
  - Modelo (Text, requerido)
  - Año (Number)
  - Precio (Currency)
  - Color (Text)
  - Combustible (Picklist: Gasolina, Diésel, Híbrido, Eléctrico)
  - Kilometraje (Number)
  - Descripción (Long Text Area)
  - URL de Imagen (URL)

### 2. Clases Apex
- **CarDataPopulator.cls**: Clase para poblar datos de ejemplo (8 coches predefinidos)
- **CarController.cls**: Controlador para el LWC con métodos para obtener y filtrar coches

### 3. Lightning Web Component: carGallery
- **Características:**
  - Diseño responsivo con grid de fichas
  - Búsqueda por marca, modelo o color
  - Filtrado por tipo de combustible
  - Modal de detalle al hacer click en una ficha
  - Formato de precios y kilometraje en español
  - Badges de color según tipo de combustible

### 4. Configuración Adicional
- **Permission Set**: Car_Access para gestionar permisos
- **Nota**: El Tab y FlexiPage se deben crear manualmente desde Setup (ver instrucciones abajo)

## 🚀 Instrucciones de Despliegue

### Paso 1: Desplegar el código
```bash
sfdx force:source:deploy -p force-app
```

### Paso 2: Poblar datos de ejemplo
1. Abre Developer Console o VS Code
2. Ejecuta el script: `scripts/apex/populateCars.apex`
   - O ejecuta directamente: `CarDataPopulator.populateSampleData();`

### Paso 3: Crear el Tab (Opcional)
1. Ve a **Setup** > **Tabs**
2. Haz clic en **New** en la sección de Custom Object Tabs
3. Selecciona el objeto **Coche**
4. Elige un icono (p. ej., "Car")
5. Guarda

### Paso 4: Configurar la App Home con el LWC
1. Ve a **App Manager** en Salesforce Setup
2. Edita la aplicación deseada (o crea una nueva)
3. Haz clic en **Edit** en "Utility Items" o "Navigation Items"
4. Busca "App Pages" y haz clic en **New**
5. Crea una nueva página llamada "Home de Coches"
6. En **Lightning App Builder**, arrastra el componente **Galería de Coches (carGallery)** a la página
7. Guarda y activa la página
8. Asigna esta página como Home de la aplicación

### Paso 5: Asignar Permisos (Opcional)
1. Ve a **Permission Sets**
2. Asigna el Permission Set "Acceso a Coches" a los usuarios que necesiten acceso

## 📸 Funcionalidades del LWC

- **Búsqueda en tiempo real**: Busca por marca, modelo o color
- **Filtros por combustible**: Filtra por tipo (Gasolina, Diésel, Híbrido, Eléctrico)
- **Vista de detalle**: Modal con información completa al hacer click
- **Diseño responsivo**: Se adapta a diferentes tamaños de pantalla
- **Visualización profesional**: Cards con imágenes, badges y formato mejorado

## 🛠️ Desarrollo

Para desarrollar localmente:
```bash
# Autenticar en tu org
sfdx auth:web:login

# Desplegar cambios
sfdx force:source:push

# Ejecutar tests
sfdx force:apex:test:run
```

## 📚 Recursos Adicionales

- [Salesforce DX Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_intro.htm)
- [Lightning Web Components Guide](https://developer.salesforce.com/docs/component-library/documentation/en/lwc)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/cli_reference.htm)
