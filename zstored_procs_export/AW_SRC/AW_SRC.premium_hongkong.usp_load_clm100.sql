-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_clm100


--exec aw_Src.premium_hongkong.usp_load_clm100

CREATE PROCEDURE premium_hongkong.usp_load_clm100

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_clm100
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
	**    10/11/2020  Punna Reddy        add field  clm100.brkref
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm100_merge_output'))  
      DROP TABLE ##temp_clm100_merge_output
    
    CREATE TABLE ##temp_clm100_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    ackprted bit NULL,
acno1 varchar(28) NULL,
addr1 varchar(140) NULL,
addr2 varchar(140) NULL,
addr3 varchar(140) NULL,
addr4 varchar(80) NULL,
addresee varchar(28) NULL,
agent varchar(28) NULL,
bckdat date NULL,
bckid varchar(8) NULL,
billco varchar(4) NULL,
bptr01 int NULL,
branch varchar(8) NULL,
bs_cd varchar(4) NULL,
busreg varchar(56) NULL,
cagcod varchar(8) NULL,
cedces varchar(64) NULL,
cedclm varchar(64) NULL,
cedco varchar(28) NULL,
cedpol varchar(64) NULL,
cha_no varchar(80) NULL,
claim varchar(48) NULL,
class varchar(16) NULL,
clmnae bit NULL,
cn_no int NULL,
cntry varchar(8) NULL,
co_per numeric(17,2) NULL,
coins bit NULL,
comdat date NULL,
constr varchar(8) NULL,
d_post varchar(24) NULL,
deftxtaf varchar(12) NULL,
deftxtat varchar(12) NULL,
dept varchar(4) NULL,
dir_ri bit NULL,
distct varchar(16) NULL,
drinew varchar(60) NULL,
driold varchar(60) NULL,
endcnt int NULL,
eng_no varchar(80) NULL,
entdat date NULL,
entid varchar(24) NULL,
enttim varchar(32) NULL,
event varchar(48) NULL,
expdat date NULL,
finclo date NULL,
finint varchar(28) NULL,
fname varchar(140) NULL,
fptr01 int NULL,
giadat date NULL,
icno varchar(60) NULL,
insref varchar(28) NULL,
itemno int NULL,
logbok varchar(32) NULL,
losdat date NULL,
loss1 varchar(140) NULL,
loss2 varchar(140) NULL,
loss3 varchar(140) NULL,
lostim varchar(20) NULL,
mainfrdat date NULL,
maintodat date NULL,
name1 varchar(200) NULL,
name2 varchar(200) NULL,
name3 varchar(200) NULL,
ncbrein date NULL,
ncbreusr varchar(24) NULL,
ncbwd date NULL,
ncbwdusr varchar(24) NULL,
no_ack int NULL,
notdat date NULL,
ntitle varchar(60) NULL,
nxtdat date NULL,
nxtid varchar(48) NULL,
occlim varchar(4) NULL,
occupn varchar(100) NULL,
oldic varchar(60) NULL,
opnpol varchar(64) NULL,
paid numeric(17,2) NULL,
paid_r numeric(17,2) NULL,
pcrisk varchar(32) NULL,
policy varchar(64) NULL,
polonf varchar(4) NULL,
poltyp varchar(16) NULL,
postcd varchar(32) NULL,
prloss int NULL,
prtackiln varchar(4) NULL,
recip varchar(4) NULL,
refno varchar(80) NULL,
rencnt int NULL,
res_t numeric(17,2) NULL,
res_t_r numeric(17,2) NULL,
rescur varchar(12) NULL,
resrat numeric(17,4) NULL,
retdat date NULL,
revdat date NULL,
revid varchar(24) NULL,
revtim varchar(32) NULL,
riskgp int NULL,
riskno int NULL,
sg_cod varchar(8) NULL,
sicurr varchar(12) NULL,
styp20 varchar(960) NULL,
Sub_exp date NULL,
Sub_purge varchar(4) NULL,
subdat date NULL,
sval20 varchar(960) NULL,
testfrdat date NULL,
testtodat date NULL,
[top] varchar(8) NULL,
topay numeric(17,2) NULL,
topay_r numeric(17,2) NULL,
tot_ri numeric(21,6) NULL,
undyr varchar(16) NULL,
vehves varchar(160) NULL,
vesno varchar(24) NULL,
yrmanu int NULL,
brkref VARCHAR(28) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.clm100 target
            USING 
            ( SELECT ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, bptr01, branch, bs_cd, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cn_no, cntry, co_per, coins, comdat, constr, d_post, deftxtaf, deftxtat, dept, dir_ri, distct, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, finclo, finint, fname, fptr01, giadat, icno, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, mainfrdat, maintodat, name1, name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol, paid, paid_r, pcrisk, REPLACE(policy, ' ', '') AS policy, polonf, poltyp, postcd, prloss, prtackiln, recip, refno, rencnt, res_t, res_t_r, rescur, resrat, retdat, revdat, revid, revtim, riskgp, riskno, sg_cod, sicurr, styp20, Sub_exp, Sub_purge, subdat, sval20, testfrdat, testtodat, [top], topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu,brkref
              FROM aw_stg.premium_hongkong.clm100_Latest
            ) src
            ON ( target.claim = src.claim)
            WHEN NOT MATCHED 
              THEN INSERT ( ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, bptr01, branch, bs_cd, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cn_no, cntry, co_per, coins, comdat, constr, d_post, deftxtaf, deftxtat, dept, dir_ri, distct, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, finclo, finint, fname, fptr01, giadat, icno, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, mainfrdat, maintodat, name1, name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol, paid, paid_r, pcrisk, policy, polonf, poltyp, postcd, prloss, prtackiln, recip, refno, rencnt, res_t, res_t_r, rescur, resrat, retdat, revdat, revid, revtim, riskgp, riskno, sg_cod, sicurr, styp20, Sub_exp, Sub_purge, subdat, sval20, testfrdat, testtodat, [top], topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu,brkref
			        )
             VALUES ( src.ackprted, src.acno1, src.addr1, src.addr2, src.addr3, src.addr4, src.addresee, src.agent, src.bckdat, src.bckid, src.billco, src.bptr01, src.branch, src.bs_cd, src.busreg, src.cagcod, src.cedces, src.cedclm, src.cedco, src.cedpol, src.cha_no, src.claim, src.class, src.clmnae, src.cn_no, src.cntry, src.co_per, src.coins, src.comdat, src.constr, src.d_post, src.deftxtaf, src.deftxtat, src.dept, src.dir_ri, src.distct, src.drinew, src.driold, src.endcnt, src.eng_no, src.entdat, src.entid, src.enttim, src.event, src.expdat, src.finclo, src.finint, src.fname, src.fptr01, src.giadat, src.icno, src.insref, src.itemno, src.logbok, src.losdat, src.loss1, src.loss2, src.loss3, src.lostim, src.mainfrdat, src.maintodat, src.name1, src.name2, src.name3, src.ncbrein, src.ncbreusr, src.ncbwd, src.ncbwdusr, src.no_ack, src.notdat, src.ntitle, src.nxtdat, src.nxtid, src.occlim, src.occupn, src.oldic, src.opnpol, src.paid, src.paid_r, src.pcrisk, src.policy, src.polonf, src.poltyp, src.postcd, src.prloss, src.prtackiln, src.recip, src.refno, src.rencnt, src.res_t, src.res_t_r, src.rescur, src.resrat, src.retdat, src.revdat, src.revid, src.revtim, src.riskgp, src.riskno, src.sg_cod, src.sicurr, src.styp20, src.Sub_exp, src.Sub_purge, src.subdat, src.sval20, src.testfrdat, src.testtodat, src.[top], src.topay, src.topay_r, src.tot_ri, src.undyr, src.vehves, src.vesno, src.yrmanu,src.brkref
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.ackprted = src.ackprted,
target.acno1 = src.acno1,
target.addr1 = src.addr1,
target.addr2 = src.addr2,
target.addr3 = src.addr3,
target.addr4 = src.addr4,
target.addresee = src.addresee,
target.agent = src.agent,
target.bckdat = src.bckdat,
target.bckid = src.bckid,
target.billco = src.billco,
target.bptr01 = src.bptr01,
target.branch = src.branch,
target.bs_cd = src.bs_cd,
target.busreg = src.busreg,
target.cagcod = src.cagcod,
target.cedces = src.cedces,
target.cedclm = src.cedclm,
target.cedco = src.cedco,
target.cedpol = src.cedpol,
target.cha_no = src.cha_no,
target.claim = src.claim,
target.class = src.class,
target.clmnae = src.clmnae,
target.cn_no = src.cn_no,
target.cntry = src.cntry,
target.co_per = src.co_per,
target.coins = src.coins,
target.comdat = src.comdat,
target.constr = src.constr,
target.d_post = src.d_post,
target.deftxtaf = src.deftxtaf,
target.deftxtat = src.deftxtat,
target.dept = src.dept,
target.dir_ri = src.dir_ri,
target.distct = src.distct,
target.drinew = src.drinew,
target.driold = src.driold,
target.endcnt = src.endcnt,
target.eng_no = src.eng_no,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.event = src.event,
target.expdat = src.expdat,
target.finclo = src.finclo,
target.finint = src.finint,
target.fname = src.fname,
target.fptr01 = src.fptr01,
target.giadat = src.giadat,
target.icno = src.icno,
target.insref = src.insref,
target.itemno = src.itemno,
target.logbok = src.logbok,
target.losdat = src.losdat,
target.loss1 = src.loss1,
target.loss2 = src.loss2,
target.loss3 = src.loss3,
target.lostim = src.lostim,
target.mainfrdat = src.mainfrdat,
target.maintodat = src.maintodat,
target.name1 = src.name1,
target.name2 = src.name2,
target.name3 = src.name3,
target.ncbrein = src.ncbrein,
target.ncbreusr = src.ncbreusr,
target.ncbwd = src.ncbwd,
target.ncbwdusr = src.ncbwdusr,
target.no_ack = src.no_ack,
target.notdat = src.notdat,
target.ntitle = src.ntitle,
target.nxtdat = src.nxtdat,
target.nxtid = src.nxtid,
target.occlim = src.occlim,
target.occupn = src.occupn,
target.oldic = src.oldic,
target.opnpol = src.opnpol,
target.paid = src.paid,
target.paid_r = src.paid_r,
target.pcrisk = src.pcrisk,
target.policy = src.policy,
target.polonf = src.polonf,
target.poltyp = src.poltyp,
target.postcd = src.postcd,
target.prloss = src.prloss,
target.prtackiln = src.prtackiln,
target.recip = src.recip,
target.refno = src.refno,
target.rencnt = src.rencnt,
target.res_t = src.res_t,
target.res_t_r = src.res_t_r,
target.rescur = src.rescur,
target.resrat = src.resrat,
target.retdat = src.retdat,
target.revdat = src.revdat,
target.revid = src.revid,
target.revtim = src.revtim,
target.riskgp = src.riskgp,
target.riskno = src.riskno,
target.sg_cod = src.sg_cod,
target.sicurr = src.sicurr,
target.styp20 = src.styp20,
target.Sub_exp = src.Sub_exp,
target.Sub_purge = src.Sub_purge,
target.subdat = src.subdat,
target.sval20 = src.sval20,
target.testfrdat = src.testfrdat,
target.testtodat = src.testtodat,
target.[top] = src.[top],
target.topay = src.topay,
target.topay_r = src.topay_r,
target.tot_ri = src.tot_ri,
target.undyr = src.undyr,
target.vehves = src.vehves,
target.vesno = src.vesno,
target.yrmanu = src.yrmanu,
target.brkref = src.brkref

            OUTPUT $Action Action_Out, src.ackprted, src.acno1, src.addr1, src.addr2, src.addr3, src.addr4, src.addresee, src.agent, src.bckdat, src.bckid, src.billco, src.bptr01, src.branch, src.bs_cd, src.busreg, src.cagcod, src.cedces, src.cedclm, src.cedco, src.cedpol, src.cha_no, src.claim, src.class, src.clmnae, src.cn_no, src.cntry, src.co_per, src.coins, src.comdat, src.constr, src.d_post, src.deftxtaf, src.deftxtat, src.dept, src.dir_ri, src.distct, src.drinew, src.driold, src.endcnt, src.eng_no, src.entdat, src.entid, src.enttim, src.event, src.expdat, src.finclo, src.finint, src.fname, src.fptr01, src.giadat, src.icno, src.insref, src.itemno, src.logbok, src.losdat, src.loss1, src.loss2, src.loss3, src.lostim, src.mainfrdat, src.maintodat, src.name1, src.name2, src.name3, src.ncbrein, src.ncbreusr, src.ncbwd, src.ncbwdusr, src.no_ack, src.notdat, src.ntitle, src.nxtdat, src.nxtid, src.occlim, src.occupn, src.oldic, src.opnpol, src.paid, src.paid_r, src.pcrisk, src.policy, src.polonf, src.poltyp, src.postcd, src.prloss, src.prtackiln, src.recip, src.refno, src.rencnt, src.res_t, src.res_t_r, src.rescur, src.resrat, src.retdat, src.revdat, src.revid, src.revtim, src.riskgp, src.riskno, src.sg_cod, src.sicurr, src.styp20, src.Sub_exp, src.Sub_purge, src.subdat, src.sval20, src.testfrdat, src.testtodat, src.[top], src.topay, src.topay_r, src.tot_ri, src.undyr, src.vehves, src.vesno, src.yrmanu,src.brkref
            INTO ##temp_clm100_merge_output;
 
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
                      
