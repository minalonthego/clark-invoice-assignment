import { LightningElement, api } from 'lwc';
import sendEmail from '@salesforce/apex/InvoiceEmailController.sendEmail';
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
            message: e?.body?.message || e.message,
            variant: 'error'
        }));

    } finally {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    }
}