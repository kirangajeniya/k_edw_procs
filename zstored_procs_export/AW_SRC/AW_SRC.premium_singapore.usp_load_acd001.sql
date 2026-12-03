-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_acd001


--exec aw_Src.premium_singapore.usp_load_acd001

CREATE PROCEDURE premium_singapore.usp_load_acd001

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_acd001
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  27/09/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2813. INC0313691, CCB #7543.
   **     01/07/2020  Punna Reddy         Merge logic change - delete & Reload
   **    07/07/2020  Punna Reddy     Add   recseq  column
   **     09/02/2021  Punna Reddy       Delete the current period  or latest recseq & Reload based on Recseq 
	******************************************************************************/

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50),
		@vn_rows_processed_delete BIGINT,
		@vn_rows_processed_delete_recseq BIGINT,
		@ps_comment_var VARCHAR(8000)
    
    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
	
	DECLARE @curr_period_startdate DATE = 	(   SELECT    TOP 1 CONVERT(DATE,pap.accounting_period_close_date + 1)
												FROM    EDW_PREPROD.dbo.accounting_periods                AS ap
												LEFT JOIN EDW_PREPROD.dbo.accounting_periods    AS pap    ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
												WHERE    ap.accounting_period_date = (		  SELECT   current_partition_date
																							FROM    EDW_PREPROD.dbo.partition_manager
																							WHERE   table_name = 'ALL')
					);
    BEGIN TRY
  
      BEGIN TRANSACTION 
	  --delete current period data
	  DELETE FROM aw_src.premium_singapore.acd001 
	  WHERE entdat >= @curr_period_startdate;

	  SET @vn_rows_processed_delete = ROWCOUNT_BIG()

	  --delete older period data if any
	  DELETE FROM aw_src.premium_singapore.acd001 
	  WHERE recseq IN (	   SELECT   al.recseq
	                       FROM    aw_stg.premium_singapore.acd001_Latest AS al
					   );
	  SET @vn_rows_processed_delete_recseq = ROWCOUNT_BIG()


		INSERT INTO  aw_src.premium_singapore.acd001 ( acno, bptr, branch, cdocno, cjodat, cjono, ctrty1, ctype, docno, entdat, enttim, fptr, matchp, netamt, netloc, prog, rian, syid, trnty1, usrid,recseq)
		SELECT src.acno, src.bptr, src.branch, src.cdocno, src.cjodat, src.cjono, src.ctrty1, src.ctype, src.docno, src.entdat, src.enttim, src.fptr, src.matchp, src.netamt, src.netloc, src.prog, src.rian, src.syid, src.trnty1, src.usrid,src.recseq
		 FROM aw_stg.premium_singapore.acd001_Latest AS src;


        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()

		--generate comment 

		SET @ps_comment_var  = 'Records are deleted for the period starting ' +CONVERT(VARCHAR, @curr_period_startdate, 111)+ 
							':: Deleted count in acd001 for the current period is : ' +CAST(ISNULL(@vn_rows_processed_delete,0) AS VARCHAR)+ 
							':: Deleted count in acd001 recseq for current the period is : ' +CAST(ISNULL(@vn_rows_processed_delete_recseq,0) AS VARCHAR)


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
            @pn_error_number = @vn_error, @ps_comment = @ps_comment_var,
            @pn_max_processed_event_id = @vn_max_event_id  
                    
      COMMIT TRANSACTION 
            
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      
