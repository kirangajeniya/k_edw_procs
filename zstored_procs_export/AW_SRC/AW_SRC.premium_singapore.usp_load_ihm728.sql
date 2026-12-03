-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_ihm728


--exec aw_Src.premium_singapore.usp_load_ihm728

CREATE PROCEDURE premium_singapore.usp_load_ihm728

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_ihm728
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_ihm728_merge_output'))  
      DROP TABLE ##temp_ihm728_merge_output
    
    CREATE TABLE ##temp_ihm728_merge_output (
      MergeAction           VARCHAR (10)   NULL,    
      ausrid varchar(24) NULL,
      class varchar(30) NULL,
      hdlimf numeric(15,0) NULL,
      hdlimt numeric(15,0) NULL,
      salimf numeric(15,0) NULL,
      salimt numeric(15,0) NULL,
      cpelimf numeric(15,0) NULL,
      cpelimt numeric(15,0) NULL,
      adjlimf numeric(15,0) NULL,
      adjlimt numeric(15,0) NULL,
      entusr varchar(12) NULL,
      entdat date,
      enttim varchar(16) NULL,
      updusr varchar(12) NULL,
      upddat date,
      updtim varchar(16)          
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.ihm728 target
            USING 
            ( SELECT ausrid, class, hdlimf, hdlimt, salimf, salimt, cpelimf, cpelimt, adjlimf
                   , adjlimt,entusr, entdat,enttim, updusr, upddat, updtim
              FROM aw_stg.premium_singapore.ihm728_Latest
            ) src
            ON ( target.ausrid = src.ausrid AND target.class = src.class)
            WHEN NOT MATCHED 
              THEN INSERT ( ausrid, class, hdlimf, hdlimt, salimf, salimt, cpelimf, cpelimt, adjlimf
                   , adjlimt,entusr, entdat,enttim, updusr, upddat, updtim
			        )
             VALUES ( src.ausrid, src.class, src.hdlimf, src.hdlimt, src.salimf, src.salimt, src.cpelimf
                    , src.cpelimt, src.adjlimf, src.adjlimt,src.entusr, src.entdat,src.enttim, src.updusr
                    , src.upddat, src.updtim
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.ausrid = src.ausrid,
                target.class = src.class,
                target.hdlimf = src.hdlimf,
                target.hdlimt = src.hdlimt,
                target.salimf = src.salimf,
                target.salimt = src.salimt,
                target.cpelimf = src.cpelimf,
                target.cpelimt = src.cpelimt,
                target.adjlimf = src.adjlimf,
                target.adjlimt = src.adjlimt,
                target.entusr = src.entusr,
                target.entdat = src.entdat,
                target.enttim = src.enttim,
                target.updusr = src.updusr,
                target.upddat = src.upddat,
                target.updtim = src.updtim
            WHEN NOT MATCHED BY SOURCE
              THEN DELETE

            OUTPUT $Action Action_Out, src.ausrid, src.class, src.hdlimf, src.hdlimt, src.salimf, src.salimt, src.cpelimf
                    , src.cpelimt, src.adjlimf, src.adjlimt,src.entusr, src.entdat,src.enttim, src.updusr
                    , src.upddat, src.updtim
            INTO ##temp_ihm728_merge_output;
 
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
                      
