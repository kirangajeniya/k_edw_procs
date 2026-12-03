-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm070


--exec aw_Src.premium_singapore.usp_load_xmm070

CREATE PROCEDURE premium_singapore.usp_load_xmm070

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm070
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm070_merge_output'))  
      DROP TABLE ##temp_xmm070_merge_output
    
    CREATE TABLE ##temp_xmm070_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    class varchar(8) NULL,
cpc_cd varchar(6) NULL,
cpc_ld varchar(80) NULL,
cpc_sd varchar(12) NULL,
doctxtf varchar(6) NULL,
doctxtt varchar(6) NULL,
no_kfk int NULL,
no_s2e int NULL,
payrec varchar(2) NULL,
pne varchar(2) NULL,
prtkfk bit NULL,
prtkfkiln varchar(2) NULL,
prts2e bit NULL,
prts2eiln varchar(2) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm070 target
            USING 
            ( SELECT class, cpc_cd, cpc_ld, cpc_sd, doctxtf, doctxtt, no_kfk, no_s2e, payrec, pne, prtkfk, prtkfkiln, prts2e, prts2eiln
              FROM aw_stg.premium_singapore.xmm070_Latest
            ) src
            ON ( target.class = src.class AND target.cpc_cd = src.cpc_cd)
            WHEN NOT MATCHED 
              THEN INSERT ( class, cpc_cd, cpc_ld, cpc_sd, doctxtf, doctxtt, no_kfk, no_s2e, payrec, pne, prtkfk, prtkfkiln, prts2e, prts2eiln
			        )
             VALUES ( src.class, src.cpc_cd, src.cpc_ld, src.cpc_sd, src.doctxtf, src.doctxtt, src.no_kfk, src.no_s2e, src.payrec, src.pne, src.prtkfk, src.prtkfkiln, src.prts2e, src.prts2eiln
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.class = src.class,
target.cpc_cd = src.cpc_cd,
target.cpc_ld = src.cpc_ld,
target.cpc_sd = src.cpc_sd,
target.doctxtf = src.doctxtf,
target.doctxtt = src.doctxtt,
target.no_kfk = src.no_kfk,
target.no_s2e = src.no_s2e,
target.payrec = src.payrec,
target.pne = src.pne,
target.prtkfk = src.prtkfk,
target.prtkfkiln = src.prtkfkiln,
target.prts2e = src.prts2e,
target.prts2eiln = src.prts2eiln

            OUTPUT $Action Action_Out, src.class, src.cpc_cd, src.cpc_ld, src.cpc_sd, src.doctxtf, src.doctxtt, src.no_kfk, src.no_s2e, src.payrec, src.pne, src.prtkfk, src.prtkfkiln, src.prts2e, src.prts2eiln
            INTO ##temp_xmm070_merge_output;
 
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
                      
