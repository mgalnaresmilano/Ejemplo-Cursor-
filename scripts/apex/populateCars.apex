// Script para poblar datos de ejemplo en el objeto Car__c
// Ejecuta este script desde Developer Console o VS Code
// Comando: SFDX: Execute Anonymous Apex with Editor Contents

// Llamar al método estático para poblar los datos
CarDataPopulator.populateSampleData();

System.debug('✅ Proceso completado. Verifica los registros en el objeto Car__c.');
