-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uxm124


--exec aw_Src.premium_singapore.usp_load_uxm124

CREATE PROCEDURE premium_singapore.usp_load_uxm124

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uxm124
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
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



    BEGIN TRY
  
      BEGIN TRANSACTION 

	      -- Create a global (##) temporary table to hold the output of the merge
        IF EXISTS (SELECT *  
             FROM   TEMPDB.DBO.SYSOBJECTS  
             WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uxm124_merge_output'))  
          DROP TABLE ##temp_uxm124_merge_output
        
        CREATE TABLE ##temp_uxm124_merge_output (
          MergeAction           VARCHAR (10)   NULL,
          cont_desc varchar(16) NULL,
          cont_site varchar(16) NULL,
          cont_value varchar(60) NULL,
          endcnt int NULL,
          noemp int NULL,
          policy varchar(32) NULL,
          rencnt int NULL,
          riskgp int NULL,
          riskno int NULL
          )
             
			   MERGE aw_src.premium_singapore.uxm124 target
            USING
            ( SELECT cont_desc, cont_site, cont_value, endcnt, noemp, REPLACE(policy, ' ', '') AS policy, rencnt, riskgp, riskno
              FROM aw_stg.premium_singapore.uxm124_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt
             AND target.riskgp = src.riskgp AND target.riskno = src.riskno)
            WHEN NOT MATCHED 
              THEN INSERT ( cont_desc, cont_site, cont_value, endcnt, noemp, policy, rencnt, riskgp, riskno
			        )
             VALUES ( src.cont_desc, src.cont_site, src.cont_value, src.endcnt, src.noemp, src.policy, src.rencnt, src.riskgp, src.riskno
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.cont_desc = src.cont_desc,
                target.cont_site = src.cont_site,
                target.cont_value = src.cont_value,
                target.endcnt = src.endcnt,
                target.noemp = src.noemp,
                target.policy = src.policy,
                target.rencnt = src.rencnt,
                target.riskgp = src.riskgp,
                target.riskno = src.riskno

            OUTPUT $Action MergeAction, src.cont_desc, src.cont_site, src.cont_value, src.endcnt, src.noemp, src.policy, src.rencnt, src.riskgp, src.riskno
            INTO ##temp_uxm124_merge_output;
 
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
                      
