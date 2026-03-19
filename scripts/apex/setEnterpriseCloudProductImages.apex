// Asigna imágenes de catálogo (DisplayUrl) a los 4 productos Enterprise Cloud.
// sf apex run --file scripts/apex/setEnterpriseCloudProductImages.apex
EnterpriseCloudBundleSetup.applyProductImagesToExistingProducts();
System.debug('Imágenes aplicadas a productos EC-BUNDLE / EC-ANALYTICS / EC-API / EC-SECURITY');
