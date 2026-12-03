-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clm130


--exec aw_Src.premium_labuan.usp_load_clm130

CREATE PROCEDURE premium_labuan.usp_load_clm130

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clm130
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

/*
	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm130_merge_output'))  
      DROP TABLE ##temp_clm130_merge_output
    
    CREATE TABLE ##temp_clm130_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    ae bit NULL,
bamt numeric(17,2) NULL,
bamtl numeric(17,2) NULL,
bamtr numeric(17,2) NULL,
branch varchar(4) NULL,
claim varchar(24) NULL,
clitem int NULL,
clmant int NULL,
cpc_cd varchar(6) NULL,
cur_b varchar(6) NULL,
curcod varchar(6) NULL,
curcod2 varchar(6) NULL,
docno varchar(14) NULL,
doctxtf varchar(6) NULL,
doctxtt varchar(6) NULL,
dvdate date NULL,
entdat date NULL,
entid varchar(12) NULL,
enttim varchar(16) NULL,
excesamt numeric(17,2) NULL,
gst_p numeric(17,2) NULL,
kfkprted bit NULL,
net_d numeric(17,2) NULL,
net_d2 numeric(17,2) NULL,
netl_d numeric(17,2) NULL,
netr_d numeric(17,2) NULL,
no_kfk int NULL,
no_s2e int NULL,
patycd varchar(4) NULL,
paydet varchar(70) NULL,
prtkfkiln varchar(2) NULL,
prtltr bit NULL,
prts2eiln varchar(2) NULL,
reldat date NULL,
releas bit NULL,
relid varchar(24) NULL,
s2eprted bit NULL,
syid varchar(4) NULL,
trndat date NULL,
trnty1 varchar(2) NULL,
yourref varchar(44) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION
       
        TRUNCATE TABLE aw_src.premium_labuan.clm130
        INSERT INTO aw_src.premium_labuan.clm130 ( ae, bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, curcod2, docno, doctxtf, doctxtt, dvdate, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, net_d2, netl_d, netr_d, no_kfk, no_s2e, patycd, paydet, prtkfkiln, prtltr, prts2eiln, reldat, releas, relid, s2eprted, syid, trndat, trnty1, yourref)
        SELECT ae, bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, curcod2, docno, doctxtf, doctxtt, dvdate, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, net_d2, netl_d, netr_d, no_kfk, no_s2e, patycd, paydet, prtkfkiln, prtltr, prts2eiln, reldat, releas, relid, s2eprted, syid, trndat, trnty1, yourref
        FROM aw_stg.premium_labuan.clm130_Latest
/*        
			   MERGE aw_src.premium_labuan.clm130 target
            USING 
            ( SELECT ae, bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, curcod2, docno, doctxtf, doctxtt, dvdate, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, net_d2, netl_d, netr_d, no_kfk, no_s2e, patycd, paydet, prtkfkiln, prtltr, prts2eiln, reldat, releas, relid, s2eprted, syid, trndat, trnty1, yourref
              FROM aw_stg.premium_labuan.clm130_Latest
            ) src
            ON ( target.trnty1 = src.trnty1 AND target.docno = src.docno
	     AND target.branch = src.branch AND target.syid = src.syid
	     AND target.claim = src.claim AND target.clmant = src.clmant
	     AND target.clitem = src.clitem AND target.cpc_cd = src.cpc_cd
	     )					   
            WHEN NOT MATCHED 
              THEN INSERT ( ae, bamt, bamtl, bamtr, branch, claim, clitem, clmant, cpc_cd, cur_b, curcod, curcod2, docno, doctxtf, doctxtt, dvdate, entdat, entid, enttim, excesamt, gst_p, kfkprted, net_d, net_d2, netl_d, netr_d, no_kfk, no_s2e, patycd, paydet, prtkfkiln, prtltr, prts2eiln, reldat, releas, relid, s2eprted, syid, trndat, trnty1, yourref
			        )
             VALUES ( src.ae, src.bamt, src.bamtl, src.bamtr, src.branch, src.claim, src.clitem, src.clmant, src.cpc_cd, src.cur_b, src.curcod, src.curcod2, src.docno, src.doctxtf, src.doctxtt, src.dvdate, src.entdat, src.entid, src.enttim, src.excesamt, src.gst_p, src.kfkprted, src.net_d, src.net_d2, src.netl_d, src.netr_d, src.no_kfk, src.no_s2e, src.patycd, src.paydet, src.prtkfkiln, src.prtltr, src.prts2eiln, src.reldat, src.releas, src.relid, src.s2eprted, src.syid, src.trndat, src.trnty1, src.yourref
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.ae = src.ae,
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
target.curcod2 = src.curcod2,
target.docno = src.docno,
target.doctxtf = src.doctxtf,
target.doctxtt = src.doctxtt,
target.dvdate = src.dvdate,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.excesamt = src.excesamt,
target.gst_p = src.gst_p,
target.kfkprted = src.kfkprted,
target.net_d = src.net_d,
target.net_d2 = src.net_d2,
target.netl_d = src.netl_d,
target.netr_d = src.netr_d,
target.no_kfk = src.no_kfk,
target.no_s2e = src.no_s2e,
target.patycd = src.patycd,
target.paydet = src.paydet,
target.prtkfkiln = src.prtkfkiln,
target.prtltr = src.prtltr,
target.prts2eiln = src.prts2eiln,
target.reldat = src.reldat,
target.releas = src.releas,
target.relid = src.relid,
target.s2eprted = src.s2eprted,
target.syid = src.syid,
target.trndat = src.trndat,
target.trnty1 = src.trnty1,
target.yourref = src.yourref

            OUTPUT $Action Action_Out, src.ae, src.bamt, src.bamtl, src.bamtr, src.branch, src.claim, src.clitem, src.clmant, src.cpc_cd, src.cur_b, src.curcod, src.curcod2, src.docno, src.doctxtf, src.doctxtt, src.dvdate, src.entdat, src.entid, src.enttim, src.excesamt, src.gst_p, src.kfkprted, src.net_d, src.net_d2, src.netl_d, src.netr_d, src.no_kfk, src.no_s2e, src.patycd, src.paydet, src.prtkfkiln, src.prtltr, src.prts2eiln, src.reldat, src.releas, src.relid, src.s2eprted, src.syid, src.trndat, src.trnty1, src.yourref
            INTO ##temp_clm130_merge_output;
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
                      
