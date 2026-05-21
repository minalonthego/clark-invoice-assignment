@isTest
public class OpportunityTriggerTest {
    @TestSetup
    public static void setup() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Product2 product = new Product2(Name = 'Test Product', IsActive = true);
        insert product;
        
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id   = product.Id,
            UnitPrice    = 100.00,
            IsActive     = true
        );
        insert pbe;
        
        Opportunity opp = new Opportunity(
            Name        = 'Test Opp',
            AccountId   = acc.Id,
            StageName   = 'Prospecting',
            CloseDate   = Date.today().addDays(30),
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert opp;
        
        insert new OpportunityLineItem(
            OpportunityId   = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity        = 2,
            UnitPrice       = 100.00
        );
    }
    @isTest
    public static void testInvoiceCreatedOnClosedWon() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        opp.StageName = 'Closed Won';
        update opp;
        
        List<Invoice__c> invoices = [SELECT Id FROM Invoice__c WHERE Opportunity__c = :opp.Id];
        System.assert(!invoices.isEmpty());
        
        List<Invoice_Line_Item__c> lineItems = [SELECT Id FROM Invoice_Line_Item__c WHERE Invoice__c = :invoices[0].Id];
        System.assert(!lineItems.isEmpty());
    }
    
    @isTest
    public static void testNoDuplicateInvoice() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        // Update to Closed Won twice to verify duplicate prevention
        opp.StageName = 'Closed Won';
        update opp;
        
        opp = [SELECT Id, StageName FROM Opportunity WHERE Id = :opp.Id];
        update opp;
        
        List<Invoice__c> invoices = [SELECT Id FROM Invoice__c WHERE Opportunity__c = :opp.Id];
        System.assertEquals(1, invoices.size());
    }
    @isTest
    public static void testNoInvoiceForOtherStages() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        opp.StageName = 'Negotiation';
        update opp;
        
        List<Invoice__c> invoices = [SELECT Id FROM Invoice__c WHERE Opportunity__c = :opp.Id];
        System.assert(invoices.isEmpty());
    }
    
}