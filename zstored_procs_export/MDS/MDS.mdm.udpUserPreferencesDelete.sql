-- Database: MDS
-- Schema: mdm
-- Procedure: udpUserPreferencesDelete

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

exec mdm.udpUserPreferencesDelete 1, 'Model'
*/
CREATE PROCEDURE mdm.udpUserPreferencesDelete
(
    @User_ID			INT,
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        DELETE FROM mdm.tblUserPreference
        WHERE 
            [User_ID] = @User_ID;
        RETURN(0);

    END TRY
    --Compensate as necessary
    BEGIN CATCH

        -- Get error info.
        DECLARE
            @ErrorMessage NVARCHAR(4000),
            @ErrorSeverity INT,
            @ErrorState INT,
            @ErrorNumber INT,
            @ErrorLine INT,
            @ErrorProcedure NVARCHAR(126);
        EXEC mdm.udpGetErrorInfo
            @ErrorMessage = @ErrorMessage OUTPUT,
            @ErrorSeverity = @ErrorSeverity OUTPUT,
            @ErrorState = @ErrorState OUTPUT,
            @ErrorNumber = @ErrorNumber OUTPUT,
            @ErrorLine = @ErrorLine OUTPUT,
            @ErrorProcedure = @ErrorProcedure OUTPUT

        SET @ErrorMessage = CONCAT(@ErrorMessage, N', @ErrorNumber = ', @ErrorNumber, N', @ErrorProcedure = "', @ErrorProcedure, N'", line ', @ErrorLine);

        --IF @TranCounter = 0 ROLLBACK TRANSACTION;
        --ELSE IF XACT_STATE() <> -1 ROLLBACK TRANSACTION TX;

        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);

        --On error, return NULL results
        --SELECT @Return_ID = NULL;
        RETURN(1);

    END CATCH;

    SET NOCOUNT OFF;
END; --proc