-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_xmm019


--exec aw_Src.premium_hongkong.usp_load_xmm019

CREATE PROCEDURE premium_hongkong.usp_load_xmm019

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_xmm019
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm019_merge_output'))  
      DROP TABLE ##temp_xmm019_merge_output
    
    CREATE TABLE ##temp_xmm019_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    autoex varchar(4) NULL,
dayexp int NULL,
per_quot bit NULL,
percn bit NULL,
perpol bit NULL,
perqtn bit NULL,
polsta varchar(8) NULL,
rea_man bit NULL,
ren2n3 bit NULL,
staaut bit NULL,
stadef bit NULL,
stades varchar(60) NULL,
staper bit NULL,
staren bit NULL,
zeropr bit NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.xmm019 target
            USING 
            ( SELECT autoex, dayexp, per_quot, percn, perpol, perqtn, polsta, rea_man, ren2n3, staaut, stadef, stades, staper, staren, zeropr
              FROM aw_stg.premium_hongkong.xmm019_Latest
            ) src
            ON ( target.polsta = src.polsta)
            WHEN NOT MATCHED 
              THEN INSERT ( autoex, dayexp, per_quot, percn, perpol, perqtn, polsta, rea_man, ren2n3, staaut, stadef, stades, staper, staren, zeropr
			        )
             VALUES ( src.autoex, src.dayexp, src.per_quot, src.percn, src.perpol, src.perqtn, src.polsta, src.rea_man, src.ren2n3, src.staaut, src.stadef, src.stades, src.staper, src.staren, src.zeropr
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.autoex = src.autoex,
target.dayexp = src.dayexp,
target.per_quot = src.per_quot,
target.percn = src.percn,
target.perpol = src.perpol,
target.perqtn = src.perqtn,
target.polsta = src.polsta,
target.rea_man = src.rea_man,
target.ren2n3 = src.ren2n3,
target.staaut = src.staaut,
target.stadef = src.stadef,
target.stades = src.stades,
target.staper = src.staper,
target.staren = src.staren,
target.zeropr = src.zeropr

            OUTPUT $Action Action_Out, src.autoex, src.dayexp, src.per_quot, src.percn, src.perpol, src.perqtn, src.polsta, src.rea_man, src.ren2n3, src.staaut, src.stadef, src.stades, src.staper, src.staren, src.zeropr
            INTO ##temp_xmm019_merge_output;
 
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
                      
