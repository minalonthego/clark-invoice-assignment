@isTest
public class InvoicePdfControllerTest {
 @TestSetup
    static void setup() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        insert new Invoice__c(
            Account__c      = acc.Id,
            Invoice_Date__c = Date.today(),
            Due_Date__c     = Date.today().addDays(30),
            Total_Amount__c = 300.00
        );
    }
     @isTest
    static void testGenerateWithValidId() {
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];

        Test.setCurrentPageReference(new PageReference('/apex/InvoicePdfGenerate'));
        ApexPages.currentPage().getParameters().put('id', inv.Id);

        InvoicePdfController ctrl = new InvoicePdfController();
        PageReference result = ctrl.generate();

        System.assert(result != null);
        inv = [SELECT Status__c FROM Invoice__c WHERE Id = :inv.Id];
        System.assertEquals('Generated', inv.Status__c);
    }
    @isTest
    static void testGenerateWithNoId() {
        Test.setCurrentPageReference(new PageReference('/apex/InvoicePdfGenerate'));

        InvoicePdfController ctrl = new InvoicePdfController();
        PageReference result = ctrl.generate();

        System.assert(result == null);
        System.assert(ApexPages.hasMessages());
    }
}