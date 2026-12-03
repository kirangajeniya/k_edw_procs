-- Database: MDS
-- Schema: mdm
-- Procedure: udpSecurityPrivilegesMemberDeleteByRoleAccessMUID

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE [mdm].[udpSecurityPrivilegesMemberDeleteByRoleAccessMUID]
(
	@SystemUser_ID          INT,
	@RoleAccess_MUID        UNIQUEIDENTIFIER,
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN
    SET NOCOUNT ON

    DECLARE @RoleAccess_ID		INT

    SELECT @RoleAccess_ID = (SELECT ID from mdm.tblSecurityRoleAccessMember WHERE MUID = @RoleAccess_MUID)

    EXEC mdm.udpSecurityPrivilegesMemberDeleteByRoleAccessID @SystemUser_ID,@RoleAccess_ID

    SET NOCOUNT OFF
END --proc