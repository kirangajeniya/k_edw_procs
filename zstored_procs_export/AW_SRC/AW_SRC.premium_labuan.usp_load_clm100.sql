-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clm100


--exec aw_Src.premium_labuan.usp_load_clm100

CREATE PROCEDURE premium_labuan.usp_load_clm100

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clm100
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm100_merge_output'))  
      DROP TABLE ##temp_clm100_merge_output
    
    CREATE TABLE ##temp_clm100_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    acc_hand varchar(20) NULL,
ackprted bit NULL,
acno1 varchar(14) NULL,
addr1 varchar(70) NULL,
addr2 varchar(70) NULL,
addr3 varchar(70) NULL,
addr4 varchar(40) NULL,
addresee varchar(14) NULL,
agent varchar(14) NULL,
bckdat date NULL,
bckid varchar(4) NULL,
billco varchar(2) NULL,
border bit NULL,
bptr01 bigint NULL,
branch varchar(4) NULL,
bs_cd varchar(2) NULL,
busdiv varchar(8) NULL,
busreg varchar(28) NULL,
cagcod varchar(4) NULL,
cedces varchar(36) NULL,
cedclm varchar(32) NULL,
cedco varchar(14) NULL,
cedpol varchar(36) NULL,
cha_no varchar(50) NULL,
claim varchar(24) NULL,
class varchar(8) NULL,
clmnae bit NULL,
cmtnric varchar(40) NULL,
cmtPolNo varchar(40) NULL,
cn_no int NULL,
cntry varchar(4) NULL,
cntryt varchar(4) NULL,
co_per numeric(17,2) NULL,
coins bit NULL,
comdat date NULL,
comet bit NULL,
constr varchar(4) NULL,
d_post varchar(12) NULL,
datlic date NULL,
dbirth date NULL,
deftxtaf varchar(6) NULL,
deftxtat varchar(6) NULL,
dept varchar(2) NULL,
dir_ri bit NULL,
distct varchar(8) NULL,
dricno varchar(40) NULL,
drinam varchar(70) NULL,
drinew varchar(30) NULL,
driold varchar(30) NULL,
endcnt int NULL,
eng_no varchar(40) NULL,
entdat date NULL,
entid varchar(12) NULL,
enttim varchar(16) NULL,
event varchar(24) NULL,
expdat date NULL,
expmth int NULL,
expyr int NULL,
finclo date NULL,
finint varchar(14) NULL,
fname varchar(70) NULL,
fptr01 bigint NULL,
giadat date NULL,
grsind varchar(2) NULL,
icno varchar(40) NULL,
insnam varchar(100) NULL,
insref varchar(14) NULL,
itemno int NULL,
logbok varchar(16) NULL,
losdat date NULL,
loss1 varchar(70) NULL,
loss2 varchar(70) NULL,
loss3 varchar(70) NULL,
lostim varchar(10) NULL,
name1 varchar(100) NULL,
name2 varchar(100) NULL,
name3 varchar(100) NULL,
ncbrein date NULL,
ncbreusr varchar(12) NULL,
ncbwd date NULL,
ncbwdusr varchar(12) NULL,
no_ack int NULL,
notdat date NULL,
ntitle varchar(30) NULL,
nxtdat date NULL,
nxtid varchar(24) NULL,
occlim varchar(2) NULL,
occupn varchar(12) NULL,
oldic varchar(30) NULL,
opnpol varchar(36) NULL,
paid numeric(17,2) NULL,
paid_r numeric(17,2) NULL,
pcrisk varchar(16) NULL,
policy varchar(32) NULL,
polonf varchar(2) NULL,
poltyp varchar(8) NULL,
postcd varchar(16) NULL,
prloss int NULL,
prtackiln varchar(2) NULL,
recip varchar(2) NULL,
recxol varchar(2) NULL,
refno varchar(40) NULL,
reldes varchar(70) NULL,
rencnt int NULL,
res_t numeric(17,2) NULL,
res_t_r numeric(17,2) NULL,
rescur varchar(6) NULL,
retdat date NULL,
revdat date NULL,
revid varchar(12) NULL,
revtim varchar(16) NULL,
riskgp int NULL,
riskno int NULL,
rptdat date NULL,
rpttim varchar(10) NULL,
sg_cod varchar(4) NULL,
sg_grp varchar(4) NULL,
sicurr varchar(6) NULL,
spcbus varchar(2) NULL,
styp20 varchar(480) NULL,
Sub_exp date NULL,
Sub_purge varchar(2) NULL,
subdat date NULL,
sval20 varchar(480) NULL,
topay numeric(17,2) NULL,
topay_r numeric(17,2) NULL,
tot_ri numeric(21,6) NULL,
undyr varchar(8) NULL,
vehves varchar(80) NULL,
vesno varchar(12) NULL,
yrmanu int NULL,
prfcde varchar(10) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 

              TRUNCATE TABLE aw_src.premium_labuan.clm100
              
              INSERT INTO aw_src.premium_labuan.clm100( acc_hand, ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, border, bptr01
              , branch, bs_cd, busdiv, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cmtnric, cmtPolNo
              , cn_no, cntry, cntryt, co_per, coins, comdat, comet, constr, d_post, datlic, dbirth, deftxtaf, deftxtat, dept, dir_ri
              , distct, dricno, drinam, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, expmth, expyr, finclo
              , finint, fname, fptr01, giadat, grsind, icno, insnam, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, name1
              , name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol
              , paid, paid_r, pcrisk, policy, polonf, poltyp, postcd, prloss, prtackiln, recip, recxol, refno, reldes, rencnt, res_t
              , res_t_r, rescur, retdat, revdat, revid, revtim, riskgp, riskno, rptdat, rpttim, sg_cod, sg_grp, sicurr, spcbus, styp20
              , Sub_exp, Sub_purge, subdat, sval20, topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu, prfcde
			        )
              SELECT acc_hand, ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, border, bptr01
              , branch, bs_cd, busdiv, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cmtnric, cmtPolNo
              , cn_no, cntry, cntryt, co_per, coins, comdat, comet, constr, d_post, datlic, dbirth, deftxtaf, deftxtat, dept, dir_ri
              , distct, dricno, drinam, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, expmth, expyr, finclo
              , finint, fname, fptr01, giadat, grsind, icno, insnam, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, name1
              , name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol
              , paid, paid_r, pcrisk, REPLACE(policy, ' ', '') AS policy, polonf, poltyp, postcd, prloss, prtackiln, recip, recxol, refno, reldes, rencnt, res_t
              , res_t_r, rescur, retdat, revdat, revid, revtim, riskgp, riskno, rptdat, rpttim, sg_cod, sg_grp, sicurr, spcbus, styp20
              , Sub_exp, Sub_purge, subdat, sval20, topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu, prfcde
              FROM aw_stg.premium_labuan.clm100_Latest			        
