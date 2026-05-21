/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: Custom Controller for Invoice Pdf VF page
*/
public class InvoicePdfViewController {
    public Invoice__c invoice { get; set; }
    public List<Invoice_Line_Item__c> lineItems { get; set; }
    public Boolean isValid { get; set; }
    public String paymentAccountName { get; set; }
    public String paymentAccountNumber { get; set; }
    public String paymentBankName { get; set; }
    public String paymentIBAN { get; set; }
    
    public InvoicePdfViewController() {
        Id invoiceId = ApexPages.currentPage().getParameters().get('id');
        //If no ID was passed in the URL
        if (invoiceId == null) {
            isValid = false;
            return;
        }
        try {
            // Fetch Invoice with related account billing details
            List<Invoice__c> results = [SELECT Id, Name, Invoice_Date__c, Due_Date__c, Total_Amount__c, Account__r.Name, Account__r.BillingStreet, 
                                        Account__r.BillingCity, Account__r.BillingState,Account__r.BillingPostalCode, Account__r.BillingCountry
                                        FROM Invoice__c WHERE Id = :invoiceId LIMIT 1];
            
            // ID was valid but record doesn't exist or user has no access
            if (results.isEmpty()) {
                isValid = false;
                return;
            }
            
            invoice = results[0];
            // Fetch related line items
            lineItems = [SELECT Id, Description__c,Line_Type__c,Quantity__c, Unit_Price__c, Total_Price__c FROM Invoice_Line_Item__c 
                         WHERE Invoice__c = :invoiceId ORDER BY CreatedDate ASC];
            
            isValid = true;
        }
        catch(Exception e){
            isValid = false;
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));  
        }
         // Static payment details 
        this.paymentAccountName = 'Clark GmbH';
        this.paymentAccountNumber = '1234567890';
        this.paymentBankName = 'Deutsche Bank';
        this.paymentIBAN = 'DE75512108001245126199';
        
    }
    
}