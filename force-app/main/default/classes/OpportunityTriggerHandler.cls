/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: OpportunityTriggerHandler class for OpportunityTrigger. Creates Invoice__c and Invoice_Line_Item__c(s) after update as per the condition
* Condition: Stage = Closed Won & Prevent duplicate Invoice creation. 
*/
public with sharing class OpportunityTriggerHandler {
    public static Boolean isRunning = false; //recursion prevention flag

    public static void afterUpdateHandler(List<Opportunity> newOppsList, Map<Id, Opportunity> oldOppsMap){
        Set<Id> closedWonOppIds = new Set<Id>(); 
        List<Invoice__c> invoicesToCreate = new List<Invoice__c>();
        //Collect newly closed Opportunity Ids
        for (Opportunity opp : newOppsList) {
            Opportunity oldOpp = oldOppsMap.get(opp.Id);
            if (opp.StageName == 'Closed Won' && oldOpp.StageName != 'Closed Won') {
                closedwonOppIds.add(opp.Id);  
    }
}
if (closedwonOppIds.isEmpty()) return;
    //Duplicate prevention
    Set<Id> alreadyInvoiced = new Set<Id>();
    for (Invoice__c existing : [
            SELECT Opportunity__c
            FROM   Invoice__c
            WHERE  Opportunity__c IN :closedWonOppIds
        ]) {
            alreadyInvoiced.add(existing.Opportunity__c);
        }
//Query Opportunity data for Total amount calculation 
Map<Id, Opportunity> oppDataMap = new Map<Id, Opportunity>([
            SELECT Id,
                   AccountId,
                   Additional_Charges__c,
                   Additional_Discount__c,
                   (SELECT OpportunityId,
                           Product2.Name,
                           Quantity,
                           UnitPrice,
                           Description
                    FROM   OpportunityLineItems)
            FROM   Opportunity
            WHERE  Id IN :closedWonOppIds
        ]);      
//Create Invoice Record
List<Invoice__c> invoicesToInsert = new List<Invoice__c>();

for (Opportunity opp : oppDataMap.values()) {
            if (alreadyInvoiced.contains(opp.Id)) continue;
            //calculate total
            Decimal productTotal = 0;
            for (OpportunityLineItem oli : opp.OpportunityLineItems) {
                productTotal += (oli.Quantity * oli.UnitPrice);
            }
            Decimal charges  = opp.Additional_Charges__c  ?? 0;
            Decimal discount = opp.Additional_Discount__c ?? 0;
            Decimal total = productTotal + charges - discount;
            invoicesToInsert.add(new Invoice__c(
                Opportunity__c  = opp.Id,
                Account__c      = opp.AccountId,
                Invoice_Date__c = Date.today(),
                Due_Date__c     = Date.today().addDays(30),
                Status__c       = 'Draft',
                Total_Amount__c = total
            ));
        }
        if (!invoicesToInsert.isEmpty()) {
            insert invoicesToInsert;
        }else {
            return;
        }
        //Map opp Id to invoice Id
        Map<Id,Id>oppToInvoiceId = new Map<Id,Id>();
        for(Invoice__c inv : invoicesToInsert){
            oppToInvoiceId.put(inv.Opportunity__c, inv.Id);
        }
        //Create Invoice line items
        List<Invoice_Line_Item__c> invoiceLineItems = new List<Invoice_Line_Item__c>();

        for (Opportunity opp : oppDataMap.values()){
    Id invoiceId = oppToInvoiceId.get(opp.Id);
    if (invoiceId == null) continue;
    // Product lines
    for (OpportunityLineItem oli :opp.OpportunityLineItems){
            invoiceLineItems.add(new Invoice_Line_Item__c(
                    Invoice__c     = invoiceId,
                    Line_Type__c   = 'Product',
                    Description__c = oli.Product2?.Name,
                    Quantity__c    = oli.Quantity,
                    Unit_Price__c  = oli.UnitPrice,
                	Total_Price__c = oli.Quantity * oli.UnitPrice
                
                ));
        }
        //Additional charges
        Decimal charges = opp.Additional_Charges__c ?? 0;
        if (charges > 0) {
                invoiceLineItems.add(new Invoice_Line_Item__c(
                    Invoice__c     = invoiceId,
                    Line_Type__c   = 'Additional Charge',
                    Description__c = 'Additional Charges',
                    Quantity__c    = 1,
                    Unit_Price__c  = charges,
                    Total_Price__c = charges
                ));
        }
        //Discount
        Decimal discount = opp.Additional_Discount__c ?? 0;
        if (discount > 0) {
                invoiceLineItems.add(new Invoice_Line_Item__c(
                    Invoice__c     = invoiceId,
                    Line_Type__c   = 'Discount',
                    Description__c = 'Discount Applied',
                    Quantity__c    = 1,
                    Unit_Price__c  = discount * -1,
					Total_Price__c = -discount
                ));
            }
        }
        if (!invoiceLineItems.isEmpty()) insert invoiceLineItems;
}
}