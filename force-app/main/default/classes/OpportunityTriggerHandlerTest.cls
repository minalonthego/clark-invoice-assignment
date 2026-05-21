@isTest
public class OpportunityTriggerHandlerTest {
      
    @TestSetup
    public static void setup() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Product2 prod = new Product2(Name = 'Test Product', IsActive = true);
        insert prod;

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id   = prod.Id,
            UnitPrice    = 100.00,
            IsActive     = true
        );
        insert pbe;

        Opportunity opp = new Opportunity(
            Name                   = 'Test Opp',
            AccountId              = acc.Id,
            StageName              = 'Prospecting',
            CloseDate              = Date.today().addDays(30),
            Pricebook2Id           = Test.getStandardPricebookId(),
            Additional_Charges__c  = 50,
            Additional_Discount__c = 20
        );
        insert opp;

        insert new OpportunityLineItem(
            OpportunityId    = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity         = 2,
            UnitPrice        = 100.00
        );
    }
  @isTest
    public static void testInvoiceCreatedOnClosedWon() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        opp.StageName = 'Closed Won';
        update opp;

        List<Invoice__c> invoices = [SELECT Id, Total_Amount__c, Status__c FROM Invoice__c WHERE Opportunity__c = :opp.Id];
        System.assertEquals(1, invoices.size());
        System.assertEquals('Draft', invoices[0].Status__c);
        System.assertEquals(230, invoices[0].Total_Amount__c); // 2x100 + 50 - 20

        List<Invoice_Line_Item__c> lines = [SELECT Id FROM Invoice_Line_Item__c WHERE Invoice__c = :invoices[0].Id];
        System.assertEquals(3, lines.size());
    }
    
   @isTest
    public static void testNoDuplicateInvoice() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        opp.StageName = 'Closed Won';
        update opp;

        opp = [SELECT Id FROM Opportunity WHERE Id = :opp.Id];
        update opp;

        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c WHERE Opportunity__c = :opp.Id]);
    }
    
  @isTest
    public static void testNoInvoiceForOtherStages() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        opp.StageName = 'Needs Analysis';
        update opp;

        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Opportunity__c = :opp.Id]);
    }
}