-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_manage_RS_RI_ACCT_indexes


CREATE PROCEDURE dbo.usp_manage_RS_RI_ACCT_indexes
    (
      @ps_run_type AS VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_manage_RS_RI_ACCT_indexes
	**		Desc:	Used to drop and create indexes as part of lloyds load
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		11/03/2011	Neil Reilly		Initial Version
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
		

        IF @ps_run_type = 'create' 
            BEGIN
	
	
                IF NOT EXISTS ( SELECT  1
                                FROM    EDW_PREPROD.sys.sysindexes
                                WHERE   name = 'test_index_1'
                                        AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                           'TABLE') ) 
                    BEGIN
                        CREATE NONCLUSTERED INDEX test_index_1
                        ON [WHSUSR].[RS_RI_ACCT] ([BYLINE_KEY_ORIGINAL])
                        INCLUDE ([TIRS_ACCT_RGTN_DAY__OID],[DAC_ASST_USD])
                    END


                IF NOT EXISTS ( SELECT  1
                                FROM    EDW_PREPROD.sys.sysindexes
                                WHERE   name = 'test_index_2'
                                        AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                           'TABLE') ) 
                    BEGIN
                        CREATE NONCLUSTERED INDEX test_index_2
                        ON [WHSUSR].[RS_RI_ACCT] ([MainChildFlag])
                        INCLUDE ([TIRS_ACCT_RGTN_DAY__OID],[PremiumFlag])
                    END

                IF NOT EXISTS ( SELECT  1
                                FROM    EDW_PREPROD.sys.sysindexes
                                WHERE   name = 'test_index_3'
                                        AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                           'TABLE') ) 
                    BEGIN
                        CREATE NONCLUSTERED INDEX test_index_3
                        ON [WHSUSR].[RS_RI_ACCT] ([MainChildFlag])
                        INCLUDE ([PremiumFlag],[ACCT_RGTN_DAY])
                    END
    
    
                IF NOT EXISTS ( SELECT  1
                                FROM    EDW_PREPROD.sys.sysindexes
                                WHERE   name = 'test_index_4'
                                        AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                           'TABLE') ) 
                    BEGIN
                        CREATE NONCLUSTERED INDEX test_index_4
                        ON [WHSUSR].[RS_RI_ACCT] ([MainChildFlag])
                        INCLUDE ([TIRS_ACCT_RGTN_DAY__OID],[PremiumFlag],[ACCT_RGTN_DAY_NEW])
                    END    
	
            END



        IF @ps_run_type = 'drop' 
            BEGIN
	



                IF EXISTS ( SELECT  1
                            FROM    EDW_PREPROD.sys.sysindexes
                            WHERE   name = 'test_index_1'
                                    AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                       'TABLE') ) 
                    BEGIN
                        DROP INDEX test_index_1
        ON [WHSUSR].[RS_RI_ACCT] 
        
                    END


                IF EXISTS ( SELECT  1
                            FROM    EDW_PREPROD.sys.sysindexes
                            WHERE   name = 'test_index_2'
                                    AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                       'TABLE') ) 
                    BEGIN
                        DROP INDEX test_index_2
        ON [WHSUSR].[RS_RI_ACCT] 
                    END

                IF EXISTS ( SELECT  1
                            FROM    EDW_PREPROD.sys.sysindexes
                            WHERE   name = 'test_index_3'
                                    AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                       'TABLE') ) 
                    BEGIN
                        DROP INDEX test_index_3
        ON [WHSUSR].[RS_RI_ACCT] 
                    END
    
    
                IF EXISTS ( SELECT  1
                            FROM    EDW_PREPROD.sys.sysindexes
                            WHERE   name = 'test_index_4'
                                    AND id = OBJECT_ID('WHSUSR.RS_RI_ACCT',
                                                       'TABLE') ) 
                    BEGIN
                        DROP INDEX test_index_4
        ON [WHSUSR].[RS_RI_ACCT] 
                    END    

            END 

						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading tbl_staging_lookup_lloyds_genius between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

