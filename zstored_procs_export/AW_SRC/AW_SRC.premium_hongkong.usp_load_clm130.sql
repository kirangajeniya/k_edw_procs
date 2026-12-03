-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_clm130


--exec aw_Src.premium_hongkong.usp_load_clm130

CREATE PROCEDURE premium_hongkong.usp_load_clm130

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_clm130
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm130_merge_output'))  
      DROP TABLE ##temp_clm130_merge_output
    
    CREATE TABLE ##temp_clm130_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bamt numeric(17,2) NULL,
bamtl numeric(17,2) NULL,
bamtr numeric(17,2) NULL,
branch varchar(8) NULL,
claim varchar(48) NULL,
clitem int NULL,
clmant int NULL,
cpc_cd varchar(12) NULL,
cur_b varchar(12) NULL,
curcod varchar(12) NULL,
docno varchar(28) NULL,
doctxtf varchar(12) NULL,
doctxtt varchar(12) NULL,
entdat date NULL,
entid varchar(24) NULL,
enttim varchar(32) NULL,
excesamt numeric(15,0) NULL,
gst_p numeric(15,0) NULL,
kfkprted bit NULL,
net_d numeric(17,2) NULL,
netl_d numeric(17,2) NULL,
netr_d numeric(17,2) NULL,
no_kfk int NULL,
patycd varchar(8) NULL,
paydet varchar(140) NULL,
prtkfkiln varchar(4) NULL,
releas bit NULL,
syid varchar(8) NULL,
trndat date NULL,
trnty1 varchar(4) NULL,
yourref varchar(88) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.clm130 target
            USING 
            ( SELECT bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, docno, doctxtf, doctxtt, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, netl_d, netr_d, no_kfk, patycd, paydet, prtkfkiln, releas, syid, trndat, trnty1, yourref
              FROM aw_stg.premium_hongkong.clm130_Latest
            ) src
            ON ( target.trnty1 = src.trnty1 AND target.docno = src.docno
	     AND target.branch = src.branch AND target.syid = src.syid
	     AND target.claim = src.claim AND target.clmant = src.clmant
	     AND target.clitem = src.clitem AND target.cpc_cd = src.cpc_cd
	     )					   
            WHEN NOT MATCHED 
              THEN INSERT ( bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, docno, doctxtf, doctxtt, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, netl_d, netr_d, no_kfk, patycd, paydet, prtkfkiln, releas, syid, trndat, trnty1, yourref
			        )
             VALUES ( src.bamt, src.bamtl, src.bamtr, src.branch, src.claim, src.clitem, src.clmant, src.cpc_cd, src.cur_b, src.curcod, src.docno, src.doctxtf, src.doctxtt, src.entdat, src.entid, src.enttim, src.excesamt, src.gst_p, src.kfkprted, src.net_d, src.netl_d, src.netr_d, src.no_kfk, src.patycd, src.paydet, src.prtkfkiln, src.releas, src.syid, src.trndat, src.trnty1, src.yourref
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bamt = src.bamt,
target.bamtl = src.bamtl,
target.bamtr = src.bamtr,
target.branch = src.branch,
target.claim = src.claim,
target.clitem = src.clitem,
target.clmant = src.clmant,
target.cpc_cd = src.cpc_cd,
target.cur_b = src.cur_b,
target.curcod = src.curcod,
target.docno = src.docno,
target.doctxtf = src.doctxtf,
target.doctxtt = src.doctxtt,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.excesamt = src.excesamt,
target.gst_p = src.gst_p,
target.kfkprted = src.kfkprted,
target.net_d = src.net_d,
target.netl_d = src.netl_d,
target.netr_d = src.netr_d,
target.no_kfk = src.no_kfk,
target.patycd = src.patycd,
target.paydet = src.paydet,
target.prtkfkiln = src.prtkfkiln,
target.releas = src.releas,
target.syid = src.syid,
target.trndat = src.trndat,
target.trnty1 = src.trnty1,
target.yourref = src.yourref

            OUTPUT $Action Action_Out, src.bamt, src.bamtl, src.bamtr, src.branch, src.claim, src.clitem, src.clmant, src.cpc_cd, src.cur_b, src.curcod, src.docno, src.doctxtf, src.doctxtt, src.entdat, src.entid, src.enttim, src.excesamt, src.gst_p, src.kfkprted, src.net_d, src.netl_d, src.netr_d, src.no_kfk, src.patycd, src.paydet, src.prtkfkiln, src.releas, src.syid, src.trndat, src.trnty1, src.yourref
            INTO ##temp_clm130_merge_output;
 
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
                      
