-- Database: MDS
-- Schema: mdm
-- Procedure: udpVersionGetByMUID

/*
exec mdm.udpVersionGetByMUID '9EC759AA-459D-4807-8774-AAE02B9F04F8'
*/
/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpVersionGetByMUID
(
	@MUID		UNIQUEIDENTIFIER,
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
/*WITH*/
AS BEGIN
	SET NOCOUNT ON

	DECLARE @ID INT
	SELECT @ID = ID FROM mdm.tblModelVersion WHERE MUID = @MUID

	EXEC mdm.udpVersionGetByID @ID

	SET NOCOUNT OFF
END --proc