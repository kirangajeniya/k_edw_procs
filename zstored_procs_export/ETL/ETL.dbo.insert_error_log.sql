-- Database: ETL
-- Schema: dbo
-- Procedure: insert_error_log


CREATE PROCEDURE dbo.insert_error_log
	-- Add the parameters for the stored procedure here
    @called_from_catch_block BIT = 1 ,
    @process_name VARCHAR(128) ,
    @object_name VARCHAR(128) = NULL ,
    @user_message VARCHAR(8000) = NULL ,
    @status TINYINT = 0 ,
    @remedy VARCHAR(8000) = NULL ,
    @error_record_key BIGINT = NULL ,
    @SQLErrorNumber INT = NULL ,
    @SQLErrorProcedure NVARCHAR(200) = NULL
AS 
    DECLARE @SQLErrorSeverity INT ,
        @SQLErrorState INT ,
        @SQLErrorLine INT ,
        @SQLErrorMessage NVARCHAR(4000) ,
        @Print_Message VARCHAR(8000) ;

    BEGIN
  -- SET NOCOUNT ON added to prevent extra result sets from
  -- interfering with SELECT statements.
        SET NOCOUNT ON ;

        BEGIN TRY
            IF ( @called_from_catch_block = 1 ) 
                BEGIN
                    SELECT  @SQLErrorMessage = ERROR_MESSAGE() ,
                            @SQLErrorNumber = ERROR_NUMBER() ,
                            @SQLErrorSeverity = ERROR_SEVERITY() ,
                            @SQLErrorState = ERROR_STATE() ,
                            @SQLErrorLine = ERROR_LINE() ,
                            @SQLErrorProcedure = ERROR_PROCEDURE() ;
                END ;
	
    -- Return if inside an uncommittable transaction.
    -- Data insertion/modification is not allowed when 
    -- a transaction is in an uncommittable state.
    
            IF XACT_STATE() = -1 
                BEGIN
                    PRINT 'Cannot log error since the current transaction is in an uncommittable state. '
                        + 'Rollback the transaction before executing ft_insert_error_log in order to successfully log error information.' ;
                    RETURN ;
                END ;

    -- Insert statements for procedure here
            INSERT  ETL.dbo.error_log
                    ( process_name ,
                      object_name ,
                      user_message ,
                      SQLErrorMessage ,
                      SQLErrorNumber ,
                      SQLErrorSeverity ,
                      SQLErrorState ,
                      SQLErrorLine ,
                      SQLErrorProcedure ,
                      status ,
                      remedy ,
                      error_record_key
                    )
            VALUES  ( @process_name ,
                      @object_name ,
                      @user_message ,
                      @SQLErrorMessage ,
                      @SQLErrorNumber ,
                      @SQLErrorSeverity ,
                      @SQLErrorState ,
                      @SQLErrorLine ,
                      @SQLErrorProcedure ,
                      @status ,
                      @remedy ,
                      @error_record_key
                    ) ;

        END TRY

        BEGIN CATCH
  
            DECLARE @ErrorMessage NVARCHAR(4000) ;
            DECLARE @ErrorSeverity INT ;
            DECLARE @ErrorState INT ;

            SELECT  @ErrorMessage = ERROR_MESSAGE() ,
                    @ErrorSeverity = ERROR_SEVERITY() ,
                    @ErrorState = ERROR_STATE() ;

            PRINT 'An error occurred in stored procedure insert_error_log: ' ;
    -- Print error information. 
            SET @Print_Message = 'Error '
                + CONVERT(VARCHAR(50), ERROR_NUMBER()) + ', Severity '
                + CONVERT(VARCHAR(5), ERROR_SEVERITY()) + ', State '
                + CONVERT(VARCHAR(5), ERROR_STATE()) + ', Procedure '
                + ISNULL(ERROR_PROCEDURE(), '-') + ', Line '
                + CONVERT(VARCHAR(5), ERROR_LINE()) ;
            PRINT @Print_Message ;
            PRINT ERROR_MESSAGE() ;

    -- Use RAISERROR inside the CATCH block to return error
            RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState) ;
        END CATCH ;

    END ;

