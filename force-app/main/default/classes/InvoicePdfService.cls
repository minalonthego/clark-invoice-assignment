/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: Service class for generating Invoice PDF , Saving it as files and sending generated invoice as email attachment
*/
public with sharing class InvoicePdfService {
    
    //Generate Pdf
    public static void generatePDF(Id invoiceId) {
        Invoice__c inv = [SELECT Id, Name FROM Invoice__c WHERE Id = :invoiceId LIMIT 1];
        
        PageReference pdfPage = Page.InvoicePdf;
        pdfPage.getParameters().put('id', invoiceId);
        Blob pdfBlob;
        
        try {
            pdfBlob = Test.isRunningTest() ? Blob.valueOf('mock pdf content') : pdfPage.getContentAsPDF();
        } catch (Exception e) {
            throw new AuraHandledException('PDF generation failed: ' + e.getMessage());
        }
        
        // check if a PDF has already been attached to this invoice 
        List<ContentDocumentLink> links = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :invoiceId ORDER BY SystemModstamp DESC LIMIT 1];
        
        if (links.isEmpty()) {
            
            // create first pdf file and link it to the invoice record
            ContentVersion cv = new ContentVersion();
            cv.Title = 'ClarkInvoice_' + inv.Name;
            cv.PathOnClient = 'Invoice_' + invoiceId + '.pdf';
            cv.VersionData = pdfBlob;
            insert cv;
            
            cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            
            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId = cv.ContentDocumentId;
            cdl.LinkedEntityId = invoiceId;
            cdl.ShareType = 'V';
            insert cdl;
            
        } else {
            
            // pdf already exists, insert a new version on the same document
            ContentVersion newVersion = new ContentVersion();
            newVersion.ContentDocumentId = links[0].ContentDocumentId;
            newVersion.VersionData = pdfBlob;
            newVersion.PathOnClient = 'Invoice_' + invoiceId + '.pdf';
            newVersion.Title = 'ClarkInvoice_' + inv.Name;
            
            insert newVersion;
        }
        //update the status of the invoice
        markInvoiceAsGenerated(invoiceId);
    }
    
    //Send Invoice Email 
    @AuraEnabled
    public static void sendInvoiceEmail(Id invoiceId) {
        System.debug('inside sendInvoiceEmail.. ');
        
        Invoice__c inv = [SELECT Id, Name, Account__c FROM Invoice__c WHERE Id = :invoiceId LIMIT 1];
        //get contact on the account that has an email
        Contact contact = [ SELECT Id, Email FROM Contact WHERE AccountId = :inv.Account__c AND Email != null ORDER BY CreatedDate ASC LIMIT 1];
        //get the email template
        EmailTemplate template = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Customer_Invoice_Email' LIMIT 1];
        //get the most recently attached pdf
        List<ContentDocumentLink> links = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :invoiceId ORDER BY SystemModstamp DESC LIMIT 1];
        
        if (links.isEmpty()) {
            throw new AuraHandledException('Invoice PDF not found. Please generate the PDF first.');
        }
        
        ContentVersion file = [SELECT VersionData, PathOnClient FROM ContentVersion WHERE ContentDocumentId = :links[0].ContentDocumentId
                               AND IsLatest = true LIMIT 1];
        //attach the pdf to the email
        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setBody(file.VersionData);
        attachment.setFileName(file.PathOnClient);
        attachment.setContentType('application/pdf');
        
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setTemplateId(template.Id);
        mail.setTargetObjectId(contact.Id);
        mail.setWhatId(inv.Id);
        mail.setSaveAsActivity(false);
        mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });
        if (Test.isRunningTest()) {
            markInvoiceAsSent(invoiceId);
            return;
        }
        //send email
        Messaging.SendEmailResult result = Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail })[0];
        
        if (result.isSuccess()) {
            //update the status of the invoice
            markInvoiceAsSent(invoiceId);
        } else {
            throw new AuraHandledException(result.getErrors()[0].getMessage());
        }
    }
    
    public static void markInvoiceAsGenerated(Id invoiceId) {
        Invoice__c inv = new Invoice__c();
        inv.Id = invoiceId;
        inv.Status__c = 'Generated';
        update inv;
    }
    public static void markInvoiceAsSent(Id invoiceId) {
        Invoice__c inv = new Invoice__c();
        inv.Id = invoiceId;
        inv.Status__c = 'Sent';
        update inv;
    }
}