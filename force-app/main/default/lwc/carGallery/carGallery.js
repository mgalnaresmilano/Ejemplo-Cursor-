import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCars from '@salesforce/apex/CarController.getCars';
import seedDemoCarsIfEmpty from '@salesforce/apex/CarDataPopulator.seedDemoCarsIfEmpty';

export default class CarGallery extends LightningElement {
    wiredCarsResult;
    cars = [];
    filteredCars = [];
    selectedFuelType = 'Todos';
    searchTerm = '';
    selectedCar = null;
    seedLoading = false;
    
    fuelTypes = [
        { label: 'Todos', value: 'Todos' },
        { label: 'Gasolina', value: 'Gasolina' },
        { label: 'Diésel', value: 'Diésel' },
        { label: 'Híbrido', value: 'Híbrido' },
        { label: 'Eléctrico', value: 'Eléctrico' }
    ];

    @wire(getCars)
    wiredCars(result) {
        this.wiredCarsResult = result;
        const { error, data } = result;
        if (data) {
            this.cars = data.map((car) => ({
                ...car,
                formattedPrice: this.formatCurrency(car.Precio__c),
                formattedKm: this.formatKilometers(car.Kilometraje__c)
            }));
            this.filteredCars = [...this.cars];
            this.applyFilters();
        } else if (error) {
            console.error('Error cargando coches:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error al cargar coches',
                    message: this.reduceError(error),
                    variant: 'error',
                    mode: 'sticky'
                })
            );
        }
    }

    reduceError(error) {
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        if (typeof error.body?.message === 'string') {
            return error.body.message;
        }
        return error.message || 'Error desconocido';
    }

    handleSeedDemo() {
        this.seedLoading = true;
        seedDemoCarsIfEmpty()
            .then((inserted) => {
                if (inserted > 0) {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Galería lista',
                            message: `Se han añadido ${inserted} coches de demostración.`,
                            variant: 'success'
                        })
                    );
                } else {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Sin cambios',
                            message:
                                'Ya había coches en el sistema. Si no los ves, revisa permisos de lectura en Car__c.',
                            variant: 'info'
                        })
                    );
                }
                return refreshApex(this.wiredCarsResult);
            })
            .catch((e) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'No se pudieron crear coches',
                        message: this.reduceError(e),
                        variant: 'error'
                    })
                );
            })
            .finally(() => {
                this.seedLoading = false;
            });
    }

    get showSeedDemoButton() {
        return this.cars.length === 0 && !this.seedLoading;
    }

    formatCurrency(amount) {
        if (!amount) return '€0';
        return new Intl.NumberFormat('es-ES', {
            style: 'currency',
            currency: 'EUR',
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        }).format(amount);
    }

    formatKilometers(km) {
        if (!km) return '0 km';
        return new Intl.NumberFormat('es-ES').format(km) + ' km';
    }

    handleFuelTypeChange(event) {
        this.selectedFuelType = event.detail.value;
        this.applyFilters();
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.applyFilters();
    }

    applyFilters() {
        let filtered = [...this.cars];

        // Filtrar por tipo de combustible
        if (this.selectedFuelType !== 'Todos') {
            filtered = filtered.filter(car => car.Combustible__c === this.selectedFuelType);
        }

        // Filtrar por término de búsqueda
        if (this.searchTerm) {
            filtered = filtered.filter(car => 
                car.Marca__c?.toLowerCase().includes(this.searchTerm) ||
                car.Modelo__c?.toLowerCase().includes(this.searchTerm) ||
                car.Color__c?.toLowerCase().includes(this.searchTerm)
            );
        }

        this.filteredCars = filtered;
    }

    handleCarClick(event) {
        const carId = event.currentTarget.dataset.id;
        this.selectedCar = this.filteredCars.find(car => car.Id === carId);
        this.showModal();
    }

    showModal() {
        const modal = this.template.querySelector('.car-modal');
        if (modal) {
            modal.classList.add('show');
        }
    }

    closeModal() {
        const modal = this.template.querySelector('.car-modal');
        if (modal) {
            modal.classList.remove('show');
        }
        this.selectedCar = null;
    }

    handleModalBackdropClick(event) {
        if (event.target.classList.contains('car-modal')) {
            this.closeModal();
        }
    }

    get hasCars() {
        return this.filteredCars && this.filteredCars.length > 0;
    }

    get noResultsMessage() {
        if (this.cars.length === 0) {
            return 'La galería está vacía: aún no hay coches en la org. Usa el botón de abajo para cargar coches de demostración (necesitas permiso de creación en Car__c).';
        }
        return `No se encontraron coches${this.selectedFuelType !== 'Todos' ? ` de tipo ${this.selectedFuelType}` : ''}${this.searchTerm ? ` que coincidan con "${this.searchTerm}"` : ''}. Prueba otros filtros o búsqueda.`;
    }

    get resultsText() {
        if (!this.filteredCars || this.filteredCars.length === 0) {
            return 'No hay resultados';
        }
        const plural = this.filteredCars.length !== 1 ? 's' : '';
        return `Mostrando ${this.filteredCars.length} coche${plural}`;
    }

    showError(message) {
        // En una implementación real, podrías usar un toast de Lightning
        console.error(message);
    }

    handleImageError(event) {
        // Imagen por defecto si falla la carga
        event.target.src = 'https://via.placeholder.com/800x600/f3f2f2/706e6b?text=Sin+Imagen';
    }

    handleModalContentClick(event) {
        // Prevenir que el click en el contenido cierre el modal
        event.stopPropagation();
    }

    /** Clic en la imagen del modal → ficha del registro Car__c */
    /** URL de la ficha Lightning del coche (navegación nativa, funciona en todas las apps) */
    get selectedCarRecordHref() {
        const id = this.selectedCar?.Id;
        return id ? `/lightning/r/Car__c/${id}/view` : '#';
    }

    /** Navegación directa a la ficha (más fiable que solo NavigationMixin en algunas apps) */
    goToCarRecord() {
        const id = this.selectedCar?.Id;
        if (!id) {
            return;
        }
        const base = window.location.origin;
        window.location.assign(`${base}/lightning/r/Car__c/${id}/view`);
    }

    handleOpenRecordButton(event) {
        event.stopPropagation();
        this.goToCarRecord();
    }

    /** El enlace <a> navega solo; evitamos que el clic cierre el modal por propagación */
    handleRecordLinkClick(event) {
        event.stopPropagation();
    }

    handleImageLoad() {
        // Handler opcional para cuando la imagen se carga correctamente
    }
}
