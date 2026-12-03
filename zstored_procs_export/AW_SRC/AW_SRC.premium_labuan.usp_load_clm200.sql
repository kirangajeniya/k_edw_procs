-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clm200


--exec aw_Src.premium_labuan.usp_load_clm200

CREATE PROCEDURE premium_labuan.usp_load_clm200

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clm200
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm200_merge_output'))  
      DROP TABLE ##temp_clm200_merge_output
    
    CREATE TABLE ##temp_clm200_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    acno varchar(14) NULL,
addr1 varchar(70) NULL,
addr2 varchar(70) NULL,
addr3 varchar(70) NULL,
addr4 varchar(40) NULL,
appdat date NULL,
appflg bit NULL,
apptim varchar(16) NULL,
bamt numeric(17,2) NULL,
bamtl numeric(17,2) NULL,
bankno varchar(4) NULL,
bankref varchar(40) NULL,
batrel bit NULL,
branch varchar(4) NULL,
cheque varchar(20) NULL,
chqGIRO varchar(2) NULL,
closec bit NULL,
cshcal varchar(20) NULL,
cur_b varchar(6) NULL,
cur_ri varchar(6) NULL,
curcod varchar(6) NULL,
curcod2 varchar(6) NULL,
datchq date NULL,
dept varchar(2) NULL,
docno varchar(14) NULL,
dwlbank bit NULL,
fname varchar(70) NULL,
langug varchar(2) NULL,
lstdat date NULL,
lstflg bit NULL,
lsttim varchar(16) NULL,
name varchar(100) NULL,
net_h numeric(17,2) NULL,
net_h2 numeric(17,2) NULL,
netl_h numeric(17,2) NULL,
ntitle varchar(30) NULL,
postcd varchar(16) NULL,
ppv varchar(2) NULL,
prcaus bit NULL,
prclmt bit NULL,
prloss bit NULL,
pv_ped bit NULL,
rate numeric(22,7) NULL,
ref varchar(116) NULL,
reldat date NULL,
releas bit NULL,
relid varchar(24) NULL,
stcaus varchar(2) NULL,
syid varchar(4) NULL,
toprtpv bit NULL,
trndat date NULL,
trnty1 varchar(2) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION
        TRUNCATE TABLE aw_src.premium_labuan.clm200
        INSERT INTO aw_src.premium_labuan.clm200 ( acno, addr1, addr2, addr3, addr4, appdat, appflg, apptim, bamt, bamtl, bankno, bankref, batrel, branch, cheque, chqGIRO, closec, cshcal, cur_b, cur_ri, curcod, curcod2, datchq, dept, docno, dwlbank, fname, langug, lstdat, lstflg, lsttim, name, net_h, net_h2, netl_h, ntitle, postcd, ppv, prcaus, prclmt, prloss, pv_ped, rate, ref, reldat, releas, relid, stcaus, syid, toprtpv, trndat, trnty1)
        SELECT acno, addr1, addr2, addr3, addr4, appdat, appflg, apptim, bamt, bamtl, bankno, bankref, batrel, branch, cheque, chqGIRO, closec, cshcal, cur_b, cur_ri, curcod, curcod2, datchq, dept, docno, dwlbank, fname, langug, lstdat, lstflg, lsttim, name, net_h, net_h2, netl_h, ntitle, postcd, ppv, prcaus, prclmt, prloss, pv_ped, rate, ref, reldat, releas, relid, stcaus, syid, toprtpv, trndat, trnty1
        FROM aw_stg.premium_labuan.clm200_Latest
