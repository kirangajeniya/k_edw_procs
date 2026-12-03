-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm100


--exec aw_Src.premium_hongkong.usp_load_uwm100
--SELECT * FROM aw_stg.premium_hongkong.uwm100_latest

CREATE PROCEDURE premium_hongkong.usp_load_uwm100

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm100
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
  **	  03/24/2016  Robert Mc Gonigle  uwm100 now has a hard coded 60 day refresh.
  **    08/09/2016  Robert Mc Gonigle  Revised delete code to handle 'unreleased'
  **                                   policies.
  **                                   AccuRev 2746. INC0309586, CCB #7434.	    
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

    --this is the date used by the SSIS package to load uwm100
    --i.e. loads data 60 days before the current date.
    DECLARE @SSISEnvDateLoadEnd DATE = DATEADD(dd, 1, GETDATE())
    DECLARE @SSISEnvDateLoadStart DATE = DATEADD(dd, -60, @SSISEnvDateLoadEnd)
    DECLARE @DeleteCount int
    DECLARE @DeleteString VARCHAR(100)
    DECLARE @UnDeleteString VARCHAR(100)
    DECLARE @InsertString VARCHAR(100)
    DECLARE @UpdateString VARCHAR(100)          

	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm100_merge_output'))  
      DROP TABLE ##temp_uwm100_merge_output
    
    CREATE TABLE ##temp_uwm100_merge_output (
      MergeAction           VARCHAR (10)   NULL,
      accdat date NULL,
      acctim varchar(20) NULL,
      acno1 varchar(28) NULL,
      acno2 varchar(28) NULL,
      acno3 varchar(28) NULL,
      addr1 varchar(140) NULL,
      addr2 varchar(140) NULL,
      addr3 varchar(140) NULL,
      addr4 varchar(80) NULL,
      agent varchar(28) NULL,
      agtref varchar(52) NULL,
      anam1 varchar(200) NULL,
      anam2 varchar(200) NULL,
      apprat bit NULL,
      apptax bit NULL,
      bckdat date NULL,
      bckid varchar(8) NULL,
      billco varchar(4) NULL,
      bptr01 int NULL,
      bptr02 int NULL,
      bptr03 int NULL,
      bptr04 int NULL,
      bptr05 int NULL,
      bptr06 int NULL,
      bptr07 int NULL,
      bptr08 int NULL,
      bptr09 int NULL,
      branch varchar(8) NULL,
      bs_cd varchar(4) NULL,
      cedces varchar(64) NULL,
      cedco varchar(28) NULL,
      cedpol varchar(64) NULL,
      cedsi numeric(17,2) NULL,
      cerbor varchar(4) NULL,
      cert_p bit NULL,
      cn_dat date NULL,
      cn_no int NULL,
      cn_typ varchar(4) NULL,
      cntry varchar(8) NULL,
      co_per numeric(17,2) NULL,
      coco_t numeric(17,2) NULL,
      cofa_t numeric(17,2) NULL,
      coins bit NULL,
      com1_g numeric(17,2) NULL,
      com1_t numeric(17,2) NULL,
      com2_t numeric(17,2) NULL,
      com3_g numeric(17,2) NULL,
      com3_t numeric(17,2) NULL,
      com4_g numeric(17,2) NULL,
      com4_t numeric(17,2) NULL,
      comdat date NULL,
      coqs_t numeric(17,2) NULL,
      cost_t numeric(17,2) NULL,
      coty_t numeric(17,2) NULL,
      cr_1 varchar(4) NULL,
      cr_2 varchar(4) NULL,
      cr_3 varchar(4) NULL,
      curate numeric(22,7) NULL,
      curbil varchar(12) NULL,
      dateu date NULL,
      dept varchar(4) NULL,
      dir_ri bit NULL,
      dl1_p numeric(17,2) NULL,
      dl1cod varchar(8) NULL,
      dl1sch bit NULL,
      dl2_p numeric(17,2) NULL,
      dl2cod varchar(8) NULL,
      dl2red bit NULL,
      dl2sch bit NULL,
      dl3_p numeric(17,2) NULL,
      dl3cod varchar(8) NULL,
      dl3red bit NULL,
      dl3sch bit NULL,
      docno1 varchar(28) NULL,
      docno2 varchar(28) NULL,
      docno3 varchar(28) NULL,
      dreg_p bit NULL,
      drn_p bit NULL,
      drnoae bit NULL,
      eap_p numeric(17,2) NULL,
      endcnt int NULL,
      enddat date NULL,
      endno varchar(32) NULL,
      enform varchar(4) NULL,
      entdat date NULL,
      enttim varchar(32) NULL,
      expdat date NULL,
      extdis numeric(17,2) NULL,
      extid bit NULL,
      finint varchar(28) NULL,
      fname varchar(140) NULL,
      fptr01 int NULL,
      fptr02 int NULL,
      fptr03 int NULL,
      fptr04 int NULL,
      fptr05 int NULL,
      fptr06 int NULL,
      fptr07 int NULL,
      fptr08 int NULL,
      fptr09 int NULL,
      fstdat date NULL,
      gap_p numeric(17,2) NULL,
      gstae bit NULL,
      gstrat numeric(17,2) NULL,
      insddr bit NULL,
      insref varchar(28) NULL,
      instot numeric(15,0) NULL,
      issdat date NULL,
      jktref varchar(56) NULL,
      langug varchar(4) NULL,
      li_cer bit NULL,
      li_dr bit NULL,
      li_ri bit NULL,
      li_sch bit NULL,
      mainfrdat date NULL,
      maint int NULL,
      maintodat date NULL,
      masterno varchar(60) NULL,
      milpol numeric(15,0) NULL,
      name1 varchar(200) NULL,
      name2 varchar(200) NULL,
      name3 varchar(200) NULL,
      ncdae bit NULL,
      ncdper numeric(17,2) NULL,
      no_cer int NULL,
      no_dr int NULL,
      no_ri int NULL,
      no_sch int NULL,
      nom int NULL,
      nr_pol bit NULL,
      ntitle varchar(60) NULL,
      occupn varchar(132) NULL,
      opnpol varchar(64) NULL,
      pdco_t numeric(17,2) NULL,
      pdfa_t numeric(17,2) NULL,
      pdqs_t numeric(17,2) NULL,
      pdst_t numeric(17,2) NULL,
      pdty_t numeric(17,2) NULL,
      pfee numeric(17,2) NULL,
      planno varchar(8) NULL,
      pmcd varchar(12) NULL,
      pmhead varchar(4) NULL,
      polae bit NULL,
      policy varchar(64) NULL,
      polsta varchar(8) NULL,
      poltyp varchar(16) NULL,
      postcd varchar(32) NULL,
      ppexp date NULL,
      prem_g numeric(17,2) NULL,
      prem_t numeric(17,2) NULL,
      previn varchar(28) NULL,
      prog varchar(24) NULL,
      promot varchar(48) NULL,
      prvpol varchar(64) NULL,
      pstp numeric(17,2) NULL,
      ptax numeric(17,2) NULL,
      quot_no varchar(56) NULL,
      receit varchar(28) NULL,
      recip varchar(4) NULL,
      reduc1 bit NULL,
      reduc2 bit NULL,
      reduc3 bit NULL,
      reldat date NULL,
      releas bit NULL,
      reltim varchar(32) NULL,
      rencnt int NULL,
      rendat date NULL,
      renno varchar(32) NULL,
      renpol varchar(64) NULL,
      retdat date NULL,
      rfee_t numeric(17,2) NULL,
      ri_p bit NULL,
      RIIN_P numeric(18,3) NULL,
      rilate bit NULL,
      rstp_t numeric(17,2) NULL,
      rt_er bit NULL,
      rtax_t numeric(17,2) NULL,
      scform varchar(4) NULL,
      sch_p bit NULL,
      schcod varchar(16) NULL,
      sg_cod varchar(8) NULL,
      short bit NULL,
      sico_p numeric(17,2) NULL,
      sifa_p numeric(17,2) NULL,
      sigr_p numeric(17,2) NULL,
      siqs_p numeric(17,2) NULL,
      sist_p numeric(17,2) NULL,
      sity_p numeric(17,2) NULL,
      styp20 varchar(320) NULL,
      subdat date NULL,
      sval20 varchar(320) NULL,
      syid varchar(8) NULL,
      terdat date NULL,
      testfrdat date NULL,
      testtodat date NULL,
      timeu varchar(32) NULL,
      [top] varchar(8) NULL,
      tranty varchar(4) NULL,
      trndat date NULL,
      trty11 varchar(4) NULL,
      trty12 varchar(4) NULL,
      trty13 varchar(4) NULL,
      undyr varchar(16) NULL,
      usrid varchar(24) NULL,
      usridr varchar(24) NULL,
      usridt varchar(32) NULL,
      usridu varchar(24) NULL,
      valid int NULL,
      wonum [varchar](68) NULL
    )

	  -- Create a global (##) temporary table to hold uwt002 records we'll delete from uwm100
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwt002_deletes'))  
      DROP TABLE ##temp_uwt002_deletes
    CREATE TABLE ##temp_uwt002_deletes (
      policy varchar(32) NULL,
      rencnt int NULL,
      endcnt int NULL,
      progd VARCHAR(6) NULL
      )
    BEGIN TRY
  
      BEGIN TRANSACTION 

        --
        --  query to get the keys of the records to be deleted into a temporary table
        --
        --if we can join on all the date/times, then we should delete the uwm100 record.
        --Otherwise, the delete record refers to an old version of the uwm100 which we don't have.
        INSERT INTO ##temp_uwt002_deletes
        SELECT REPLACE(del.policy, ' ', ''), del.rencnt, del.endcnt--, del.deldat, del.deltim
        , del.progd--, del.entdat, del.enttim, del.usridr, del.reldat, del.reltim, del.trndat
        --, u100.entdat, u100.enttim, u100.reldat, u100.reltim, u100.trndat
        --, CASE WHEN u100.policy IS NOT NULL THEN 'DELETE THIS UWM100 RECORD' ELSE 'DO NOT DELETE THIS UWM100 RECORD' END AS ToBeDeleted
        FROM aw_stg.premium_hongkong.uwt002_Latest del
        LEFT JOIN aw_src.premium_hongkong.uwm100 u100
        ON REPLACE(del.policy, ' ', '') = u100.policy
        AND del.rencnt = u100.rencnt
        AND del.endcnt = u100.endcnt
        AND del.entdat = u100.entdat
        AND del.enttim = u100.enttim
        AND ISNULL(del.reldat, '') = ISNULL(u100.reldat, '')
        AND del.reltim = u100.reltim
        --AND del.trndat = u100.trndat -- should we join on this? No.
        WHERE u100.policy IS NOT NULL
        ORDER BY del.deldat DESC, del.deltim DESC
        --ORDER BY del.policy, del.rencnt, del.endcnt

        /**
        --progd in uwt002
        UWO098 - Delete Unreleased Policy Tran.
        UWO099 - Delete Released Policy Tran.
        UWO097 - Undo Policy Release - essentially an un-delete
        UWO004 - Policy Status Update
        UWB027 - Batch Lapse Selected Policies
        **/

        --Unrelease aw_src uwm100 records - these records may not neccessarily be deleted
        UPDATE u100
        SET end_datetime = NULL, deleted_flag = 0
        , reldat = NULL, reltim = '', modify_datetime = @vdt_process_start_datetime
        --SELECT u100.policy, u100.rencnt, u100.endcnt, u100.end_datetime, u100.deleted_flag
        FROM aw_src.premium_hongkong.uwm100 u100
        JOIN ##temp_uwt002_deletes del
        ON u100.policy = del.policy
        AND u100.rencnt = del.rencnt
        AND u100.endcnt = del.endcnt
        WHERE 1 = 1
        AND del.progd = 'UWO097' -- an undelete
        
        SELECT @UnDeleteString = 'Rows undeleted: ' + CAST(@@ROWCOUNT AS VARCHAR) + ', '
        
        --With the undeletes made, we should populate our temporary table again,
        --as the release date/times will have been reset for these records
        TRUNCATE TABLE ##temp_uwt002_deletes
        
        INSERT INTO ##temp_uwt002_deletes
        SELECT REPLACE(del.policy, ' ', ''), del.rencnt, del.endcnt--, del.deldat, del.deltim
        , del.progd--, del.entdat, del.enttim, del.usridr, del.reldat, del.reltim, del.trndat
        FROM aw_stg.premium_hongkong.uwt002_Latest del
        LEFT JOIN aw_src.premium_hongkong.uwm100 u100
        ON REPLACE(del.policy, ' ', '') = u100.policy
        AND del.rencnt = u100.rencnt
        AND del.endcnt = u100.endcnt
        AND del.entdat = u100.entdat
        AND del.enttim = u100.enttim
        AND ISNULL(del.reldat, '') = ISNULL(u100.reldat, '')
        AND del.reltim = u100.reltim
        WHERE u100.policy IS NOT NULL
        ORDER BY del.deldat DESC, del.deltim DESC
        
        --Mark aw_src uwm100 records as deleted
        UPDATE u100
        SET end_datetime = @vdt_process_start_datetime, deleted_flag = 1, modify_datetime = @vdt_process_start_datetime
        --SELECT u100.policy, u100.rencnt, u100.endcnt, u100.end_datetime, u100.deleted_flag
        FROM aw_src.premium_hongkong.uwm100 u100
        JOIN ##temp_uwt002_deletes del
        ON u100.policy = del.policy
        AND u100.rencnt = del.rencnt
        AND u100.endcnt = del.endcnt
        WHERE ISNULL(u100.deleted_flag, 0) != 1 -- only records that are not already deleted
        AND del.progd != 'UWO097' -- an undelete

        SELECT @DeleteString = 'Rows marked as deleted: ' + CAST(@@ROWCOUNT AS VARCHAR) + ', '
	
        --Some records are system generated renewals. They get generated with the same policy
        --number as the current version of the policy record, and then, when they are released,
        --they are assigned a new policy number manually.
        --We want to mark the system generated renewals (in aw_src) that have been replaced by a new policy
        -- record (which will be in our aw_stg version of the table), for deletion.
        UPDATE src
        SET end_datetime = @vdt_process_start_datetime, deleted_flag = 1
        FROM aw_src.premium_hongkong.uwm100 src
        JOIN aw_stg.premium_hongkong.uwm100_latest stg
        ON src.policy = stg.prvpol
        AND src.endcnt = stg.endcnt
        AND src.rencnt = stg.rencnt
        WHERE 1 = 1
        AND src.releas = 0 -- moved from unreleased to released
        --AND stg.releas = 1  -- the new version of the policy is not always marked as released...
        AND ISNULL(src.deleted_flag, 0) != 1

        SELECT @DeleteCount = @DeleteCount + @@ROWCOUNT
        
        --
        --  the merge of aw_stg uwm100 into aw_src uwm100
        --
			   MERGE aw_src.premium_hongkong.uwm100 target
            USING 
            ( SELECT accdat, acctim, acno1, acno2, acno3, addr1, addr2, addr3, addr4, agent, agtref, anam1, anam2, apprat
            , apptax, bckdat, bckid, billco, bptr01, bptr02, bptr03, bptr04, bptr05, bptr06, bptr07, bptr08, bptr09, branch
            , bs_cd, cedces, cedco, cedpol, cedsi, cerbor, cert_p, cn_dat, cn_no, cn_typ, cntry, co_per, coco_t, cofa_t
            , coins, com1_g, com1_t, com2_t, com3_g, com3_t, com4_g, com4_t, comdat, coqs_t, cost_t, coty_t, cr_1, cr_2
            , cr_3, curate, curbil, dateu, dept, dir_ri, dl1_p, dl1cod, dl1sch, dl2_p, dl2cod, dl2red, dl2sch, dl3_p
            , dl3cod, dl3red, dl3sch, docno1, docno2, docno3, dreg_p, drn_p, drnoae, eap_p, endcnt, enddat, endno, enform
            , entdat, enttim, expdat, extdis, extid, finint, fname, fptr01, fptr02, fptr03, fptr04, fptr05, fptr06, fptr07
            , fptr08, fptr09, fstdat, gap_p, gstae, gstrat, insddr, insref, instot, issdat, jktref, langug, li_cer, li_dr
            , li_ri, li_sch, mainfrdat, maint, maintodat, masterno, milpol, name1, name2, name3, ncdae, ncdper, no_cer, no_dr
            , no_ri, no_sch, nom, nr_pol, ntitle, occupn, opnpol, pdco_t, pdfa_t, pdqs_t, pdst_t, pdty_t, pfee, planno, pmcd
            , pmhead, polae, REPLACE(policy, ' ', '') AS policy, polsta, poltyp, postcd, ppexp, prem_g, prem_t, previn, prog, promot, prvpol, pstp, ptax
            , quot_no, receit, recip, reduc1, reduc2, reduc3, reldat, releas, reltim, rencnt, rendat, renno, renpol, retdat
            , rfee_t, ri_p, RIIN_P, rilate, rstp_t, rt_er, rtax_t, scform, sch_p, schcod, sg_cod, short, sico_p, sifa_p
            , sigr_p, siqs_p, sist_p, sity_p, styp20, subdat, sval20, syid, terdat, testfrdat, testtodat, timeu, [top]
            , tranty, trndat, trty11, trty12, trty13, undyr, usrid, usridr, usridt, usridu, valid, wonum
              FROM aw_stg.premium_hongkong.uwm100_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt)
            WHEN NOT MATCHED 
              THEN INSERT ( accdat, acctim, acno1, acno2, acno3, addr1, addr2, addr3, addr4, agent, agtref, anam1, anam2, apprat
              , apptax, bckdat, bckid, billco, bptr01, bptr02, bptr03, bptr04, bptr05, bptr06, bptr07, bptr08, bptr09, branch
              , bs_cd, cedces, cedco, cedpol, cedsi, cerbor, cert_p, cn_dat, cn_no, cn_typ, cntry, co_per, coco_t, cofa_t
              , coins, com1_g, com1_t, com2_t, com3_g, com3_t, com4_g, com4_t, comdat, coqs_t, cost_t, coty_t, cr_1, cr_2
              , cr_3, curate, curbil, dateu, dept, dir_ri, dl1_p, dl1cod, dl1sch, dl2_p, dl2cod, dl2red, dl2sch, dl3_p
              , dl3cod, dl3red, dl3sch, docno1, docno2, docno3, dreg_p, drn_p, drnoae, eap_p, endcnt, enddat, endno, enform
              , entdat, enttim, expdat, extdis, extid, finint, fname, fptr01, fptr02, fptr03, fptr04, fptr05, fptr06, fptr07
              , fptr08, fptr09, fstdat, gap_p, gstae, gstrat, insddr, insref, instot, issdat, jktref, langug, li_cer, li_dr
              , li_ri, li_sch, mainfrdat, maint, maintodat, masterno, milpol, name1, name2, name3, ncdae, ncdper, no_cer, no_dr
              , no_ri, no_sch, nom, nr_pol, ntitle, occupn, opnpol, pdco_t, pdfa_t, pdqs_t, pdst_t, pdty_t, pfee, planno, pmcd
              , pmhead, polae, policy, polsta, poltyp, postcd, ppexp, prem_g, prem_t, previn, prog, promot, prvpol, pstp, ptax
              , quot_no, receit, recip, reduc1, reduc2, reduc3, reldat, releas, reltim, rencnt, rendat, renno, renpol, retdat
              , rfee_t, ri_p, RIIN_P, rilate, rstp_t, rt_er, rtax_t, scform, sch_p, schcod, sg_cod, short, sico_p, sifa_p
              , sigr_p, siqs_p, sist_p, sity_p, styp20, subdat, sval20, syid, terdat, testfrdat, testtodat, timeu, [top]
              , tranty, trndat, trty11, trty12, trty13, undyr, usrid, usridr, usridt, usridu, valid, wonum
			        )
             VALUES ( src.accdat, src.acctim, src.acno1, src.acno2, src.acno3, src.addr1, src.addr2, src.addr3, src.addr4
             , src.agent, src.agtref, src.anam1, src.anam2, src.apprat, src.apptax, src.bckdat, src.bckid, src.billco, src.bptr01
             , src.bptr02, src.bptr03, src.bptr04, src.bptr05, src.bptr06, src.bptr07, src.bptr08, src.bptr09, src.branch, src.bs_cd
             , src.cedces, src.cedco, src.cedpol, src.cedsi, src.cerbor, src.cert_p, src.cn_dat, src.cn_no, src.cn_typ, src.cntry
             , src.co_per, src.coco_t, src.cofa_t, src.coins, src.com1_g, src.com1_t, src.com2_t, src.com3_g, src.com3_t, src.com4_g
             , src.com4_t, src.comdat, src.coqs_t, src.cost_t, src.coty_t, src.cr_1, src.cr_2, src.cr_3, src.curate, src.curbil
             , src.dateu, src.dept, src.dir_ri, src.dl1_p, src.dl1cod, src.dl1sch, src.dl2_p, src.dl2cod, src.dl2red, src.dl2sch
             , src.dl3_p, src.dl3cod, src.dl3red, src.dl3sch, src.docno1, src.docno2, src.docno3, src.dreg_p, src.drn_p, src.drnoae
             , src.eap_p, src.endcnt, src.enddat, src.endno, src.enform, src.entdat, src.enttim, src.expdat, src.extdis, src.extid
             , src.finint, src.fname, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr05, src.fptr06, src.fptr07, src.fptr08
             , src.fptr09, src.fstdat, src.gap_p, src.gstae, src.gstrat, src.insddr, src.insref, src.instot, src.issdat, src.jktref
             , src.langug, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.mainfrdat, src.maint, src.maintodat, src.masterno
             , src.milpol, src.name1, src.name2, src.name3, src.ncdae, src.ncdper, src.no_cer, src.no_dr, src.no_ri, src.no_sch
             , src.nom, src.nr_pol, src.ntitle, src.occupn, src.opnpol, src.pdco_t, src.pdfa_t, src.pdqs_t, src.pdst_t, src.pdty_t
             , src.pfee, src.planno, src.pmcd, src.pmhead, src.polae, src.policy, src.polsta, src.poltyp, src.postcd, src.ppexp
             , src.prem_g, src.prem_t, src.previn, src.prog, src.promot, src.prvpol, src.pstp, src.ptax, src.quot_no, src.receit
             , src.recip, src.reduc1, src.reduc2, src.reduc3, src.reldat, src.releas, src.reltim, src.rencnt, src.rendat, src.renno
             , src.renpol, src.retdat, src.rfee_t, src.ri_p, src.RIIN_P, src.rilate, src.rstp_t, src.rt_er, src.rtax_t, src.scform
             , src.sch_p, src.schcod, src.sg_cod, src.short, src.sico_p, src.sifa_p, src.sigr_p, src.siqs_p, src.sist_p, src.sity_p
             , src.styp20, src.subdat, src.sval20, src.syid, src.terdat, src.testfrdat, src.testtodat, src.timeu, src.[top]
             , src.tranty, src.trndat, src.trty11, src.trty12, src.trty13, src.undyr, src.usrid, src.usridr, src.usridt, src.usridu
             , src.valid, src.wonum
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.accdat = src.accdat,
                target.acctim = src.acctim,
                target.acno1 = src.acno1,
                target.acno2 = src.acno2,
                target.acno3 = src.acno3,
                target.addr1 = src.addr1,
                target.addr2 = src.addr2,
                target.addr3 = src.addr3,
                target.addr4 = src.addr4,
                target.agent = src.agent,
                target.agtref = src.agtref,
                target.anam1 = src.anam1,
                target.anam2 = src.anam2,
                target.apprat = src.apprat,
                target.apptax = src.apptax,
                target.bckdat = src.bckdat,
                target.bckid = src.bckid,
                target.billco = src.billco,
                target.bptr01 = src.bptr01,
                target.bptr02 = src.bptr02,
                target.bptr03 = src.bptr03,
                target.bptr04 = src.bptr04,
                target.bptr05 = src.bptr05,
                target.bptr06 = src.bptr06,
                target.bptr07 = src.bptr07,
                target.bptr08 = src.bptr08,
                target.bptr09 = src.bptr09,
                target.branch = src.branch,
                target.bs_cd = src.bs_cd,
                target.cedces = src.cedces,
                target.cedco = src.cedco,
                target.cedpol = src.cedpol,
                target.cedsi = src.cedsi,
                target.cerbor = src.cerbor,
                target.cert_p = src.cert_p,
                target.cn_dat = src.cn_dat,
                target.cn_no = src.cn_no,
                target.cn_typ = src.cn_typ,
                target.cntry = src.cntry,
                target.co_per = src.co_per,
                target.coco_t = src.coco_t,
                target.cofa_t = src.cofa_t,
                target.coins = src.coins,
                target.com1_g = src.com1_g,
                target.com1_t = src.com1_t,
                target.com2_t = src.com2_t,
                target.com3_g = src.com3_g,
                target.com3_t = src.com3_t,
                target.com4_g = src.com4_g,
                target.com4_t = src.com4_t,
                target.comdat = src.comdat,
                target.coqs_t = src.coqs_t,
                target.cost_t = src.cost_t,
                target.coty_t = src.coty_t,
                target.cr_1 = src.cr_1,
                target.cr_2 = src.cr_2,
                target.cr_3 = src.cr_3,
                target.curate = src.curate,
                target.curbil = src.curbil,
                target.dateu = src.dateu,
                target.dept = src.dept,
                target.dir_ri = src.dir_ri,
                target.dl1_p = src.dl1_p,
                target.dl1cod = src.dl1cod,
                target.dl1sch = src.dl1sch,
                target.dl2_p = src.dl2_p,
                target.dl2cod = src.dl2cod,
                target.dl2red = src.dl2red,
                target.dl2sch = src.dl2sch,
                target.dl3_p = src.dl3_p,
                target.dl3cod = src.dl3cod,
                target.dl3red = src.dl3red,
                target.dl3sch = src.dl3sch,
                target.docno1 = src.docno1,
                target.docno2 = src.docno2,
                target.docno3 = src.docno3,
                target.dreg_p = src.dreg_p,
                target.drn_p = src.drn_p,
                target.drnoae = src.drnoae,
                target.eap_p = src.eap_p,
                target.endcnt = src.endcnt,
                target.enddat = src.enddat,
                target.endno = src.endno,
                target.enform = src.enform,
                target.entdat = src.entdat,
                target.enttim = src.enttim,
                target.expdat = src.expdat,
                target.extdis = src.extdis,
                target.extid = src.extid,
                target.finint = src.finint,
                target.fname = src.fname,
                target.fptr01 = src.fptr01,
                target.fptr02 = src.fptr02,
                target.fptr03 = src.fptr03,
                target.fptr04 = src.fptr04,
                target.fptr05 = src.fptr05,
                target.fptr06 = src.fptr06,
                target.fptr07 = src.fptr07,
                target.fptr08 = src.fptr08,
                target.fptr09 = src.fptr09,
                target.fstdat = src.fstdat,
                target.gap_p = src.gap_p,
                target.gstae = src.gstae,
                target.gstrat = src.gstrat,
                target.insddr = src.insddr,
                target.insref = src.insref,
                target.instot = src.instot,
                target.issdat = src.issdat,
                target.jktref = src.jktref,
                target.langug = src.langug,
                target.li_cer = src.li_cer,
                target.li_dr = src.li_dr,
                target.li_ri = src.li_ri,
                target.li_sch = src.li_sch,
                target.mainfrdat = src.mainfrdat,
                target.maint = src.maint,
                target.maintodat = src.maintodat,
                target.masterno = src.masterno,
                target.milpol = src.milpol,
                target.name1 = src.name1,
                target.name2 = src.name2,
                target.name3 = src.name3,
                target.ncdae = src.ncdae,
                target.ncdper = src.ncdper,
                target.no_cer = src.no_cer,
                target.no_dr = src.no_dr,
                target.no_ri = src.no_ri,
                target.no_sch = src.no_sch,
                target.nom = src.nom,
                target.nr_pol = src.nr_pol,
                target.ntitle = src.ntitle,
                target.occupn = src.occupn,
                target.opnpol = src.opnpol,
                target.pdco_t = src.pdco_t,
                target.pdfa_t = src.pdfa_t,
                target.pdqs_t = src.pdqs_t,
                target.pdst_t = src.pdst_t,
                target.pdty_t = src.pdty_t,
                target.pfee = src.pfee,
                target.planno = src.planno,
                target.pmcd = src.pmcd,
                target.pmhead = src.pmhead,
                target.polae = src.polae,
                target.policy = src.policy,
                target.polsta = src.polsta,
                target.poltyp = src.poltyp,
                target.postcd = src.postcd,
                target.ppexp = src.ppexp,
                target.prem_g = src.prem_g,
                target.prem_t = src.prem_t,
                target.previn = src.previn,
                target.prog = src.prog,
                target.promot = src.promot,
                target.prvpol = src.prvpol,
                target.pstp = src.pstp,
                target.ptax = src.ptax,
                target.quot_no = src.quot_no,
                target.receit = src.receit,
                target.recip = src.recip,
                target.reduc1 = src.reduc1,
                target.reduc2 = src.reduc2,
                target.reduc3 = src.reduc3,
                target.reldat = src.reldat,
                target.releas = src.releas,
                target.reltim = src.reltim,
                target.rencnt = src.rencnt,
                target.rendat = src.rendat,
                target.renno = src.renno,
                target.renpol = src.renpol,
                target.retdat = src.retdat,
                target.rfee_t = src.rfee_t,
                target.ri_p = src.ri_p,
                target.RIIN_P = src.RIIN_P,
                target.rilate = src.rilate,
                target.rstp_t = src.rstp_t,
                target.rt_er = src.rt_er,
                target.rtax_t = src.rtax_t,
                target.scform = src.scform,
                target.sch_p = src.sch_p,
                target.schcod = src.schcod,
                target.sg_cod = src.sg_cod,
                target.short = src.short,
                target.sico_p = src.sico_p,
                target.sifa_p = src.sifa_p,
                target.sigr_p = src.sigr_p,
                target.siqs_p = src.siqs_p,
                target.sist_p = src.sist_p,
                target.sity_p = src.sity_p,
                target.styp20 = src.styp20,
                target.subdat = src.subdat,
                target.sval20 = src.sval20,
                target.syid = src.syid,
                target.terdat = src.terdat,
                target.testfrdat = src.testfrdat,
                target.testtodat = src.testtodat,
                target.timeu = src.timeu,
                target.[top] = src.[top],
                target.tranty = src.tranty,
                target.trndat = src.trndat,
                target.trty11 = src.trty11,
                target.trty12 = src.trty12,
                target.trty13 = src.trty13,
                target.undyr = src.undyr,
                target.usrid = src.usrid,
                target.usridr = src.usridr,
                target.usridt = src.usridt,
                target.usridu = src.usridu,
                target.valid = src.valid,
                target.wonum = src.wonum,
                target.end_datetime = NULL,  -- ensure updated records get undeleted!
                target.deleted_flag = 0

            WHEN NOT MATCHED BY SOURCE AND target.trndat BETWEEN @SSISEnvDateLoadStart AND @SSISEnvDateLoadEnd AND target.reldat IS NULL
              THEN UPDATE SET end_datetime = @vdt_process_start_datetime, deleted_flag = 1
	      
            OUTPUT $Action Action_Out, src.accdat, src.acctim, src.acno1, src.acno2, src.acno3, src.addr1, src.addr2, src.addr3, src.addr4
            , src.agent, src.agtref, src.anam1, src.anam2, src.apprat, src.apptax, src.bckdat, src.bckid, src.billco, src.bptr01, src.bptr02
            , src.bptr03, src.bptr04, src.bptr05, src.bptr06, src.bptr07, src.bptr08, src.bptr09, src.branch, src.bs_cd, src.cedces
            , src.cedco, src.cedpol, src.cedsi, src.cerbor, src.cert_p, src.cn_dat, src.cn_no, src.cn_typ, src.cntry, src.co_per
            , src.coco_t, src.cofa_t, src.coins, src.com1_g, src.com1_t, src.com2_t, src.com3_g, src.com3_t, src.com4_g, src.com4_t
            , src.comdat, src.coqs_t, src.cost_t, src.coty_t, src.cr_1, src.cr_2, src.cr_3, src.curate, src.curbil, src.dateu, src.dept
            , src.dir_ri, src.dl1_p, src.dl1cod, src.dl1sch, src.dl2_p, src.dl2cod, src.dl2red, src.dl2sch, src.dl3_p, src.dl3cod
            , src.dl3red, src.dl3sch, src.docno1, src.docno2, src.docno3, src.dreg_p, src.drn_p, src.drnoae, src.eap_p, src.endcnt
            , src.enddat, src.endno, src.enform, src.entdat, src.enttim, src.expdat, src.extdis, src.extid, src.finint, src.fname
            , src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr05, src.fptr06, src.fptr07, src.fptr08, src.fptr09, src.fstdat
            , src.gap_p, src.gstae, src.gstrat, src.insddr, src.insref, src.instot, src.issdat, src.jktref, src.langug, src.li_cer
            , src.li_dr, src.li_ri, src.li_sch, src.mainfrdat, src.maint, src.maintodat, src.masterno, src.milpol, src.name1, src.name2
            , src.name3, src.ncdae, src.ncdper, src.no_cer, src.no_dr, src.no_ri, src.no_sch, src.nom, src.nr_pol, src.ntitle, src.occupn
            , src.opnpol, src.pdco_t, src.pdfa_t, src.pdqs_t, src.pdst_t, src.pdty_t, src.pfee, src.planno, src.pmcd, src.pmhead
            , src.polae, src.policy, src.polsta, src.poltyp, src.postcd, src.ppexp, src.prem_g, src.prem_t, src.previn, src.prog
            , src.promot, src.prvpol, src.pstp, src.ptax, src.quot_no, src.receit, src.recip, src.reduc1, src.reduc2, src.reduc3
            , src.reldat, src.releas, src.reltim, src.rencnt, src.rendat, src.renno, src.renpol, src.retdat, src.rfee_t, src.ri_p
            , src.RIIN_P, src.rilate, src.rstp_t, src.rt_er, src.rtax_t, src.scform, src.sch_p, src.schcod, src.sg_cod, src.short
            , src.sico_p, src.sifa_p, src.sigr_p, src.siqs_p, src.sist_p, src.sity_p, src.styp20, src.subdat, src.sval20, src.syid
            , src.terdat, src.testfrdat, src.testtodat, src.timeu, src.[top], src.tranty, src.trndat, src.trty11, src.trty12
            , src.trty13, src.undyr, src.usrid, src.usridr, src.usridt, src.usridu, src.valid, src.wonum
            INTO ##temp_uwm100_merge_output;         
 
        /*Gather info for etl_controller*/

        SELECT @DeleteString = 'Rows marked as deleted: ' + CAST(@DeleteCount AS VARCHAR) + ', '
        
        SELECT @InsertString = 'Rows inserted: ' +  CAST(COUNT(*) AS VARCHAR) + ', '
        FROM ##temp_uwm100_merge_output WHERE MergeAction = 'INSERT'
        
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm100_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm100_merge_output
        
        DECLARE @etlControllerComment VARCHAR(255)
        SET @etlControllerComment = 'Merged data between ' + CAST(@SSISEnvDateLoadStart AS varchar) + ' and '
        + CAST(@SSISEnvDateLoadEnd AS varchar)
        + '. ' + @DeleteString + @InsertString + @UpdateString       
        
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
            @pn_error_number = @vn_error, @ps_comment = @etlControllerComment,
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
                      


