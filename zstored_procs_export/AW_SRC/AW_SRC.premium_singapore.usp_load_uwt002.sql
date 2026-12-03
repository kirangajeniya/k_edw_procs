-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwt002


--exec aw_Src.premium_singapore.usp_load_uwt002


CREATE PROCEDURE premium_singapore.usp_load_uwt002

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwt002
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


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwt002_merge_output'))  
      DROP TABLE ##temp_uwt002_merge_output
    
    CREATE TABLE ##temp_uwt002_merge_output (
      MergeAction           VARCHAR (10)   NULL,
      [policy] varchar(64) NULL,
      [rencnt] int NULL,
      [endcnt] int NULL,
      [prog] varchar(24) NULL,
      [usrid] varchar(24) NULL,
      [entdat] date NULL,
      [enttim] varchar(32) NULL,
      [usridr] varchar(24) NULL,
      [reldat] date NULL,
      [reltim] varchar(32) NULL,
      [usridd] varchar(24) NULL,
      [deldat] date NULL,
      [deltim] varchar(32) NULL,
      [progd] varchar(24) NULL,
      [trndat] date
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwt002 target
            USING 
            ( SELECT REPLACE(policy, ' ', '') AS policy, rencnt, endcnt, prog, usrid, entdat, enttim, usridr, reldat, reltim
            , usridd, deldat, deltim, progd, trndat
              FROM aw_stg.premium_singapore.uwt002_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt
                 AND target.trndat = target.trndat
                 AND target.deldat = src.deldat
                 AND target.deltim = src.deltim
               )
            WHEN NOT MATCHED 
              THEN INSERT ( policy, rencnt, endcnt, prog, usrid, entdat, enttim, usridr, reldat, reltim
              , usridd, deldat, deltim, progd, trndat
			        )
             VALUES ( src.policy, src.rencnt, src.endcnt, src.prog, src.usrid, src.entdat, src.enttim, src.usridr, src.reldat
             , src.reltim, src.usridd, src.deldat, src.deltim, src.progd, src.trndat 
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.policy = src.policy,
                target.rencnt = src.rencnt,
                target.endcnt = src.endcnt,
                target.prog = src.prog,
                target.usrid = src.usrid,
                target.entdat = src.entdat,
                target.enttim = src.enttim,
                target.usridr = src.usridr,
                target.reldat = src.reldat,
                target.reltim = src.reltim,
                target.usridd = src.usridd,
                target.deldat = src.deldat,
                target.deltim = src.deltim,
                target.progd = src.progd,
                target.trndat = src.trndat

            OUTPUT $Action Action_Out, src.policy, src.rencnt, src.endcnt, src.prog, src.usrid, src.entdat, src.enttim
            , src.usridr, src.reldat, src.reltim, src.usridd, src.deldat, src.deltim, src.progd, src.trndat
            INTO ##temp_uwt002_merge_output;
 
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
                      