/*              
        --Delete aw_src clm200 records
        DELETE c200
        FROM aw_src.premium_labuan.clm200 c200
        JOIN aw_stg.premium_labuan.clt002_Latest del
        ON c200.docno = del.docno
        AND c200.trnty1 = del.trnty1
        
			   MERGE aw_src.premium_labuan.clm200 target
            USING 
            ( SELECT acno, addr1, addr2, addr3, addr4, appdat, appflg, apptim, bamt, bamtl, bankno, bankref, batrel, branch, cheque, chqGIRO, closec, cshcal, cur_b, cur_ri, curcod, curcod2, datchq, dept, docno, dwlbank, fname, langug, lstdat, lstflg, lsttim, name, net_h, net_h2, netl_h, ntitle, postcd, ppv, prcaus, prclmt, prloss, pv_ped, rate, ref, reldat, releas, relid, stcaus, syid, toprtpv, trndat, trnty1
              FROM aw_stg.premium_labuan.clm200_Latest
            ) src
            ON ( target.trnty1 = src.trnty1 AND target.docno = src.docno
             AND target.branch = src.branch AND target.syid = src.syid)
            WHEN NOT MATCHED 
              THEN INSERT ( acno, addr1, addr2, addr3, addr4, appdat, appflg, apptim, bamt, bamtl, bankno, bankref, batrel, branch, cheque, chqGIRO, closec, cshcal, cur_b, cur_ri, curcod, curcod2, datchq, dept, docno, dwlbank, fname, langug, lstdat, lstflg, lsttim, name, net_h, net_h2, netl_h, ntitle, postcd, ppv, prcaus, prclmt, prloss, pv_ped, rate, ref, reldat, releas, relid, stcaus, syid, toprtpv, trndat, trnty1
			        )
             VALUES ( src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.appdat, src.appflg, src.apptim, src.bamt, src.bamtl, src.bankno, src.bankref, src.batrel, src.branch, src.cheque, src.chqGIRO, src.closec, src.cshcal, src.cur_b, src.cur_ri, src.curcod, src.curcod2, src.datchq, src.dept, src.docno, src.dwlbank, src.fname, src.langug, src.lstdat, src.lstflg, src.lsttim, src.name, src.net_h, src.net_h2, src.netl_h, src.ntitle, src.postcd, src.ppv, src.prcaus, src.prclmt, src.prloss, src.pv_ped, src.rate, src.ref, src.reldat, src.releas, src.relid, src.stcaus, src.syid, src.toprtpv, src.trndat, src.trnty1
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.acno = src.acno,
target.addr1 = src.addr1,
target.addr2 = src.addr2,
target.addr3 = src.addr3,
target.addr4 = src.addr4,
target.appdat = src.appdat,
target.appflg = src.appflg,
target.apptim = src.apptim,
target.bamt = src.bamt,
target.bamtl = src.bamtl,
target.bankno = src.bankno,
target.bankref = src.bankref,
target.batrel = src.batrel,
target.branch = src.branch,
target.cheque = src.cheque,
target.chqGIRO = src.chqGIRO,
target.closec = src.closec,
target.cshcal = src.cshcal,
target.cur_b = src.cur_b,
target.cur_ri = src.cur_ri,
target.curcod = src.curcod,
target.curcod2 = src.curcod2,
target.datchq = src.datchq,
target.dept = src.dept,
target.docno = src.docno,
target.dwlbank = src.dwlbank,
target.fname = src.fname,
target.langug = src.langug,
target.lstdat = src.lstdat,
target.lstflg = src.lstflg,
target.lsttim = src.lsttim,
target.name = src.name,
target.net_h = src.net_h,
target.net_h2 = src.net_h2,
target.netl_h = src.netl_h,
target.ntitle = src.ntitle,
target.postcd = src.postcd,
target.ppv = src.ppv,
target.prcaus = src.prcaus,
target.prclmt = src.prclmt,
target.prloss = src.prloss,
target.pv_ped = src.pv_ped,
target.rate = src.rate,
target.ref = src.ref,
target.reldat = src.reldat,
target.releas = src.releas,
target.relid = src.relid,
target.stcaus = src.stcaus,
target.syid = src.syid,
target.toprtpv = src.toprtpv,
target.trndat = src.trndat,
target.trnty1 = src.trnty1

            OUTPUT $Action Action_Out, src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.appdat, src.appflg, src.apptim, src.bamt, src.bamtl, src.bankno, src.bankref, src.batrel, src.branch, src.cheque, src.chqGIRO, src.closec, src.cshcal, src.cur_b, src.cur_ri, src.curcod, src.curcod2, src.datchq, src.dept, src.docno, src.dwlbank, src.fname, src.langug, src.lstdat, src.lstflg, src.lsttim, src.name, src.net_h, src.net_h2, src.netl_h, src.ntitle, src.postcd, src.ppv, src.prcaus, src.prclmt, src.prloss, src.pv_ped, src.rate, src.ref, src.reldat, src.releas, src.relid, src.stcaus, src.syid, src.toprtpv, src.trndat, src.trnty1
            INTO ##temp_clm200_merge_output;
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
                      
