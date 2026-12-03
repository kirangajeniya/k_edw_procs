-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm017


--exec aw_Src.premium_singapore.usp_load_xmm017

CREATE PROCEDURE premium_singapore.usp_load_xmm017

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm017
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm017_merge_output'))  
      DROP TABLE ##temp_xmm017_merge_output
    
    CREATE TABLE ##temp_xmm017_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    md_cl varchar(2) NULL,
multip int NULL,
uom_c varchar(4) NULL,
uom_dl varchar(90) NULL,
uom_ds varchar(40) NULL,
uom_ed varchar(16) NULL,
uom_mdl varchar(90) NULL,
uom_rt varchar(90) NULL,
uom15 varchar(30) NULL,
uomdlt varchar(90) NULL,
uomdst varchar(40) NULL,
uomrtt varchar(90) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm017 target
            USING 
            ( SELECT md_cl, multip, uom_c, uom_dl, uom_ds, uom_ed, uom_mdl, uom_rt, uom15, uomdlt, uomdst, uomrtt
              FROM aw_stg.premium_singapore.xmm017_Latest
            ) src
            ON ( target.uom_c = src.uom_c)
            WHEN NOT MATCHED 
              THEN INSERT ( md_cl, multip, uom_c, uom_dl, uom_ds, uom_ed, uom_mdl, uom_rt, uom15, uomdlt, uomdst, uomrtt
			        )
             VALUES ( src.md_cl, src.multip, src.uom_c, src.uom_dl, src.uom_ds, src.uom_ed, src.uom_mdl, src.uom_rt, src.uom15, src.uomdlt, src.uomdst, src.uomrtt
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.md_cl = src.md_cl,
target.multip = src.multip,
target.uom_c = src.uom_c,
target.uom_dl = src.uom_dl,
target.uom_ds = src.uom_ds,
target.uom_ed = src.uom_ed,
target.uom_mdl = src.uom_mdl,
target.uom_rt = src.uom_rt,
target.uom15 = src.uom15,
target.uomdlt = src.uomdlt,
target.uomdst = src.uomdst,
target.uomrtt = src.uomrtt

            OUTPUT $Action Action_Out, src.md_cl, src.multip, src.uom_c, src.uom_dl, src.uom_ds, src.uom_ed, src.uom_mdl, src.uom_rt, src.uom15, src.uomdlt, src.uomdst, src.uomrtt
            INTO ##temp_xmm017_merge_output;
 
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
                      
