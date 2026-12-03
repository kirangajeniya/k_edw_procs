-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_Clm014


CREATE PROCEDURE premium_singapore.usp_load_Clm014

AS 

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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_Clm014_merge_output'))  
      DROP TABLE ##temp_Clm014_merge_output
    
    CREATE TABLE ##temp_Clm014_merge_output (
      MergeAction           VARCHAR (10)   NULL,
   [trnty1] [VARCHAR](2) NULL,
	[docno] [VARCHAR](14) NULL,
	[branch] [VARCHAR](4) NULL,
	[syid] [VARCHAR](4) NULL,
	[acno] [VARCHAR](14) NULL,
	[curcod] [VARCHAR](6) NULL,
	[payamt] [NUMERIC](17, 2) NULL,
	[payloc] [NUMERIC](17, 2) NULL,
	[regrp] [VARCHAR](2) NULL,
	[chqGIRO] [VARCHAR](2) NULL,
	[appflg] [BIT] NULL,
	[appdat] [DATE] NULL,
	[apptim] [VARCHAR](16) NULL,
	[lstflg] [BIT] NULL,
	[lstdat] [DATE] NULL,
	[lsttim] [VARCHAR](16) NULL,
	[appusr] [VARCHAR](30) NULL,
	[trndat] [DATE] NULL,
	[batch] [VARCHAR](16) NULL,
	[tranac] [BIT] NULL,
	[bankab] [VARCHAR](10) NULL,
	[bankac] [VARCHAR](60) NULL,
	[bankbr] [VARCHAR](12) NULL,
	[bankna] [VARCHAR](100) NULL,
	[dname] [VARCHAR](100) NULL,
	[daddr1] [VARCHAR](70) NULL,
	[daddr2] [VARCHAR](70) NULL,
	[daddr3] [VARCHAR](70) NULL,
	[daddr4] [VARCHAR](49) NULL,
	[dpostc] [VARCHAR](16) NULL,
	[payee] [VARCHAR](14) NULL,
	[deliver] [VARCHAR](8) NULL,
	[remarks] [VARCHAR](6115) NULL,
	[letILN] [VARCHAR](2) NULL,
	[prtflg] [BIT] NULL,
	[optLet] [VARCHAR](2) NULL,
	[nocpy] [INT] NULL,
	[yrref] [VARCHAR](120) NULL,
	[gref] [VARCHAR](14) NULL,
	[baddr1] [VARCHAR](70) NULL,
	[baddr2] [VARCHAR](70) NULL,
	[baddr3] [VARCHAR](70) NULL,
	[baddr4] [VARCHAR](20) NULL,
	[paticn] [VARCHAR](40) NULL,
	[patics] [VARCHAR](2) NULL,
	[patnam] [VARCHAR](132) NULL,
	[admdat] [DATE] NULL,
	[disdat] [DATE] NULL,
	[totamt] [NUMERIC](17, 2) NULL,
	[medamt] [NUMERIC](17, 2) NULL,
	[mshamt] [NUMERIC](17, 2) NULL,
	[cpfac1] [VARCHAR](18) NULL,
	[amt1] [NUMERIC](17, 2) NULL,
	[cpfac2] [VARCHAR](18) NULL,
	[amt2] [NUMERIC](17, 2) NULL,
	[cpfac3] [VARCHAR](18) NULL,
	[amt3] [NUMERIC](17, 2) NULL,
	[cpfac4] [VARCHAR](18) NULL,
	[amt4] [NUMERIC](17, 2) NULL,
	[hoscod] [VARCHAR](6) NULL,
	[hosref] [VARCHAR](26) NULL,
	[pnacno] [VARCHAR](30) NULL,
	[email] [VARCHAR](180) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

	   
        --Delete aw_src clm014 records
        DELETE c014
        FROM aw_src.premium_singapore.clm014 c014
        JOIN aw_stg.premium_singapore.clm014_Latest del
        ON c014.trnty1 = del.trnty1 
		AND c014.docno = del.docno 
		AND c014.acno = del.acno 
		AND c014.branch = del.branch; 

			   MERGE aw_src.premium_singapore.Clm014 target
            USING 
            ( SELECT trnty1,docno,branch,syid, acno, curcod,payamt,payloc,regrp, chqGIRO,appflg, appdat, apptim, lstflg, lstdat, lsttim, appusr, trndat, batch, tranac, bankab,bankac,bankbr,bankna,dname, daddr1,daddr2,daddr3,daddr4,dpostc,payee, deliver,remarks, letILN,prtflg,optLet,nocpy,yrref,gref, baddr1,baddr2,baddr3,baddr4,paticn,patics,patnam,admdat,disdat,totamt,medamt,mshamt,cpfac1,amt1, cpfac2,amt2, cpfac3,amt3, cpfac4,amt4, hoscod,hosref,pnacno,email
              FROM aw_stg.premium_singapore.Clm014_Latest
            ) src
            ON ( target.trnty1 = src.trnty1 AND target.docno = src.docno AND target.acno = src.acno AND target.branch = src.branch AND ISNULL(target.syid,'')= ISNULL(src.syid,''))
            WHEN NOT MATCHED 
              THEN INSERT ( trnty1,docno,branch,syid, acno, curcod,payamt,payloc,regrp, chqGIRO,appflg, appdat, apptim, lstflg, lstdat, lsttim, appusr, trndat, batch, tranac, bankab,bankac,bankbr,bankna,dname, daddr1,daddr2,daddr3,daddr4,dpostc,payee, deliver,remarks, letILN,prtflg,optLet,nocpy,yrref,gref, baddr1,baddr2,baddr3,baddr4,paticn,patics,patnam,admdat,disdat,totamt,medamt,mshamt,cpfac1,amt1, cpfac2,amt2, cpfac3,amt3, cpfac4,amt4, hoscod,hosref,pnacno,email
			        )
             VALUES ( src.trnty1,src.docno,src.branch,src.syid,src. acno,src. curcod,src.payamt,src.payloc,src.regrp,src. chqGIRO,src.appflg,src. appdat,src. apptim,src. lstflg,src. lstdat,src. lsttim,src. appusr,src. trndat,src. batch,src. tranac,src. bankab,src.bankac,src.bankbr,src.bankna,src.dname,src. daddr1,src.daddr2,src.daddr3,src.daddr4,src.dpostc,src.payee,src. deliver,src.remarks,src. letILN,src.prtflg,src.optLet,src.nocpy,src.yrref,src.gref,src. baddr1,src.baddr2,src.baddr3,src.baddr4,src.paticn,src.patics,src.patnam,src.admdat,src.disdat,src.totamt,src.medamt,src.mshamt,src.cpfac1,src.amt1,src. cpfac2,src.amt2,src. cpfac3,src.amt3,src. cpfac4,src.amt4,src. hoscod,src.hosref,src.pnacno,src.email
              )
            WHEN MATCHED
              THEN UPDATE SET
