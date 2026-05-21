/**
* Project Name: Clark Invoice Generation Assignment 
* Author: Minal Patil
* Purpose: OpportunityTrigger to creates Invoice__c and Invoice_Line_Item__c(s) after update
* Condition: Stage = Closed Won & Prevent duplicate Invoice creation. 
*/
trigger OpportunityTrigger on Opportunity (after update) {
    if(trigger.isAfter && trigger.isUpdate){
        if(!OpportunityTriggerHandler.isRunning){
            OpportunityTriggerHandler.isRunning = true;
            OpportunityTriggerHandler.afterUpdateHandler(Trigger.new, Trigger.oldMap);
        }
    }
}