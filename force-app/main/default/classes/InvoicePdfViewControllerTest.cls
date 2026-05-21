@isTest
public class InvoicePdfViewControllerTest {
    
     @TestSetup
    public static void setup() {
        Account acc = new Account(
            Name              = 'Test Account',
            BillingStreet     = '123 Main St',
            BillingCity       = 'Berlin',
            BillingPostalCode = '10115',
            BillingCountry    = 'Germany'
        );
        insert acc;
        
        Invoice__c inv = new Invoice__c(
            Account__c      = acc.Id,
            Invoice_Date__c = Date.today(),
            Due_Date__c     = Date.today().addDays(30),
            Total_Amount__c = 500.00
        );
        insert inv;
        
        insert new Invoice_Line_Item__c(
            Invoice__c     = inv.Id,
            Description__c = 'Consulting',
            Line_Type__c   = 'Product',
            Quantity__c    = 2,
            Unit_Price__c  = 150.00,
            Total_Price__c = 300.00
        );
    }
    
    @isTest
    public static void testValidInvoice() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        
        Test.setCurrentPageReference(new PageReference('/apex/InvoicePdfView'));
        ApexPages.currentPage().getParameters().put('id', inv.Id);
        
        InvoicePdfViewController ctrl = new InvoicePdfViewController();
        
        System.assert(ctrl.isValid);
        System.assert(!ctrl.lineItems.isEmpty());
        System.assertEquals('Clark GmbH', ctrl.paymentAccountName);
    }
     @isTest
    public static void testNoIdParameter() {
        Test.setCurrentPageReference(new PageReference('/apex/InvoicePdfView'));
        
        InvoicePdfViewController ctrl = new InvoicePdfViewController();
        
        System.assert(!ctrl.isValid);
    }
    @isTest
    public static void testInvalidId() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        Id deletedId = inv.Id;
        delete inv;
        
        Test.setCurrentPageReference(new PageReference('/apex/InvoicePdfView'));
        ApexPages.currentPage().getParameters().put('id', deletedId);
        
        InvoicePdfViewController ctrl = new InvoicePdfViewController();
        
        System.assert(!ctrl.isValid);
    }

}