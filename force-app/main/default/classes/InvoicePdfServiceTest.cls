@isTest
public class InvoicePdfServiceTest {
    @TestSetup
    public static void setup() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        insert new Contact(
            FirstName = 'Test',
            LastName  = 'Contact',
            AccountId = acc.Id,
            Email     = 'test@example.com'
        );
        
        Invoice__c inv = new Invoice__c(
            Account__c      = acc.Id,
            Invoice_Date__c = Date.today(),
            Due_Date__c     = Date.today().addDays(30),
            Total_Amount__c = 300.00
        );
        insert inv;
    }
    @isTest
    public static void testGeneratePDFFirstTime() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        
        InvoicePdfService.generatePDF(inv.Id);
        
        inv = [SELECT Status__c FROM Invoice__c WHERE Id = :inv.Id];
        System.assertEquals('Generated', inv.Status__c);
        
        List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :inv.Id];
        System.assert(!links.isEmpty());
    }
    
    @isTest
    public static void testGeneratePDFNewVersion() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        
        // Generate twice to hit the new version branch
        InvoicePdfService.generatePDF(inv.Id);
        InvoicePdfService.generatePDF(inv.Id);
        
        inv = [SELECT Status__c FROM Invoice__c WHERE Id = :inv.Id];
        System.assertEquals('Generated', inv.Status__c);
    }
    
    @isTest
    public static void testSendInvoiceEmail() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        
        // Generate PDF first so the file exists
        InvoicePdfService.generatePDF(inv.Id);
        InvoicePdfService.sendInvoiceEmail(inv.Id);
        
        inv = [SELECT Status__c FROM Invoice__c WHERE Id = :inv.Id];
        System.assertEquals('Sent', inv.Status__c);
    }
    
    
}