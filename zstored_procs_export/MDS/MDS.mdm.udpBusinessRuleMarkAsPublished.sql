-- Database: MDS
-- Schema: mdm
-- Procedure: udpBusinessRuleMarkAsPublished

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

exec mdm.udpBusinessRuleMarkAsPublished 1,1,31
*/
CREATE PROCEDURE mdm.udpBusinessRuleMarkAsPublished
(
    @Entity_ID      INT,  
    @MemberType_ID  TINYINT,  
    @CorrelationID  UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability  
)  
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN  
    SET NOCOUNT ON  
  
    DECLARE @UpdatedBRs TABLE  
    (  
         ID INT PRIMARY KEY  
        ,NewStatusID INT NOT NULL DEFAULT -1  
    );  
    DECLARE @DeleteBRs mdm.IdList;  
      
    -- Update status of business rules  
    UPDATE tblBRBusinessRule   
    SET Status_ID = mdm.udfBusinessRuleGetNewStatusID(6, br.Status_ID)   
    OUTPUT inserted.ID, inserted.Status_ID INTO @UpdatedBRs  
    FROM  
        mdm.tblBRBusinessRule br   
    WHERE br.Entity_ID = @Entity_ID  
        AND br.MemberType_ID = @MemberType_ID  
  
    -- Delete any business rules that have a status of 'Delete Pending'  
    INSERT INTO @DeleteBRs (ID) SELECT ID FROM @UpdatedBRs WHERE NewStatusID = 6  
    EXEC mdm.udpBusinessRulesDelete @DeleteBRs  
  
    --If there are any business rules that have NO actions then update their status to Undefined.  
    UPDATE	tblBRBusinessRule   
    SET	Status_ID = 0 -- Undefined  
    WHERE ID IN (   
        SELECT BusinessRule_ID   
        FROM mdm.viw_SYSTEM_SCHEMA_BUSINESSRULES   
        WHERE BusinessRule_ID IN (SELECT ID FROM @UpdatedBRs EXCEPT SELECT ID FROM @DeleteBRs) -- Exclude deleted BRs.  No need to update them.  
        EXCEPT -- exclude rules that have actions   
        SELECT DISTINCT br.ID   
        FROM mdm.tblBRItem item  
        INNER JOIN mdm.tblBRLogicalOperatorGroup lg ON item.BRLogicalOperatorGroup_ID = lg.ID
        INNER JOIN mdm.tblBRBusinessRule br ON lg.BusinessRule_ID = br.ID
        INNER JOIN mdm.viw_SYSTEM_SCHEMA_BUSINESSRULE_ITEMTYPES i  
        ON item.BRItemAppliesTo_ID = i.AppliesTo_ID AND (i.BRTypeID = 2 OR i.BRTypeID = 3) --Action 
    )  
      
    SET NOCOUNT OFF  
END --proc