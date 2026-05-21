/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: Custom Controller for InvoicePdfGenerate VF page to perform action = generate
*/
public class InvoicePdfController {
    
    public PageReference generate() {
        //get the invoice Id from the URL parameter
        Id invoiceId = ApexPages.currentPage().getParameters().get('id');
        
        //if no invoice Id was passed in the URL
        if (invoiceId == null) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Missing Invoice Id'));
            return null;
        }
        
       try {
            InvoicePdfService.generatePDF(invoiceId);
           
            //redirect to invoice pdf
            PageReference pdf = Page.InvoicePdf;
            pdf.getParameters().put('id', invoiceId);
            pdf.setRedirect(true);
            return pdf;
            
        } catch (Exception e) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
            return null;
        }
    }  
}