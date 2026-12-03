-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_clm301


--exec aw_Src.premium_hongkong.usp_load_clm301

CREATE PROCEDURE premium_hongkong.usp_load_clm301

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_clm301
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm301_merge_output'))  
      DROP TABLE ##temp_clm301_merge_output
    
    CREATE TABLE ##temp_clm301_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bckdat date NULL,
bckid varchar(8) NULL,
claim varchar(48) NULL,
clitem int NULL,
clmant int NULL,
cpc_cd varchar(12) NULL,
csftq varchar(4) NULL,
currec varchar(12) NULL,
entdat date NULL,
entid varchar(24) NULL,
enttim varchar(32) NULL,
orgdoc varchar(28) NULL,
orgtrn varchar(4) NULL,
ramt numeric(17,2) NULL,
ramtl numeric(17,2) NULL,
ramtr numeric(17,2) NULL,
rico varchar(28) NULL,
trndat date NULL,
trndoc varchar(32) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.clm301 target
            USING 
            ( SELECT bckdat, bckid, claim, clitem, clmant, cpc_cd, csftq, currec, entdat, entid, enttim, orgdoc, orgtrn, ramt, ramtl, ramtr, rico, trndat, trndoc
              FROM aw_stg.premium_hongkong.clm301_Latest
            ) src
            ON ( target.csftq = src.csftq AND target.rico = src.rico
             AND target.currec = src.currec AND target.clmant = src.clmant
	     AND target.claim = src.claim AND target.clitem = src.clitem
	     AND target.cpc_cd = src.cpc_cd AND target.orgtrn = src.orgtrn
	     AND target.orgdoc = src.orgdoc AND target.trndoc = src.trndoc
	    )					   
            WHEN NOT MATCHED 
              THEN INSERT ( bckdat, bckid, claim, clitem, clmant, cpc_cd, csftq, currec, entdat, entid, enttim, orgdoc, orgtrn, ramt, ramtl, ramtr, rico, trndat, trndoc
			        )
             VALUES ( src.bckdat, src.bckid, src.claim, src.clitem, src.clmant, src.cpc_cd, src.csftq, src.currec, src.entdat, src.entid, src.enttim, src.orgdoc, src.orgtrn, src.ramt, src.ramtl, src.ramtr, src.rico, src.trndat, src.trndoc
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bckdat = src.bckdat,
target.bckid = src.bckid,
target.claim = src.claim,
target.clitem = src.clitem,
target.clmant = src.clmant,
target.cpc_cd = src.cpc_cd,
target.csftq = src.csftq,
target.currec = src.currec,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.orgdoc = src.orgdoc,
target.orgtrn = src.orgtrn,
target.ramt = src.ramt,
target.ramtl = src.ramtl,
target.ramtr = src.ramtr,
target.rico = src.rico,
target.trndat = src.trndat,
target.trndoc = src.trndoc

            OUTPUT $Action Action_Out, src.bckdat, src.bckid, src.claim, src.clitem, src.clmant, src.cpc_cd, src.csftq, src.currec, src.entdat, src.entid, src.enttim, src.orgdoc, src.orgtrn, src.ramt, src.ramtl, src.ramtr, src.rico, src.trndat, src.trndoc
            INTO ##temp_clm301_merge_output;
 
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
                      