/*
			   MERGE aw_src.premium_labuan.clm100 target
            USING 
            ( SELECT acc_hand, ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, border, bptr01
            , branch, bs_cd, busdiv, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cmtnric, cmtPolNo
            , cn_no, cntry, cntryt, co_per, coins, comdat, comet, constr, d_post, datlic, dbirth, deftxtaf, deftxtat, dept, dir_ri
            , distct, dricno, drinam, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, expmth, expyr, finclo
            , finint, fname, fptr01, giadat, grsind, icno, insnam, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, name1
            , name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol
            , paid, paid_r, pcrisk, REPLACE(policy, ' ', '') AS policy, polonf, poltyp, postcd, prloss, prtackiln, recip, recxol, refno, reldes, rencnt, res_t
            , res_t_r, rescur, retdat, revdat, revid, revtim, riskgp, riskno, rptdat, rpttim, sg_cod, sg_grp, sicurr, spcbus, styp20
            , Sub_exp, Sub_purge, subdat, sval20, topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu, prfcde
              FROM aw_stg.premium_labuan.clm100_Latest
                            --WHERE claim IN ('SLF1200005', 'SLF1200002', 'SLF1200003', 'SLF1200004')
            ) src
            ON ( target.claim = src.claim)
            WHEN NOT MATCHED 
              THEN INSERT ( acc_hand, ackprted, acno1, addr1, addr2, addr3, addr4, addresee, agent, bckdat, bckid, billco, border, bptr01
              , branch, bs_cd, busdiv, busreg, cagcod, cedces, cedclm, cedco, cedpol, cha_no, claim, class, clmnae, cmtnric, cmtPolNo
              , cn_no, cntry, cntryt, co_per, coins, comdat, comet, constr, d_post, datlic, dbirth, deftxtaf, deftxtat, dept, dir_ri
              , distct, dricno, drinam, drinew, driold, endcnt, eng_no, entdat, entid, enttim, event, expdat, expmth, expyr, finclo
              , finint, fname, fptr01, giadat, grsind, icno, insnam, insref, itemno, logbok, losdat, loss1, loss2, loss3, lostim, name1
              , name2, name3, ncbrein, ncbreusr, ncbwd, ncbwdusr, no_ack, notdat, ntitle, nxtdat, nxtid, occlim, occupn, oldic, opnpol
              , paid, paid_r, pcrisk, policy, polonf, poltyp, postcd, prloss, prtackiln, recip, recxol, refno, reldes, rencnt, res_t
              , res_t_r, rescur, retdat, revdat, revid, revtim, riskgp, riskno, rptdat, rpttim, sg_cod, sg_grp, sicurr, spcbus, styp20
              , Sub_exp, Sub_purge, subdat, sval20, topay, topay_r, tot_ri, undyr, vehves, vesno, yrmanu, prfcde
			        )
             VALUES ( src.acc_hand, src.ackprted, src.acno1, src.addr1, src.addr2, src.addr3, src.addr4, src.addresee, src.agent
             , src.bckdat, src.bckid, src.billco, src.border, src.bptr01, src.branch, src.bs_cd, src.busdiv, src.busreg, src.cagcod
             , src.cedces, src.cedclm, src.cedco, src.cedpol, src.cha_no, src.claim, src.class, src.clmnae, src.cmtnric, src.cmtPolNo
             , src.cn_no, src.cntry, src.cntryt, src.co_per, src.coins, src.comdat, src.comet, src.constr, src.d_post, src.datlic
             , src.dbirth, src.deftxtaf, src.deftxtat, src.dept, src.dir_ri, src.distct, src.dricno, src.drinam, src.drinew, src.driold
             , src.endcnt, src.eng_no, src.entdat, src.entid, src.enttim, src.event, src.expdat, src.expmth, src.expyr, src.finclo
             , src.finint, src.fname, src.fptr01, src.giadat, src.grsind, src.icno, src.insnam, src.insref, src.itemno, src.logbok
             , src.losdat, src.loss1, src.loss2, src.loss3, src.lostim, src.name1, src.name2, src.name3, src.ncbrein, src.ncbreusr
             , src.ncbwd, src.ncbwdusr, src.no_ack, src.notdat, src.ntitle, src.nxtdat, src.nxtid, src.occlim, src.occupn, src.oldic
             , src.opnpol, src.paid, src.paid_r, src.pcrisk, src.policy, src.polonf, src.poltyp, src.postcd, src.prloss, src.prtackiln
             , src.recip, src.recxol, src.refno, src.reldes, src.rencnt, src.res_t, src.res_t_r, src.rescur, src.retdat, src.revdat
             , src.revid, src.revtim, src.riskgp, src.riskno, src.rptdat, src.rpttim, src.sg_cod, src.sg_grp, src.sicurr, src.spcbus
             , src.styp20, src.Sub_exp, src.Sub_purge, src.subdat, src.sval20, src.topay, src.topay_r, src.tot_ri, src.undyr, src.vehves
             , src.vesno, src.yrmanu, src.prfcde
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.acc_hand = src.acc_hand,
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
target.border = src.border,
target.bptr01 = src.bptr01,
target.branch = src.branch,
target.bs_cd = src.bs_cd,
target.busdiv = src.busdiv,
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
target.cmtnric = src.cmtnric,
target.cmtPolNo = src.cmtPolNo,
target.cn_no = src.cn_no,
target.cntry = src.cntry,
target.cntryt = src.cntryt,
target.co_per = src.co_per,
target.coins = src.coins,
target.comdat = src.comdat,
target.comet = src.comet,
target.constr = src.constr,
target.d_post = src.d_post,
target.datlic = src.datlic,
target.dbirth = src.dbirth,
target.deftxtaf = src.deftxtaf,
target.deftxtat = src.deftxtat,
target.dept = src.dept,
target.dir_ri = src.dir_ri,
target.distct = src.distct,
target.dricno = src.dricno,
target.drinam = src.drinam,
target.drinew = src.drinew,
target.driold = src.driold,
target.endcnt = src.endcnt,
target.eng_no = src.eng_no,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.event = src.event,
target.expdat = src.expdat,
target.expmth = src.expmth,
target.expyr = src.expyr,
target.finclo = src.finclo,
target.finint = src.finint,
target.fname = src.fname,
target.fptr01 = src.fptr01,
target.giadat = src.giadat,
target.grsind = src.grsind,
target.icno = src.icno,
target.insnam = src.insnam,
target.insref = src.insref,
target.itemno = src.itemno,
target.logbok = src.logbok,
target.losdat = src.losdat,
target.loss1 = src.loss1,
target.loss2 = src.loss2,
target.loss3 = src.loss3,
target.lostim = src.lostim,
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
target.recxol = src.recxol,
target.refno = src.refno,
target.reldes = src.reldes,
target.rencnt = src.rencnt,
target.res_t = src.res_t,
target.res_t_r = src.res_t_r,
target.rescur = src.rescur,
target.retdat = src.retdat,
target.revdat = src.revdat,
target.revid = src.revid,
target.revtim = src.revtim,
target.riskgp = src.riskgp,
target.riskno = src.riskno,
target.rptdat = src.rptdat,
target.rpttim = src.rpttim,
target.sg_cod = src.sg_cod,
target.sg_grp = src.sg_grp,
target.sicurr = src.sicurr,
target.spcbus = src.spcbus,
target.styp20 = src.styp20,
target.Sub_exp = src.Sub_exp,
target.Sub_purge = src.Sub_purge,
target.subdat = src.subdat,
target.sval20 = src.sval20,
target.topay = src.topay,
target.topay_r = src.topay_r,
target.tot_ri = src.tot_ri,
target.undyr = src.undyr,
target.vehves = src.vehves,
target.vesno = src.vesno,
target.yrmanu = src.yrmanu,
target.prfcde = src.prfcde

            OUTPUT $Action Action_Out, src.acc_hand, src.ackprted, src.acno1, src.addr1, src.addr2, src.addr3, src.addr4, src.addresee
            , src.agent, src.bckdat, src.bckid, src.billco, src.border, src.bptr01, src.branch, src.bs_cd, src.busdiv, src.busreg
            , src.cagcod, src.cedces, src.cedclm, src.cedco, src.cedpol, src.cha_no, src.claim, src.class, src.clmnae, src.cmtnric
            , src.cmtPolNo, src.cn_no, src.cntry, src.cntryt, src.co_per, src.coins, src.comdat, src.comet, src.constr, src.d_post
            , src.datlic, src.dbirth, src.deftxtaf, src.deftxtat, src.dept, src.dir_ri, src.distct, src.dricno, src.drinam, src.drinew
            , src.driold, src.endcnt, src.eng_no, src.entdat, src.entid, src.enttim, src.event, src.expdat, src.expmth, src.expyr
            , src.finclo, src.finint, src.fname, src.fptr01, src.giadat, src.grsind, src.icno, src.insnam, src.insref, src.itemno
            , src.logbok, src.losdat, src.loss1, src.loss2, src.loss3, src.lostim, src.name1, src.name2, src.name3, src.ncbrein
            , src.ncbreusr, src.ncbwd, src.ncbwdusr, src.no_ack, src.notdat, src.ntitle, src.nxtdat, src.nxtid, src.occlim, src.occupn
            , src.oldic, src.opnpol, src.paid, src.paid_r, src.pcrisk, src.policy, src.polonf, src.poltyp, src.postcd, src.prloss
            , src.prtackiln, src.recip, src.recxol, src.refno, src.reldes, src.rencnt, src.res_t, src.res_t_r, src.rescur, src.retdat
            , src.revdat, src.revid, src.revtim, src.riskgp, src.riskno, src.rptdat, src.rpttim, src.sg_cod, src.sg_grp, src.sicurr
            , src.spcbus, src.styp20, src.Sub_exp, src.Sub_purge, src.subdat, src.sval20, src.topay, src.topay_r, src.tot_ri, src.undyr
            , src.vehves, src.vesno, src.yrmanu, src.prfcde
            INTO ##temp_clm100_merge_output;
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
                      
