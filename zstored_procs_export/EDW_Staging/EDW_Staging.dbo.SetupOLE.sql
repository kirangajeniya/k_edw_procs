-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: SetupOLE


/* BEGIN STORED PROCEDURE */

CREATE PROCEDURE SetupOLE
    @SQL VARCHAR(8000) ,
    @ADOconn INT OUTPUT ,	 -- Returned handle to the ADO Connection object
    @ADOcomm INT OUTPUT ,	 -- Returned handle to the ADO Command object
    @ADOrs INT OUTPUT	 -- Returned handle to the ADO Recordset object
AS 
    DECLARE @OLEReturn INT
    DECLARE @ADOcommprop INT	 -- ADO Command object properties pointer
    DECLARE @ADOcommpropVal INT	 -- ADO Command object properties value pointer
    DECLARE @Section VARCHAR(255)
    DECLARE @ErrorObj INT

    SET @Section = 'Create the ADO connection object'
    EXEC @OLEreturn = sp_OACreate 'ADODB.Connection', @ADOconn OUT

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOconn
            GOTO ErrorHandler
        END

    SET @Section = 'Set the provider property to ADsDSOObject to point to Active Directory'
    EXEC @OLEreturn = sp_OASETProperty @ADOconn, 'Provider', 'ADsDSOObject'

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOconn
            GOTO ErrorHandler
        END

    SET @Section = 'Open the ADO connection'
    EXEC @OLEreturn = sp_OAMethod @ADOconn, 'Open'

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOconn
            GOTO ErrorHandler
        END

    SET @Section = 'Create the ADO command object'
    EXEC @OLEreturn = sp_OACreate 'ADODB.Command', @ADOcomm OUT

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcomm
            GOTO ErrorHandler
        END

    SET @Section = 'Set the ADO command object to use the connection object created first'
    EXEC @OLEreturn = sp_OASETProperty @ADOcomm, 'ActiveConnection',
        'Provider=''ADsDSOObject'''

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcomm
            GOTO ErrorHandler
        END

    SET @Section = 'Get a pointer to the properties set of the ADO Command Object'
    EXEC @OLEreturn = sp_OAGetProperty @ADOcomm, 'Properties',
        @ADOcommprop OUT

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcomm
            GOTO ErrorHandler
        END

    SET @Section = 'Set the PageSize property'
    EXEC @OLEreturn = sp_OAMethod @ADOcommprop, 'Item', @ADOcommpropVal OUT,
        'Page Size'

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommprop
            GOTO ErrorHandler
        END

    SET @Section = 'Set the PageSize value'
    EXEC @OLEreturn = sp_OASETProperty @ADOcommpropVal, 'Value', '2000'

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Destroy PageSize token'
    EXEC @OLEReturn = sp_OADestroy @ADOcommpropVal

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Set the SearchScope property to ADS_SCOPE_SUBTREE to search the entire subtree'
    EXEC @OLEreturn = sp_OAMethod @ADOcommprop, 'Item', @ADOcommpropVal OUT,
        'SearchScope'
    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommprop
            GOTO ErrorHandler
        END

    SET @Section = 'Set the SearchScope value'
    EXEC @OLEreturn = sp_OASETProperty @ADOcommpropVal, 'Value', '2' -- ADS_SCOPE_SUBTREE

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Destroy SearchScope token'
    EXEC @OLEReturn = sp_OADestroy @ADOcommpropVal

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Set the Asynchronous property to True'
    EXEC @OLEreturn = sp_OAMethod @ADOcommprop, 'Item', @ADOcommpropVal OUT,
        'Asynchronous'

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommprop
            GOTO ErrorHandler
        END

    SET @Section = 'Set the Asynchronous value'
    EXEC @OLEreturn = sp_OASETProperty @ADOcommpropVal, 'Value', True

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Destroy Asynchronous token'
    EXEC @OLEReturn = sp_OADestroy @ADOcommpropVal

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommpropVal
            GOTO ErrorHandler
        END

    SET @Section = 'Destroy command properties token'
    EXEC @OLEReturn = sp_OADestroy @ADOcommprop

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcommprop
            GOTO ErrorHandler
        END

    SET @Section = 'Create the ADO Recordset to hold the results of the LDAP query'
    EXEC @OLEreturn = sp_OACreate 'ADODB.Recordset', @ADOrs OUT

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOrs
            GOTO ErrorHandler
        END

    SET @Section = 'Set the SQL text of the command object'
    EXEC @OLEreturn = sp_OASETProperty @ADOcomm, 'CommandText', @SQL 

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcomm
            GOTO ErrorHandler
        END

    SET @Section = 'Run the LDAP query and output the results to the ADO Recordset'
    EXEC @OLEreturn = sp_OAMethod @ADOcomm, 'Execute', @ADOrs OUT

    IF @OLEreturn <> 0 
        BEGIN
            SET @ErrorObj = @ADOcomm
            GOTO ErrorHandler
        END

    GOTO Finish

    ErrorHandler:
    EXEC GetOLEError @OLEReturn, @ErrorObj, @Section

    Finish:
    RETURN @OLEreturn

/* END STORED PROCEDURE */
