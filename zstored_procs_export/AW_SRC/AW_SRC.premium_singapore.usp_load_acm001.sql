-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_acm001


--exec aw_Src.premium_singapore.usp_load_acm001

CREATE PROCEDURE premium_singapore.usp_load_acm001

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_acm001
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  27/09/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2813. INC0313691, CCB #7543.
	   **     01/07/2020  Punna Reddy         Merge logic change - 
											delete & reload the current period i.e. entdat >= period_start_date
											merge from _latest for entdat < period_start_date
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_acm001_merge_output'))  
      DROP TABLE ##temp_acm001_merge_output
    
    CREATE TABLE ##temp_acm001_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    ac_mth int NULL,
ac_yr int NULL,
ac1 varchar(30) NULL,
ac2 varchar(30) NULL,
ac3 varchar(30) NULL,
ac4 varchar(30) NULL,
ac5 varchar(30) NULL,
ac6 varchar(30) NULL,
ac7 varchar(448) NULL,
ac8 varchar(640) NULL,
acc_hand varchar(20) NULL,
aclevl varchar(2) NULL,
acno varchar(14) NULL,
ae bit NULL,
ahname varchar(100) NULL,
amt1 numeric(17,2) NULL,
amt2 numeric(17,2) NULL,
amt3 numeric(17,2) NULL,
amt4 numeric(17,2) NULL,
amt5 numeric(17,2) NULL,
amt6 numeric(17,2) NULL,
amt7 varchar(532) NULL,
amt8 varchar(760) NULL,
amtl1 numeric(17,2) NULL,
amtl2 numeric(17,2) NULL,
amtl3 numeric(17,2) NULL,
amtl4 numeric(17,2) NULL,
amtl5 numeric(17,2) NULL,
amtl6 numeric(17,2) NULL,
amtl7 varchar(532) NULL,
amtl8 varchar(760) NULL,
bal numeric(17,2) NULL,
baloc numeric(17,2) NULL,
bankab varchar(10) NULL,
bankac varchar(60) NULL,
bankbr varchar(12) NULL,
bankna varchar(100) NULL,
bankno varchar(4) NULL,
bankp bit NULL,
bankref varchar(40) NULL,
bckdat date NULL,
bckid varchar(4) NULL,
bptr01 bigint NULL,
branch varchar(4) NULL,
brkdat date NULL,
busdiv varchar(8) NULL,
c_enct int NULL,
cardno varchar(32) NULL,
ccdate date NULL,
cedco varchar(14) NULL,
cedent varchar(18) NULL,
cedno varchar(20) NULL,
cedref varchar(32) NULL,
cheqpr bit NULL,
cheque varchar(20) NULL,
chqGIRO varchar(2) NULL,
chqrec varchar(12) NULL,
class varchar(8) NULL,
clcode varchar(14) NULL,
clityp varchar(4) NULL,
clitypr varchar(4) NULL,
clname varchar(100) NULL,
cn_no int NULL,
comdat date NULL,
comm numeric(17,2) NULL,
comm_g numeric(17,2) NULL,
commp numeric(17,2) NULL,
comstat varchar(2) NULL,
curcod varchar(6) NULL,
curcod2 varchar(6) NULL,
daddr1 varchar(71) NULL,
daddr2 varchar(70) NULL,
daddr3 varchar(70) NULL,
daddr4 varchar(41) NULL,
datcom date NULL,
dept varchar(2) NULL,
detal1 varchar(116) NULL,
detal2 varchar(116) NULL,
disput bit NULL,
dname varchar(100) NULL,
docaie varchar(2) NULL,
dociln varchar(2) NULL,
docno varchar(14) NULL,
dpostc varchar(16) NULL,
drawer varchar(100) NULL,
dwlbank bit NULL,
dwldat date NULL,
dwlflg bit NULL,
endcnt int NULL,
entdat date NULL,
enttim varchar(16) NULL,
erldat date NULL,
expall varchar(30) NULL,
fee numeric(17,2) NULL,
fptr01 bigint NULL,
gacctno varchar(24) NULL,
gpstmt varchar(14) NULL,
inout varchar(2) NULL,
insnam varchar(100) NULL,
insno numeric(15,0) NULL,
insref varchar(14) NULL,
instot numeric(15,0) NULL,
intype varchar(8) NULL,
langug varchar(2) NULL,
latdat date NULL,
lattyp varchar(2) NULL,
locae bit NULL,
merid varchar(10) NULL,
mlno varchar(14) NULL,
mltyp1 varchar(2) NULL,
netamt numeric(17,2) NULL,
netamt2 numeric(17,2) NULL,
netloc numeric(17,2) NULL,
netloc2 numeric(17,2) NULL,
nzflag varchar(2) NULL,
payee varchar(14) NULL,
policy varchar(32) NULL,
poltyp varchar(8) NULL,
prem numeric(17,2) NULL,
prem_g numeric(17,2) NULL,
prfcde varchar(30) NULL,
prog varchar(12) NULL,
pslip varchar(24) NULL,
recno varchar(24) NULL,
ref varchar(116) NULL,
ref2 varchar(50) NULL,
region varchar(2) NULL,
rencnt int NULL,
stamp numeric(17,2) NULL,
stype varchar(12) NULL,
syid varchar(4) NULL,
tax numeric(17,2) NULL,
thcess varchar(24) NULL,
toprtpv bit NULL,
trangp varchar(2) NULL,
trndat date NULL,
trnref varchar(24) NULL,
trnty1 varchar(2) NULL,
trnty2 varchar(2) NULL,
ttyref varchar(14) NULL,
usrid varchar(12) NULL,
vehreg varchar(26) NULL
    )

	DECLARE @curr_period_startdate DATE = 	(	   SELECT    TOP 1 CONVERT(DATE,pap.accounting_period_close_date + 1)
	                       FROM    EDW_PREPROD.dbo.accounting_periods                AS ap
                           LEFT JOIN EDW_PREPROD.dbo.accounting_periods    AS pap    ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
                            WHERE    ap.accounting_period_date = (		  SELECT   current_partition_date
																		FROM    EDW_PREPROD.dbo.partition_manager
																		WHERE   table_name = 'ALL')
						);

    BEGIN TRY
  
      BEGIN TRANSACTION 

	    DELETE FROM AW_SRC.premium_singapore.acm001
	  WHERE entdat >= @curr_period_startdate;

		INSERT INTO  AW_SRC.premium_singapore.acm001 ( ac_mth, ac_yr, ac1, ac2, ac3, ac4, ac5, ac6, ac7, ac8, acc_hand, aclevl, acno, ae, ahname, amt1, amt2, amt3, amt4, amt5, amt6, amt7, amt8, amtl1, amtl2, amtl3, amtl4, amtl5, amtl6, amtl7, amtl8, bal, baloc, bankab, bankac, bankbr, bankna, bankno, bankp, bankref, bckdat, bckid, bptr01, branch, brkdat, busdiv, c_enct, cardno, ccdate, cedco, cedent, cedno, cedref, cheqpr, cheque, chqGIRO, chqrec, class, clcode, clityp, clitypr, clname, cn_no, comdat, comm, comm_g, commp, comstat, curcod, curcod2, daddr1, daddr2, daddr3, daddr4, datcom, dept, detal1, detal2, disput, dname, docaie, dociln, docno, dpostc, drawer, dwlbank, dwldat, dwlflg, endcnt, entdat, enttim, erldat, expall, fee, fptr01, gacctno, gpstmt, inout, insnam, insno, insref, instot, intype, langug, latdat, lattyp, locae, merid, mlno, mltyp1, netamt, netamt2, netloc, netloc2, nzflag, payee, policy, poltyp, prem, prem_g, prfcde, prog, pslip, recno, ref, ref2, region, rencnt, stamp, stype, syid, tax, thcess, toprtpv, trangp, trndat, trnref, trnty1, trnty2, ttyref, usrid, vehreg)
		SELECT src.ac_mth, src.ac_yr, src.ac1, src.ac2, src.ac3, src.ac4, src.ac5, src.ac6, src.ac7, src.ac8, src.acc_hand, src.aclevl, src.acno, src.ae, src.ahname, src.amt1, src.amt2, src.amt3, src.amt4, src.amt5, src.amt6, src.amt7, src.amt8, src.amtl1, src.amtl2, src.amtl3, src.amtl4, src.amtl5, src.amtl6, src.amtl7, src.amtl8, src.bal, src.baloc, src.bankab, src.bankac, src.bankbr, src.bankna, src.bankno, src.bankp, src.bankref, src.bckdat, src.bckid, src.bptr01, src.branch, src.brkdat, src.busdiv, src.c_enct, src.cardno, src.ccdate, src.cedco, src.cedent, src.cedno, src.cedref, src.cheqpr, src.cheque, src.chqGIRO, src.chqrec, src.class, src.clcode, src.clityp, src.clitypr, src.clname, src.cn_no, src.comdat, src.comm, src.comm_g, src.commp, src.comstat, src.curcod, src.curcod2, src.daddr1, src.daddr2, src.daddr3, src.daddr4, src.datcom, src.dept, src.detal1, src.detal2, src.disput, src.dname, src.docaie, src.dociln, src.docno, src.dpostc, src.drawer, src.dwlbank, src.dwldat, src.dwlflg, src.endcnt, src.entdat, src.enttim, src.erldat, src.expall, src.fee, src.fptr01, src.gacctno, src.gpstmt, src.inout, src.insnam, src.insno, src.insref, src.instot, src.intype, src.langug, src.latdat, src.lattyp, src.locae, src.merid, src.mlno, src.mltyp1, src.netamt, src.netamt2, src.netloc, src.netloc2, src.nzflag, src.payee, src.policy, src.poltyp, src.prem, src.prem_g, src.prfcde, src.prog, src.pslip, src.recno, src.ref, src.ref2, src.region, src.rencnt, src.stamp, src.stype, src.syid, src.tax, src.thcess, src.toprtpv, src.trangp, src.trndat, src.trnref, src.trnty1, src.trnty2, src.ttyref, src.usrid, src.vehreg
		 FROM aw_stg.premium_singapore.acm001_Latest AS src
		 WHERE src.entdat >= @curr_period_startdate;

			MERGE aw_src.premium_singapore.acm001 target
            USING 
            ( SELECT ac_mth, ac_yr, ac1, ac2, ac3, ac4, ac5, ac6, ac7, ac8, acc_hand, aclevl, acno, ae, ahname, amt1, amt2, amt3, amt4, amt5, amt6, amt7, amt8, amtl1, amtl2, amtl3, amtl4, amtl5, amtl6, amtl7, amtl8, bal, baloc, bankab, bankac, bankbr, bankna, bankno, bankp, bankref, bckdat, bckid, bptr01, branch, brkdat, busdiv, c_enct, cardno, ccdate, cedco, cedent, cedno, cedref, cheqpr, cheque, chqGIRO, chqrec, class, clcode, clityp, clitypr, clname, cn_no, comdat, comm, comm_g, commp, comstat, curcod, curcod2, daddr1, daddr2, daddr3, daddr4, datcom, dept, detal1, detal2, disput, dname, docaie, dociln, docno, dpostc, drawer, dwlbank, dwldat, dwlflg, endcnt, entdat, enttim, erldat, expall, fee, fptr01, gacctno, gpstmt, inout, insnam, insno, insref, instot, intype, langug, latdat, lattyp, locae, merid, mlno, mltyp1, netamt, netamt2, netloc, netloc2, nzflag, payee, REPLACE(policy, ' ', '') AS policy, poltyp, prem, prem_g, prfcde, prog, pslip, recno, ref, ref2, region, rencnt, stamp, stype, syid, tax, thcess, toprtpv, trangp, trndat, trnref, trnty1, trnty2, ttyref, usrid, vehreg
              FROM aw_stg.premium_singapore.acm001_Latest
			  WHERE entdat < @curr_period_startdate
            ) src
            ON ( target.trnty1 = src.trnty1
             AND target.docno = src.docno
			 AND target.acno = src.acno
			 AND target.branch = src.branch
			 )
            WHEN NOT MATCHED 
              THEN INSERT ( ac_mth, ac_yr, ac1, ac2, ac3, ac4, ac5, ac6, ac7, ac8, acc_hand, aclevl, acno, ae, ahname, amt1, amt2, amt3, amt4, amt5, amt6, amt7, amt8, amtl1, amtl2, amtl3, amtl4, amtl5, amtl6, amtl7, amtl8, bal, baloc, bankab, bankac, bankbr, bankna, bankno, bankp, bankref, bckdat, bckid, bptr01, branch, brkdat, busdiv, c_enct, cardno, ccdate, cedco, cedent, cedno, cedref, cheqpr, cheque, chqGIRO, chqrec, class, clcode, clityp, clitypr, clname, cn_no, comdat, comm, comm_g, commp, comstat, curcod, curcod2, daddr1, daddr2, daddr3, daddr4, datcom, dept, detal1, detal2, disput, dname, docaie, dociln, docno, dpostc, drawer, dwlbank, dwldat, dwlflg, endcnt, entdat, enttim, erldat, expall, fee, fptr01, gacctno, gpstmt, inout, insnam, insno, insref, instot, intype, langug, latdat, lattyp, locae, merid, mlno, mltyp1, netamt, netamt2, netloc, netloc2, nzflag, payee, policy, poltyp, prem, prem_g, prfcde, prog, pslip, recno, ref, ref2, region, rencnt, stamp, stype, syid, tax, thcess, toprtpv, trangp, trndat, trnref, trnty1, trnty2, ttyref, usrid, vehreg
			        )
             VALUES ( src.ac_mth, src.ac_yr, src.ac1, src.ac2, src.ac3, src.ac4, src.ac5, src.ac6, src.ac7, src.ac8, src.acc_hand, src.aclevl, src.acno, src.ae, src.ahname, src.amt1, src.amt2, src.amt3, src.amt4, src.amt5, src.amt6, src.amt7, src.amt8, src.amtl1, src.amtl2, src.amtl3, src.amtl4, src.amtl5, src.amtl6, src.amtl7, src.amtl8, src.bal, src.baloc, src.bankab, src.bankac, src.bankbr, src.bankna, src.bankno, src.bankp, src.bankref, src.bckdat, src.bckid, src.bptr01, src.branch, src.brkdat, src.busdiv, src.c_enct, src.cardno, src.ccdate, src.cedco, src.cedent, src.cedno, src.cedref, src.cheqpr, src.cheque, src.chqGIRO, src.chqrec, src.class, src.clcode, src.clityp, src.clitypr, src.clname, src.cn_no, src.comdat, src.comm, src.comm_g, src.commp, src.comstat, src.curcod, src.curcod2, src.daddr1, src.daddr2, src.daddr3, src.daddr4, src.datcom, src.dept, src.detal1, src.detal2, src.disput, src.dname, src.docaie, src.dociln, src.docno, src.dpostc, src.drawer, src.dwlbank, src.dwldat, src.dwlflg, src.endcnt, src.entdat, src.enttim, src.erldat, src.expall, src.fee, src.fptr01, src.gacctno, src.gpstmt, src.inout, src.insnam, src.insno, src.insref, src.instot, src.intype, src.langug, src.latdat, src.lattyp, src.locae, src.merid, src.mlno, src.mltyp1, src.netamt, src.netamt2, src.netloc, src.netloc2, src.nzflag, src.payee, src.policy, src.poltyp, src.prem, src.prem_g, src.prfcde, src.prog, src.pslip, src.recno, src.ref, src.ref2, src.region, src.rencnt, src.stamp, src.stype, src.syid, src.tax, src.thcess, src.toprtpv, src.trangp, src.trndat, src.trnref, src.trnty1, src.trnty2, src.ttyref, src.usrid, src.vehreg
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.ac_mth = src.ac_mth,
target.ac_yr = src.ac_yr,
target.ac1 = src.ac1,
target.ac2 = src.ac2,
target.ac3 = src.ac3,
target.ac4 = src.ac4,
target.ac5 = src.ac5,
target.ac6 = src.ac6,
target.ac7 = src.ac7,
target.ac8 = src.ac8,
target.acc_hand = src.acc_hand,
target.aclevl = src.aclevl,
target.acno = src.acno,
target.ae = src.ae,
target.ahname = src.ahname,
target.amt1 = src.amt1,
target.amt2 = src.amt2,
target.amt3 = src.amt3,
target.amt4 = src.amt4,
target.amt5 = src.amt5,
target.amt6 = src.amt6,
target.amt7 = src.amt7,
target.amt8 = src.amt8,
target.amtl1 = src.amtl1,
target.amtl2 = src.amtl2,
target.amtl3 = src.amtl3,
target.amtl4 = src.amtl4,
target.amtl5 = src.amtl5,
target.amtl6 = src.amtl6,
target.amtl7 = src.amtl7,
target.amtl8 = src.amtl8,
target.bal = src.bal,
target.baloc = src.baloc,
target.bankab = src.bankab,
target.bankac = src.bankac,
target.bankbr = src.bankbr,
target.bankna = src.bankna,
target.bankno = src.bankno,
target.bankp = src.bankp,
target.bankref = src.bankref,
target.bckdat = src.bckdat,
target.bckid = src.bckid,
target.bptr01 = src.bptr01,
target.branch = src.branch,
target.brkdat = src.brkdat,
target.busdiv = src.busdiv,
target.c_enct = src.c_enct,
target.cardno = src.cardno,
target.ccdate = src.ccdate,
target.cedco = src.cedco,
target.cedent = src.cedent,
target.cedno = src.cedno,
target.cedref = src.cedref,
target.cheqpr = src.cheqpr,
target.cheque = src.cheque,
target.chqGIRO = src.chqGIRO,
target.chqrec = src.chqrec,
target.class = src.class,
target.clcode = src.clcode,
target.clityp = src.clityp,
target.clitypr = src.clitypr,
target.clname = src.clname,
target.cn_no = src.cn_no,
target.comdat = src.comdat,
target.comm = src.comm,
target.comm_g = src.comm_g,
target.commp = src.commp,
target.comstat = src.comstat,
target.curcod = src.curcod,
target.curcod2 = src.curcod2,
target.daddr1 = src.daddr1,
target.daddr2 = src.daddr2,
target.daddr3 = src.daddr3,
target.daddr4 = src.daddr4,
target.datcom = src.datcom,
target.dept = src.dept,
target.detal1 = src.detal1,
target.detal2 = src.detal2,
target.disput = src.disput,
target.dname = src.dname,
target.docaie = src.docaie,
target.dociln = src.dociln,
target.docno = src.docno,
target.dpostc = src.dpostc,
target.drawer = src.drawer,
target.dwlbank = src.dwlbank,
target.dwldat = src.dwldat,
target.dwlflg = src.dwlflg,
target.endcnt = src.endcnt,
target.entdat = src.entdat,
target.enttim = src.enttim,
target.erldat = src.erldat,
target.expall = src.expall,
target.fee = src.fee,
target.fptr01 = src.fptr01,
target.gacctno = src.gacctno,
target.gpstmt = src.gpstmt,
target.inout = src.inout,
target.insnam = src.insnam,
target.insno = src.insno,
target.insref = src.insref,
target.instot = src.instot,
target.intype = src.intype,
target.langug = src.langug,
target.latdat = src.latdat,
target.lattyp = src.lattyp,
target.locae = src.locae,
target.merid = src.merid,
target.mlno = src.mlno,
target.mltyp1 = src.mltyp1,
target.netamt = src.netamt,
target.netamt2 = src.netamt2,
target.netloc = src.netloc,
target.netloc2 = src.netloc2,
target.nzflag = src.nzflag,
target.payee = src.payee,
target.policy = src.policy,
target.poltyp = src.poltyp,
target.prem = src.prem,
target.prem_g = src.prem_g,
target.prfcde = src.prfcde,
target.prog = src.prog,
target.pslip = src.pslip,
target.recno = src.recno,
target.ref = src.ref,
target.ref2 = src.ref2,
target.region = src.region,
target.rencnt = src.rencnt,
target.stamp = src.stamp,
target.stype = src.stype,
target.syid = src.syid,
target.tax = src.tax,
target.thcess = src.thcess,
target.toprtpv = src.toprtpv,
target.trangp = src.trangp,
target.trndat = src.trndat,
target.trnref = src.trnref,
target.trnty1 = src.trnty1,
target.trnty2 = src.trnty2,
target.ttyref = src.ttyref,
target.usrid = src.usrid,
target.vehreg = src.vehreg

            OUTPUT $Action Action_Out, src.ac_mth, src.ac_yr, src.ac1, src.ac2, src.ac3, src.ac4, src.ac5, src.ac6, src.ac7, src.ac8, src.acc_hand, src.aclevl, src.acno, src.ae, src.ahname, src.amt1, src.amt2, src.amt3, src.amt4, src.amt5, src.amt6, src.amt7, src.amt8, src.amtl1, src.amtl2, src.amtl3, src.amtl4, src.amtl5, src.amtl6, src.amtl7, src.amtl8, src.bal, src.baloc, src.bankab, src.bankac, src.bankbr, src.bankna, src.bankno, src.bankp, src.bankref, src.bckdat, src.bckid, src.bptr01, src.branch, src.brkdat, src.busdiv, src.c_enct, src.cardno, src.ccdate, src.cedco, src.cedent, src.cedno, src.cedref, src.cheqpr, src.cheque, src.chqGIRO, src.chqrec, src.class, src.clcode, src.clityp, src.clitypr, src.clname, src.cn_no, src.comdat, src.comm, src.comm_g, src.commp, src.comstat, src.curcod, src.curcod2, src.daddr1, src.daddr2, src.daddr3, src.daddr4, src.datcom, src.dept, src.detal1, src.detal2, src.disput, src.dname, src.docaie, src.dociln, src.docno, src.dpostc, src.drawer, src.dwlbank, src.dwldat, src.dwlflg, src.endcnt, src.entdat, src.enttim, src.erldat, src.expall, src.fee, src.fptr01, src.gacctno, src.gpstmt, src.inout, src.insnam, src.insno, src.insref, src.instot, src.intype, src.langug, src.latdat, src.lattyp, src.locae, src.merid, src.mlno, src.mltyp1, src.netamt, src.netamt2, src.netloc, src.netloc2, src.nzflag, src.payee, src.policy, src.poltyp, src.prem, src.prem_g, src.prfcde, src.prog, src.pslip, src.recno, src.ref, src.ref2, src.region, src.rencnt, src.stamp, src.stype, src.syid, src.tax, src.thcess, src.toprtpv, src.trangp, src.trndat, src.trnref, src.trnty1, src.trnty2, src.ttyref, src.usrid, src.vehreg
            INTO ##temp_acm001_merge_output;
 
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
                      
