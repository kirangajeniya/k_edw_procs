-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clt002


--exec aw_Src.premium_labuan.usp_load_clt002


CREATE PROCEDURE premium_labuan.usp_load_clt002

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clt002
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clt002_merge_output'))  
      DROP TABLE ##temp_clt002_merge_output
    
    CREATE TABLE ##temp_clt002_merge_output (
      MergeAction           VARCHAR (10)   NULL,
     [action] varchar(2) NULL,
     [deldat] date NULL,
     [delid] varchar(12) NULL,
     [deltim] varchar(16) NULL,
     [docno] varchar(14) NULL,
     [name] varchar(100) NULL,
     [trnty1] varchar(2) NULL,
     [branch] varchar(4) NULL,
     [syid] varchar(4) NULL,
     [claim] varchar(24) NULL,
     [clmant] int NULL,
     [clitem] int NULL,
     [cpc_cd] varchar(6) NULL,
     [curcod] varchar(6) NULL,
     [net_d] numeric(17,2) NULL,
     [prog] varchar(12) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 
           
           TRUNCATE TABLE aw_src.premium_labuan.clt002
           
           INSERT INTO aw_src.premium_labuan.clt002 ( [action], deldat, delid, deltim, docno, [name], trnty1, branch, syid, claim, clmant, clitem, cpc_cd, curcod
              , net_d, prog
			        )			        
           SELECT [action], deldat, delid, deltim, docno, [name], trnty1, branch, syid, claim, clmant, clitem, cpc_cd, curcod
            , net_d, prog
              FROM aw_stg.premium_labuan.clt002_Latest
              
           /*
			   MERGE aw_src.premium_labuan.clt002 target
            USING 
            ( SELECT [action], deldat, delid, deltim, docno, [name], trnty1, branch, syid, claim, clmant, clitem, cpc_cd, curcod
            , net_d, prog
              FROM aw_stg.premium_labuan.clt002_Latest
            ) src
            ON ( target.docno = src.docno AND target.trnty1 = src.trnty1 AND target.branch = src.branch
                 AND target.claim = src.claim
                 AND target.deldat = src.deldat
                 AND target.deltim = src.deltim
                 AND target.cpc_cd = src.cpc_cd
               )
            WHEN NOT MATCHED 
              THEN INSERT ( [action], deldat, delid, deltim, docno, [name], trnty1, branch, syid, claim, clmant, clitem, cpc_cd, curcod
              , net_d, prog
			        )
             VALUES ( src.[action], src.deldat, src.delid, src.deltim, src.docno, src.[name], src.trnty1, src.branch, src.syid
             , src.claim, src.clmant, src.clitem, src.cpc_cd, src.curcod, src.net_d, src.prog
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.[action] = src.[action],
                target.deldat = src.deldat,
                target.delid = src.delid,
                target.deltim = src.deltim,
                target.docno = src.docno,
                target.[name] = src.[name],
                target.trnty1 = src.trnty1,
                target.branch = src.branch,
                target.syid = src.syid,
                target.claim = src.claim,
                target.clmant = src.clmant,
                target.clitem = src.clitem,
                target.cpc_cd = src.cpc_cd,
                target.curcod = src.curcod,
                target.net_d = src.net_d,
                target.prog = src.prog

            OUTPUT $Action Action_Out, src.[action], src.deldat, src.delid, src.deltim, src.docno, src.[name], src.trnty1
             , src.branch, src.syid, src.claim, src.clmant, src.clitem, src.cpc_cd, src.curcod, src.net_d, src.prog
            INTO ##temp_clt002_merge_output;
 */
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
                      
