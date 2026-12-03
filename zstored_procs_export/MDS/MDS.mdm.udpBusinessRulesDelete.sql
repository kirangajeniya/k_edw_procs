-- Database: MDS
-- Schema: mdm
-- Procedure: udpBusinessRulesDelete

/*
exec mdm.udpBusinessRulesDelete 1
*/
/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpBusinessRulesDelete
(
    @RuleIDs        mdm.IdList READONLY,
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
/*WITH*/
AS BEGIN
    SET NOCOUNT ON

    BEGIN TRANSACTION

    -- Delete logical operator groups
    EXEC mdm.udpBusinessRuleLogicalOperatorGroupsDelete @RuleIDs

    -- Delete business rules
    DELETE	
    FROM 	mdm.tblBRBusinessRule
    WHERE	ID IN (SELECT ID FROM @RuleIDs);

    COMMIT TRANSACTION

    SET NOCOUNT OFF
END --proc