target.trnty1 = src.trnty1
,target.docno = src.docno
,target.branch = src.branch
,target.syid = src.syid
,target.acno = src.acno
,target.curcod = src.curcod
,target.payamt = src.payamt
,target.payloc = src.payloc
,target.regrp = src.regrp
,target.chqGIRO = src.chqGIRO
,target.appflg = src.appflg
,target.appdat = src.appdat
,target.apptim = src.apptim
,target.lstflg = src.lstflg
,target.lstdat = src.lstdat
,target.lsttim = src.lsttim
,target.appusr = src.appusr
,target.trndat = src.trndat
,target.batch = src.batch
,target.tranac = src.tranac
,target.bankab = src.bankab
,target.bankac = src.bankac
,target.bankbr = src.bankbr
,target.bankna = src.bankna
,target.dname = src.dname
,target.daddr1 = src.daddr1
,target.daddr2 = src.daddr2
,target.daddr3 = src.daddr3
,target.daddr4 = src.daddr4
,target.dpostc = src.dpostc
,target.payee = src.payee
,target.deliver = src.deliver
,target.remarks = src.remarks
,target.letILN = src.letILN
,target.prtflg = src.prtflg
,target.optLet = src.optLet
,target.nocpy = src.nocpy
,target.yrref = src.yrref
,target.gref = src.gref
,target.baddr1 = src.baddr1
,target.baddr2 = src.baddr2
,target.baddr3 = src.baddr3
,target.baddr4 = src.baddr4
,target.paticn = src.paticn
,target.patics = src.patics
,target.patnam = src.patnam
,target.admdat = src.admdat
,target.disdat = src.disdat
,target.totamt = src.totamt
,target.medamt = src.medamt
,target.mshamt = src.mshamt
,target.cpfac1 = src.cpfac1
,target.amt1 = src.amt1
,target.cpfac2 = src.cpfac2
,target.amt2 = src.amt2
,target.cpfac3 = src.cpfac3
,target.amt3 = src.amt3
,target.cpfac4 = src.cpfac4
,target.amt4 = src.amt4
,target.hoscod = src.hoscod
,target.hosref = src.hosref
,target.pnacno = src.pnacno
,target.email = src.email

            OUTPUT $Action Action_Out, src.[trnty1],src.[docno],src.[branch],src.[syid], src.[acno], src.[curcod],src.[payamt],src.[payloc],src.[regrp], src.[chqGIRO],src.[appflg], src.[appdat], src.[apptim], src.[lstflg], src.[lstdat], src.[lsttim], src.[appusr], src.[trndat], src.[batch], src.[tranac], src.[bankab],src.[bankac],src.[bankbr],src.[bankna],src.[dname], src.[daddr1],src.[daddr2],src.[daddr3],src.[daddr4],src.[dpostc],src.[payee], src.[deliver],src.[remarks], src.[letILN],src.[prtflg],src.[optLet],src.[nocpy],src.[yrref],src.[gref], src.[baddr1],src.[baddr2],src.[baddr3],src.[baddr4],src.[paticn],src.[patics],src.[patnam],src.[admdat],src.[disdat],src.[totamt],src.[medamt],src.[mshamt],src.[cpfac1],src.[amt1], src.[cpfac2],src.[amt2], src.[cpfac3],src.[amt3], src.[cpfac4],src.[amt4], src.[hoscod],src.[hosref],src.[pnacno],src.[email]
            INTO ##temp_Clm014_merge_output;
 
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
                      
