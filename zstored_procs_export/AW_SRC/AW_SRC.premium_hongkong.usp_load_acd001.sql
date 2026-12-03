-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_acd001


--exec aw_Src.premium_hongkong.usp_load_acd001

CREATE PROCEDURE premium_hongkong.usp_load_acd001

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_acd001
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  27/09/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2813. INC0313691, CCB #7543.
    **    07/07/2020  Punna Reddy        Add   recseq  column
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_acd001_merge_output'))  
      DROP TABLE ##temp_acd001_merge_output
    
    CREATE TABLE ##temp_acd001_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    acno varchar(14) NULL,
bptr bigint NULL,
branch varchar(4) NULL,
cdocno varchar(14) NULL,
cjodat date NULL,
cjono varchar(14) NULL,
ctrty1 varchar(2) NULL,
ctype varchar(2) NULL,
docno varchar(14) NULL,
entdat date NULL,
enttim varchar(16) NULL,
fptr bigint NULL,
matchp bit NULL,
netamt numeric(17,2) NULL,
netloc numeric(17,2) NULL,
prog varchar(12) NULL,
trecid bigint NULL,
syid varchar(4) NULL,
trnty1 varchar(2) NULL,
usrid varchar(12) NULL,
recseq BIGINT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.acd001 target
            USING 
            ( SELECT acno, bptr, branch, cdocno, cjodat, cjono, ctrty1, ctype, docno, entdat, enttim, fptr, matchp, netamt, netloc, prog, trecid, syid, trnty1, usrid,recseq
              FROM aw_stg.premium_hongkong.acd001_Latest
            ) src
            ON ( target.cjono = src.cjono
			 AND target.acno = src.acno
			 AND target.ctrty1 = src.ctrty1
			 AND target.cdocno = src.cdocno
			 AND target.trnty1 = src.trnty1
			 AND target.docno = src.docno
			)
            WHEN NOT MATCHED 
              THEN INSERT ( acno, bptr, branch, cdocno, cjodat, cjono, ctrty1, ctype, docno, entdat, enttim, fptr, matchp, netamt, netloc, prog, trecid, syid, trnty1, usrid,recseq
			        )
             VALUES ( src.acno, src.bptr, src.branch, src.cdocno, src.cjodat, src.cjono, src.ctrty1, src.ctype, src.docno, src.entdat, src.enttim, src.fptr, src.matchp, src.netamt, src.netloc, src.prog, src.trecid, src.syid, src.trnty1, src.usrid,src.recseq
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.acno = src.acno,
target.bptr = src.bptr,
target.branch = src.branch,
target.cdocno = src.cdocno,
target.cjodat = src.cjodat,
target.cjono = src.cjono,
target.ctrty1 = src.ctrty1,
target.ctype = src.ctype,
target.docno = src.docno,
target.entdat = src.entdat,
target.enttim = src.enttim,
target.fptr = src.fptr,
target.matchp = src.matchp,
target.netamt = src.netamt,
target.netloc = src.netloc,
target.prog = src.prog,
target.trecid = src.trecid,
target.syid = src.syid,
target.trnty1 = src.trnty1,
target.usrid = src.usrid,
target.recseq = src.recseq

            OUTPUT $Action Action_Out, src.acno, src.bptr, src.branch, src.cdocno, src.cjodat, src.cjono, src.ctrty1, src.ctype, src.docno, src.entdat, src.enttim, src.fptr, src.matchp, src.netamt, src.netloc, src.prog, src.trecid, src.syid, src.trnty1, src.usrid,src.recseq
            INTO ##temp_acd001_merge_output;
 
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
                      
