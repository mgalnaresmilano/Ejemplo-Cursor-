import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import IMAGEN_URL from '@salesforce/schema/Car__c.Imagen_URL__c';

const FIELDS = [IMAGEN_URL];

export default class CarRecordImage extends LightningElement {
    @api recordId;
    imageUrl;
    loadError = false;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCar({ error, data }) {
        this.loadError = false;
        if (data) {
            this.imageUrl = data.fields.Imagen_URL__c?.value || null;
        } else if (error) {
            this.loadError = true;
            this.imageUrl = null;
        }
    }

    get hasImage() {
        return this.imageUrl && String(this.imageUrl).trim().length > 0;
    }

    handleImgError() {
        this.loadError = true;
        this.imageUrl = null;
    }
}
