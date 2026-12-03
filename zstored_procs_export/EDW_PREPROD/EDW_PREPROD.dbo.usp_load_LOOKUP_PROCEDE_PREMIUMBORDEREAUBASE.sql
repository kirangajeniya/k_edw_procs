-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**		28Sep2017	Carlos G		Performance tunning
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE

		SELECT	DISTINCT
                LOOKUP_DRAGON_RI_TREATY.TREATYNAME,
                LOOKUP_DRAGON_RI_TREATY.EDW_CededPolicyNumber,
                LOOKUP_DRAGON_RI_TREATY.COMMUTEFLAG,
                LOOKUP_DRAGON_RI_TREATY.COMMUTEDATE
		INTO	#commuted
        FROM	EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY LOOKUP_DRAGON_RI_TREATY

        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_PREMIUMBORDEREAUBASE
                ( Policy_Number ,
                  PremiumUSD ,
                  Inception_Date ,
                  Expiry_Date ,
                  Policy_Section_Detail_Code ,
                  COMMUTEDATE ,
                  COMMUTEFLAG ,
                  Accounting_Period_Month ,
                  Ceded_Policy_Number,
				  DRG_Coverage
					
                )
                SELECT  treatyprem.Policy_Number ,
                        CASE WHEN commuted.COMMUTEFLAG IS NULL
                             THEN premquery.Premium__USD_
                             ELSE CASE WHEN commuted.COMMUTEFLAG = 'Y'
                                            AND premquery.Accounting_Period_Date < = commuted.COMMUTEDATE
                                       THEN premquery.Premium__USD_
                                       ELSE 0
                                  END
                        END AS PremiumUSD ,
                        premquery.Inception_Date ,
                        premquery.Expiry_Date ,
                        premquery.Policy_Section_Detail_Code COLLATE Latin1_General_CI_AI AS Policy_Section_Detail_Code ,
                        commuted.COMMUTEDATE ,
                        commuted.COMMUTEFLAG ,
                        premquery.Accounting_Period_Month ,
                        treatyprem.Ceded_Policy_Number,
						premquery.DRG_Coverage
                FROM    EDW_PREPROD.DBO.LOOKUP_PROCEDE_TREATYPREM treatyprem
                        LEFT OUTER JOIN #commuted commuted ON treatyprem.Ceded_Policy_Number = commuted.EDW_CededPolicyNumber
                        INNER JOIN -- prem query
                        EDW_PREPROD.DBO.LOOKUP_PROCEDE_PREMQUERY premquery ON treatyprem.Policy_Number = premquery.Policy_Number COLLATE database_default
                                                              AND treatyprem.Policy_Section_Detail_Code = premquery.Policy_Section_Detail_Code COLLATE database_default
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

