/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: Headless quick action -- Send Email to Customer 
*/
import { LightningElement, api } from 'lwc';
import sendEmail from '@salesforce/apex/InvoicePdfService.sendInvoiceEmail';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class SendInvoiceEmail extends LightningElement {
    @api recordId;

    @api invoke() {
        this.send();
    }

    async send() {
        try {
        await sendEmail({ invoiceId: this.recordId });

        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Invoice sent successfully.',
            variant: 'success'
        }));

    } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
            title: 'Error',
            message: 'Something went wrong. Please try again.',
            variant: 'error'
        }));

    } finally {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    }
}