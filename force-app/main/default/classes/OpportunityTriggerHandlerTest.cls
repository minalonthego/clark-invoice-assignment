/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: Test class for OpportunityTriggerHandler
* Covers: positive, negative, bulk (200+), duplicate prevention scenarios
*/
@isTest
private class OpportunityTriggerHandlerTest {
    
    
    // SHARED SETUP
   @TestSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Clark Test Account');
        insert acc;
 
        Product2 prod = new Product2(Name = 'Clark Product', IsActive = true);
        insert prod;
 
        Id stdPbId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = stdPbId,
            Product2Id   = prod.Id,
            UnitPrice    = 100.00,
            IsActive     = true
        );
        insert pbe;
 
        // Single opp with charges + discount (Qty 2 × 100 + 50 charge − 20 discount = 230)
        Opportunity opp = new Opportunity(
            Name                   = 'Clark Single Opp',
            AccountId              = acc.Id,
            StageName              = 'Prospecting',
            CloseDate              = Date.today().addDays(30),
            Pricebook2Id           = stdPbId,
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
 
        // 200 bulk opps (1 product + charge + discount each)
        List<Opportunity> bulkOpps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            bulkOpps.add(new Opportunity(
                Name                   = 'Clark Bulk Opp ' + i,
                AccountId              = acc.Id,
                StageName              = 'Prospecting',
                CloseDate              = Date.today().addDays(30),
                Pricebook2Id           = stdPbId,
                Additional_Charges__c  = 10,
                Additional_Discount__c = 5
            ));
        }
        insert bulkOpps;
 
        List<OpportunityLineItem> bulkOlis = new List<OpportunityLineItem>();
        for (Opportunity o : bulkOpps) {
            bulkOlis.add(new OpportunityLineItem(
                OpportunityId    = o.Id,
                PricebookEntryId = pbe.Id,
                Quantity         = 1,
                UnitPrice        = 100.00
            ));
        }
        insert bulkOlis;
    }
    // Helpers
  private static Opportunity getSingleOpp() {
        return [SELECT Id, StageName FROM Opportunity WHERE Name = 'Clark Single Opp' LIMIT 1];
    }
    private static List<Opportunity> getBulkOpps() {
        return [SELECT Id, StageName FROM Opportunity WHERE Name LIKE 'Clark Bulk Opp%'];
    }

    // POSITIVE: Single Opp moved to Closed Won
   @IsTest
    static void testClosedWon_CreatesInvoiceAndLineItems() {
        Opportunity opp = getSingleOpp();
 
        Test.startTest();
        opp.StageName = 'Closed Won';
        update opp;
        Test.stopTest();
 
        List<Invoice__c> invoices = [
            SELECT Id, Total_Amount__c, Status__c, Invoice_Date__c, Due_Date__c, Account__c
            FROM   Invoice__c
            WHERE  Opportunity__c = :opp.Id
        ];
        Assert.areEqual(1,            invoices.size(),                'One Invoice expected');
        Assert.areEqual('Draft',      invoices[0].Status__c,         'Status should be Draft');
        Assert.areEqual(230,          invoices[0].Total_Amount__c,   '2×100 + 50 − 20 = 230');
        Assert.areEqual(Date.today(), invoices[0].Invoice_Date__c,   'Invoice date = today');
        Assert.areEqual(Date.today().addDays(30), invoices[0].Due_Date__c, 'Due date = today + 30');
        Assert.isNotNull(invoices[0].Account__c, 'Account must be stamped');
 
        Map<String, Invoice_Line_Item__c> byType = new Map<String, Invoice_Line_Item__c>();
        for (Invoice_Line_Item__c li : [
            SELECT Line_Type__c, Unit_Price__c, Quantity__c,Total_Price__c
            FROM   Invoice_Line_Item__c
            WHERE  Invoice__c = :invoices[0].Id
        ]) { byType.put(li.Line_Type__c, li); }
 
        Assert.areEqual(3,   byType.size(),                                   '3 line items expected');
        Assert.areEqual(100, byType.get('Product').Unit_Price__c,             'Product unit price');
        Assert.areEqual(2,   byType.get('Product').Quantity__c,               'Product quantity');
        Assert.areEqual(200, byType.get('Product').Total_Price__c,'Product total price should be Quantity × Unit Price');
        Assert.areEqual(50,  byType.get('Additional Charge').Unit_Price__c,   'Charge amount');
        Assert.areEqual(50, byType.get('Additional Charge').Total_Price__c,'Additional charge total should match Opportunity value');
        Assert.areEqual(-20, byType.get('Discount').Unit_Price__c,            'Discount is negative');
        Assert.areEqual(-20, byType.get('Discount').Total_Price__c,'Discount total should be negative value');
        Decimal sum = 0;

        for (Invoice_Line_Item__c li : [
            SELECT Total_Price__c
            FROM Invoice_Line_Item__c
            WHERE Invoice__c = :invoices[0].Id
        ]) {
            sum += li.Total_Price__c;
        }

		Assert.areEqual(sum, invoices[0].Total_Amount__c,'Invoice total must equal sum of line items');

    }
    
  
    // NEGATIVE: Stage moves to anything other than Closed Won -> invoice should NOT be created
    
    @IsTest
    static void testNonClosedWonStage_NoInvoiceCreated() {
        Opportunity opp = getSingleOpp();
 
        Test.startTest();
        opp.StageName = 'Needs Analysis';
        update opp;
        Test.stopTest();
 
        Assert.areEqual(0,
            [SELECT COUNT() FROM Invoice__c WHERE Opportunity__c = :opp.Id],
            'No Invoice for a non-Closed Won stage change');
    }
    
    // NEGATIVE: Duplicate prevention - Invoice already exists in DB, trigger must not create a second one.
    
    @IsTest
    static void testDuplicatePrevention_NoSecondInvoiceCreated() {
        Opportunity opp = getSingleOpp();
        Account acc = [SELECT Id FROM Account LIMIT 1];
 
        insert new Invoice__c(
            Opportunity__c  = opp.Id,
            Account__c      = acc.Id,
            Invoice_Date__c = Date.today(),
            Due_Date__c     = Date.today().addDays(30),
            Status__c       = 'Draft',
            Total_Amount__c = 999
        );
 
        Test.startTest();
        opp.StageName = 'Closed Won';
        update opp;
        Test.stopTest();
 
        Assert.areEqual(1,
            [SELECT COUNT() FROM Invoice__c WHERE Opportunity__c = :opp.Id],
            'Duplicate Invoice must not be created');
    }
    
    // BULK: 200+ Opportunities closed at once 
    @IsTest
    static void testBulk_200Opps_AllInvoicesAndLineItemsCreated() {
        List<Opportunity> opps = getBulkOpps();
        for (Opportunity o : opps) { o.StageName = 'Closed Won'; }
 
        Test.startTest();
        update opps;
        Test.stopTest();
 
        Set<Id> oppIds = new Map<Id, Opportunity>(opps).keySet();
 
        Assert.areEqual(200, [SELECT COUNT() FROM Invoice__c WHERE Opportunity__c IN :oppIds],
            '200 Invoices expected');
        Assert.areEqual(600, [
            SELECT COUNT() FROM Invoice_Line_Item__c
            WHERE  Invoice__c IN (SELECT Id FROM Invoice__c WHERE Opportunity__c IN :oppIds)
        ], '3 line items × 200 opps = 600');
    }
}