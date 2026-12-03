-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm066


--exec aw_Src.premium_singapore.usp_load_xmm066

CREATE PROCEDURE premium_singapore.usp_load_xmm066

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm066
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  01/12/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
	******************************************************************************/

    SET NOCOUNT ON
	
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
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm066_merge_output'))  
      DROP TABLE ##temp_xmm066_merge_output
    
    CREATE TABLE ##temp_xmm066_merge_output (
      MergeAction           VARCHAR (10)   NULL, 
      r_text varchar(6) NULL,
      i_text varchar(6) NULL,
      it_def bit NULL,
      fptr01 bigint NULL,
      bptr01 bigint NULL,
      fptr02 bigint NULL,
      bptr02 bigint NULL,
      prarea int NULL
    )
      
    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm066 target
            USING 
            ( SELECT r_text, i_text, it_def, fptr01, bptr01, fptr02, bptr02, prarea
              FROM aw_stg.premium_singapore.xmm066_Latest
            ) src
            ON ( target.fptr01 = src.fptr01 AND target.bptr01 = src.bptr01
             AND target.r_text = src.r_text
             AND target.i_text = src.i_text)
            WHEN NOT MATCHED 
              THEN INSERT ( r_text, i_text, it_def, fptr01, bptr01, fptr02, bptr02, prarea
			        )
             VALUES ( src.r_text, src.i_text, src.it_def, src.fptr01, src.bptr01, src.fptr02, src.bptr02, src.prarea
              )
            WHEN MATCHED
              THEN UPDATE SET
              target.r_text = src.r_text, 
              target.i_text = src.i_text,
              target.it_def = src.it_def,
              target.fptr01 = src.fptr01,
              target.bptr01 = src.bptr01,
              target.fptr02 = src.fptr02,
              target.bptr02 = src.bptr02,
              target.prarea = src.prarea

            OUTPUT $Action Action_Out, src.r_text, src.i_text, src.it_def, src.fptr01, src.bptr01, src.fptr02, src.bptr02, src.prarea
            INTO ##temp_xmm066_merge_output;
 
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
                      
