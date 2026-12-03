-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm511


--exec aw_Src.premium_singapore.usp_load_uwm511

CREATE PROCEDURE premium_singapore.usp_load_uwm511

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm511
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm511_merge_output'))  
      DROP TABLE ##temp_uwm511_merge_output
    
    CREATE TABLE ##temp_uwm511_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bckdat date NULL,
depdat date NULL,
syid varchar(4) NULL,
vesno varchar(12) NULL,
voyae bit NULL,
voyde1 varchar(120) NULL,
voyde2 varchar(120) NULL,
voylim varchar(2) NULL,
voyno varchar(12) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwm511 target
            USING 
            ( SELECT bckdat, depdat, syid, vesno, voyae, voyde1, voyde2, voylim, voyno
              FROM aw_stg.premium_singapore.uwm511_Latest
            ) src
            ON ( target.vesno = src.vesno AND target.voyno = src.voyno AND target.depdat = src.depdat)
            WHEN NOT MATCHED 
              THEN INSERT ( bckdat, depdat, syid, vesno, voyae, voyde1, voyde2, voylim, voyno
			        )
             VALUES ( src.bckdat, src.depdat, src.syid, src.vesno, src.voyae, src.voyde1, src.voyde2, src.voylim, src.voyno
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bckdat = src.bckdat,
target.depdat = src.depdat,
target.syid = src.syid,
target.vesno = src.vesno,
target.voyae = src.voyae,
target.voyde1 = src.voyde1,
target.voyde2 = src.voyde2,
target.voylim = src.voylim,
target.voyno = src.voyno

            OUTPUT $Action Action_Out, src.bckdat, src.depdat, src.syid, src.vesno, src.voyae, src.voyde1, src.voyde2, src.voylim, src.voyno
            INTO ##temp_uwm511_merge_output;
 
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
                      
