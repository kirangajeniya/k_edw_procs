-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_acm001


--exec aw_Src.premium_labuan.usp_load_acm001

CREATE PROCEDURE premium_labuan.usp_load_acm001

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_acm001
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  27/09/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2813. INC0313691, CCB #7543.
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

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   TRUNCATE TABLE aw_src.premium_labuan.acm001
			   
			   INSERT INTO aw_src.premium_labuan.acm001 (ac_mth, ac_yr, ac1, ac2, ac3, ac4, ac5, ac6, ac7, ac8, acc_hand, aclevl, acno, ae, ahname, amt1, amt2, amt3, amt4, amt5, amt6, amt7, amt8, amtl1, amtl2, amtl3, amtl4, amtl5, amtl6, amtl7, amtl8, bal, baloc, bankab, bankac, bankbr, bankna, bankno, bankp, bankref, bckdat, bckid, bptr01, branch, brkdat, busdiv, c_enct, cardno, ccdate, cedco, cedent, cedno, cedref, cheqpr, cheque, chqGIRO, chqrec, class, clcode, clityp, clitypr, clname, cn_no, comdat, comm, comm_g, commp, comstat, curcod, curcod2, daddr1, daddr2, daddr3, daddr4, datcom, dept, detal1, detal2, disput, dname, docaie, dociln, docno, dpostc, drawer, dwlbank, dwldat, dwlflg, endcnt, entdat, enttim, erldat, expall, fee, fptr01, gacctno, gpstmt, inout, insnam, insno, insref, instot, intype, langug, latdat, lattyp, locae, merid, mlno, mltyp1, netamt, netamt2, netloc, netloc2, nzflag, payee, policy, poltyp, prem, prem_g, prfcde, prog, pslip, recno, ref, ref2, region, rencnt, stamp, stype, syid, tax, thcess, toprtpv, trangp, trndat, trnref, trnty1, trnty2, ttyref, usrid, vehreg)
         SELECT ac_mth, ac_yr, ac1, ac2, ac3, ac4, ac5, ac6, ac7, ac8, acc_hand, aclevl, acno, ae, ahname, amt1, amt2, amt3, amt4, amt5, amt6, amt7, amt8, amtl1, amtl2, amtl3, amtl4, amtl5, amtl6, amtl7, amtl8, bal, baloc, bankab, bankac, bankbr, bankna, bankno, bankp, bankref, bckdat, bckid, bptr01, branch, brkdat, busdiv, c_enct, cardno, ccdate, cedco, cedent, cedno, cedref, cheqpr, cheque, chqGIRO, chqrec, class, clcode, clityp, clitypr, clname, cn_no, comdat, comm, comm_g, commp, comstat, curcod, curcod2, daddr1, daddr2, daddr3, daddr4, datcom, dept, detal1, detal2, disput, dname, docaie, dociln, docno, dpostc, drawer, dwlbank, dwldat, dwlflg, endcnt, entdat, enttim, erldat, expall, fee, fptr01, gacctno, gpstmt, inout, insnam, insno, insref, instot, intype, langug, latdat, lattyp, locae, merid, mlno, mltyp1, netamt, netamt2, netloc, netloc2, nzflag, payee, REPLACE(policy, ' ', '') AS policy, poltyp, prem, prem_g, prfcde, prog, pslip, recno, ref, ref2, region, rencnt, stamp, stype, syid, tax, thcess, toprtpv, trangp, trndat, trnref, trnty1, trnty2, ttyref, usrid, vehreg
         FROM aw_stg.premium_labuan.acm001_Latest
 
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
                      
