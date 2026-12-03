-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm100


--exec aw_Src.premium_singapore.usp_load_uwm100

CREATE PROCEDURE premium_singapore.usp_load_uwm100

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm100
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  01/12/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
  **    30/05/2016  Robert Mc Gonigle  Added SCD2 type housekeeping fields
  **                                   to allow us to handle deletions.
  **                                   AccuRev 2332. INC0288538, CCB #6962.	
  **    24/08/2016  Robert Mc Gonigle  Revised delete code to handle 'unreleased'
  **                                   policies.
  **                                   AccuRev 2746. INC0309586, CCB #7434.	  
  **    24/11/2017  Robert Mc Gonigle  Adding clean up code.
  **                                   AccuRev 4275. SD-20614, CCB #: 9516.
  **    16/09/2020  Punna Reddy        Add 3 new columns to AW_SRC.premium_singapore.uwm100 l0ad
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

    -- This is a 60 day limit on auto renewals - these are entered by the system and we want
    -- to remove them is they are older than 60 days.
    DECLARE @SSISEnvDateLoadEnd DATE = DATEADD(dd, 1, GETDATE())
    DECLARE @SSISEnvDateLoadStart DATE = DATEADD(dd, -60, @SSISEnvDateLoadEnd)
    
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
      acc_hand varchar(20) NULL,
      accdat date NULL,
      acctim varchar(10) NULL,
      acno1 varchar(14) NULL,
      acno2 varchar(14) NULL,
      acno3 varchar(14) NULL,
      addr1 varchar(71) NULL,
      addr2 varchar(70) NULL,
      addr3 varchar(70) NULL,
      addr4 varchar(41) NULL,
      agent varchar(14) NULL,
      agsi1 numeric(17,2) NULL,
      agsi2 numeric(17,2) NULL,
      agtref varchar(40) NULL,
      ahname varchar(100) NULL,
      anam1 varchar(100) NULL,
      anam2 varchar(100) NULL,
      apptax bit NULL,
      bckdat date NULL,
      bckid varchar(4) NULL,
      bensts varchar(2) NULL,
      billco varchar(2) NULL,
      billmd varchar(2) NULL,
      birth date NULL,
      biz_lock bit NULL,
      bizcust varchar(40) NULL,
      bizcustold numeric(15,0) NULL,
      bizren bit NULL,
      bptr01 bigint NULL,
      bptr02 bigint NULL,
      bptr03 bigint NULL,
      bptr04 bigint NULL,
      bptr05 bigint NULL,
      bptr06 bigint NULL,
      bptr07 bigint NULL,
      bptr08 bigint NULL,
      branch varchar(4) NULL,
      bs_cd varchar(2) NULL,
      busdiv varchar(8) NULL,
      ccbank varchar(16) NULL,
      ccexdt varchar(8) NULL,
      cchdnm varchar(100) NULL,
      ccicno varchar(30) NULL,
      ccinsts varchar(10) NULL,
      ccno varchar(32) NULL,
      ccsfx varchar(8) NULL,
      cctype varchar(2) NULL,
      cedces varchar(36) NULL,
      cedco varchar(14) NULL,
      cedpol varchar(36) NULL,
      cedsi numeric(17,2) NULL,
      cerbor varchar(2) NULL,
      cert_p bit NULL,
      cheque varchar(20) NULL,
      clcode varchar(14) NULL,
      clname varchar(100) NULL,
      clname2 varchar(100) NULL,
      clname3 varchar(100) NULL,
      cn_dat date NULL,
      cn_no int NULL,
      cn_no2 varchar(40) NULL,
      cn_typ varchar(2) NULL,
      cntry varchar(4) NULL,
      cntryt varchar(4) NULL,
      co_per numeric(17,2) NULL,
      coco_t numeric(17,2) NULL,
      cofa_t numeric(17,2) NULL,
      coins bit NULL,
      collec bit NULL,
      com1_g numeric(17,2) NULL,
      com1_t numeric(17,2) NULL,
      com2_c varchar(8) NULL,
      com2_t numeric(17,2) NULL,
      com3_g numeric(17,2) NULL,
      com3_t numeric(17,2) NULL,
      com4_g numeric(17,2) NULL,
      com4_t numeric(17,2) NULL,
      comdat date NULL,
      comi_t numeric(17,2) NULL,
      como_t numeric(17,2) NULL,
      consnt bit NULL,
      contel varchar(32) NULL,
      coqs_t numeric(17,2) NULL,
      cost_t numeric(17,2) NULL,
      coty_t numeric(17,2) NULL,
      cr_1 varchar(2) NULL,
      cr_2 varchar(2) NULL,
      cr_3 varchar(2) NULL,
      curate numeric(22,7) NULL,
      curbil varchar(6) NULL,
      dept varchar(2) NULL,
      desdat date NULL,
      dir_ri bit NULL,
      discp numeric(18,3) NULL,
      dl1_p numeric(17,2) NULL,
      dl1cod varchar(4) NULL,
      dl1sch bit NULL,
      dl2_p numeric(17,2) NULL,
      dl2cod varchar(4) NULL,
      dl2red bit NULL,
      dl2sch bit NULL,
      dl3_p numeric(17,2) NULL,
      dl3cod varchar(4) NULL,
      dl3red bit NULL,
      dl3sch bit NULL,
      docno1 varchar(14) NULL,
      docno2 varchar(14) NULL,
      docno3 varchar(14) NULL,
      dreg_p bit NULL,
      drn_p bit NULL,
      drnoae bit NULL,
      email varchar(80) NULL,
      endcnt int NULL,
      enddat date NULL,
      endno varchar(16) NULL,
      enform varchar(2) NULL,
      entdat date NULL,
      enttim varchar(16) NULL,
      expdat date NULL,
      extdis numeric(17,2) NULL,
      extid bit NULL,
      fiform varchar(2) NULL,
      finint varchar(14) NULL,
      finno varchar(40) NULL,
      fintref varchar(40) NULL,
      fname varchar(70) NULL,
      fptr01 bigint NULL,
      fptr02 bigint NULL,
      fptr03 bigint NULL,
      fptr04 bigint NULL,
      fptr05 bigint NULL,
      fptr06 bigint NULL,
      fptr07 bigint NULL,
      fptr08 bigint NULL,
      fstdat date NULL,
      gap_p numeric(17,2) NULL,
      gender varchar(6) NULL,
      grpper numeric(17,2) NULL,
      grppol bit NULL,
      grsind varchar(2) NULL,
      gstae bit NULL,
      gstrae bit NULL,
      gstrat numeric(17,2) NULL,
      icno varchar(40) NULL,
      indem bit NULL,
      insddr bit NULL,
      insref varchar(14) NULL,
      instot numeric(15,0) NULL,
      issdat date NULL,
      jktref varchar(28) NULL,
      langug varchar(2) NULL,
      li_cer bit NULL,
      li_dr bit NULL,
      li_ri bit NULL,
      li_sch bit NULL,
      maint numeric(17,2) NULL,
      maintold int NULL,
      marsts varchar(7) NULL,
      memotxt varchar(213) NULL,
      mobile varchar(32) NULL,
      mrpdat date NULL,
      mrpdwl varchar(2) NULL,
      mrpsta varchar(4) NULL,
      mrpupd date NULL,
      mthcan int NULL,
      name1 varchar(100) NULL,
      name2 varchar(100) NULL,
      name3 varchar(100) NULL,
      namedet varchar(7378) NULL,
      ncdae bit NULL,
      ncdper numeric(17,2) NULL,
      ncdyrs int NULL,
      no_cer int NULL,
      no_dr int NULL,
      no_ri int NULL,
      no_sch int NULL,
      no_tax int NULL,
      nr_pol bit NULL,
      ntitle varchar(30) NULL,
      occupn varchar(353) NULL,
      occupn1 varchar(3755) NULL,
      opnpol varchar(36) NULL,
      pdco_t numeric(17,2) NULL,
      pdfa_t numeric(17,2) NULL,
      pdqs_t numeric(17,2) NULL,
      pdst_t numeric(17,2) NULL,
      pdty_t numeric(17,2) NULL,
      pfee numeric(17,2) NULL,
      phone varchar(32) NULL,
      piform varchar(2) NULL,
      planno varchar(4) NULL,
      pmcd varchar(6) NULL,
      pmhead varchar(2) NULL,
      polae bit NULL,
      policy varchar(32) NULL,
      polsta varchar(4) NULL,
      poltyp varchar(8) NULL,
      postcd varchar(30) NULL,
      ppexp date NULL,
      prem_g numeric(17,2) NULL,
      prem_t numeric(17,2) NULL,
      premrefd bit NULL,
      previn varchar(14) NULL,
      prog varchar(12) NULL,
      promot varchar(24) NULL,
      prtcnt varchar(2) NULL,
      prtcnt2 varchar(2) NULL,
      prvpol varchar(32) NULL,
      pscheme varchar(6) NULL,
      pstp numeric(17,2) NULL,
      ptax numeric(17,2) NULL,
      quotno varchar(40) NULL,
      rag varchar(2) NULL,
      receit varchar(14) NULL,
      recip varchar(2) NULL,
      reduc1 bit NULL,
      reduc2 bit NULL,
      reduc3 bit NULL,
      reldat date NULL,
      releas bit NULL,
      reltim varchar(16) NULL,
      rencnt int NULL,
      rendat date NULL,
      renno varchar(16) NULL,
      renpol varchar(32) NULL,
      rensrc varchar(2) NULL,
      retdat date NULL,
      rfee_t numeric(17,2) NULL,
      ri_p bit NULL,
      RIIN_P numeric(21,6) NULL,
      rilate bit NULL,
      rstp_t numeric(17,2) NULL,
      rt_er bit NULL,
      rtax_t numeric(17,2) NULL,
      sales varchar(40) NULL,
      scform varchar(2) NULL,
      sch_p bit NULL,
      schcod varchar(8) NULL,
      schda numeric(17,2) NULL,
      schdp numeric(17,2) NULL,
      sg_cod varchar(4) NULL,
      sg_grp varchar(4) NULL,
      short bit NULL,
      sico_p numeric(17,2) NULL,
      sifa_p numeric(17,2) NULL,
      sigr_p numeric(17,2) NULL,
      siqs_p numeric(17,2) NULL,
      sist_p numeric(17,2) NULL,
      sity_p numeric(17,2) NULL,
      source varchar(16) NULL,
      spcbus varchar(2) NULL,
      srcren varchar(2) NULL,
      steam varchar(40) NULL,
      styp20 varchar(160) NULL,
      subdat date NULL,
      sval20 varchar(160) NULL,
      syid varchar(4) NULL,
      tax_p bit NULL,
      terdat date NULL,
      test_p int NULL,
      tranty varchar(2) NULL,
      trndat date NULL,
      trty11 varchar(2) NULL,
      trty12 varchar(2) NULL,
      trty13 varchar(2) NULL,
      tundyr varchar(8) NULL,
      undyr varchar(8) NULL,
      user_id varchar(12) NULL,
      usrid varchar(12) NULL,
      usridr varchar(12) NULL,
      valid int NULL,
      wcert_p bit NULL,
	  uwriter VARCHAR(50) NULL,
	  referee VARCHAR(50) NULL,
	  referee2 VARCHAR(50) NULL,
	  acnohdl VARCHAR(14) NULL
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
        FROM aw_stg.premium_singapore.uwt002_Latest del
        LEFT JOIN aw_src.premium_singapore.uwm100 u100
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
        UWO100 - New Policy Entry
        UWO098 - Delete Unreleased Policy Tran.
        UWO099 - Delete Released Policy Tran.
        UWO097 - Undo Policy Release - essentially an un-delete
        UWO096 - Del Unrel Batch-Gen Renw. Tran.
        UWO004 - Policy Status Update
        UWB027 - Batch Lapse Selected Policies
        ACB037 - Bill GST Incr on O/S, New Prog
        UWO875 - Change Policy Type
        UWO096 - Delete Unreleased Batch-Gen Ren
        **/

        --Unrelease aw_src uwm100 records - these records may not neccessarily be deleted
        UPDATE u100
        SET end_datetime = NULL, deleted_flag = 0
        , reldat = NULL, reltim = '', modify_datetime = @vdt_process_start_datetime
        --SELECT u100.policy, u100.rencnt, u100.endcnt, u100.end_datetime, u100.deleted_flag
        FROM aw_src.premium_singapore.uwm100 u100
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
        FROM aw_stg.premium_singapore.uwt002_Latest del
        LEFT JOIN aw_src.premium_singapore.uwm100 u100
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
        FROM aw_src.premium_singapore.uwm100 u100
        JOIN ##temp_uwt002_deletes del
        ON u100.policy = del.policy
        AND u100.rencnt = del.rencnt
        AND u100.endcnt = del.endcnt
        WHERE ISNULL(u100.deleted_flag, 0) != 1 -- only records that are not already deleted
        AND del.progd != 'UWO097' -- an undelete

        SELECT @DeleteString = 'Rows marked as deleted: ' + CAST(@@ROWCOUNT AS VARCHAR) + ', '        
        --
        --  the merge of aw_stg uwm100 into aw_src uwm100
        --

			   MERGE aw_src.premium_singapore.uwm100 target
            USING 
            ( SELECT acc_hand, accdat, acctim, acno1, acno2, acno3, addr1, addr2, addr3, addr4, agent, agsi1, agsi2, agtref, ahname, anam1, anam2, apptax
            , bckdat, bckid, bensts, billco, billmd, birth, biz_lock, bizcust, bizcustold, bizren, bptr01, bptr02, bptr03, bptr04, bptr05, bptr06, bptr07
            , bptr08, branch, bs_cd, busdiv, ccbank, ccexdt, cchdnm, ccicno, ccinsts, ccno, ccsfx, cctype, cedces, cedco, cedpol, cedsi, cerbor, cert_p, cheque
            , clcode, clname, clname2, clname3, cn_dat, cn_no, cn_no2, cn_typ, cntry, cntryt, co_per, coco_t, cofa_t, coins, collec, com1_g, com1_t, com2_c, com2_t
            , com3_g, com3_t, com4_g, com4_t, comdat, comi_t, como_t, consnt, contel, coqs_t, cost_t, coty_t, cr_1, cr_2, cr_3, curate, curbil, dept
            , desdat, dir_ri, discp, dl1_p, dl1cod, dl1sch, dl2_p, dl2cod, dl2red, dl2sch, dl3_p, dl3cod, dl3red, dl3sch, docno1, docno2, docno3, dreg_p, drn_p
            , drnoae, email, endcnt, enddat, endno, enform, entdat, enttim, expdat, extdis, extid, fiform, finint, finno, fintref, fname, fptr01
            , fptr02, fptr03, fptr04, fptr05, fptr06, fptr07, fptr08, fstdat, gap_p, gender, grpper, grppol, grsind, gstae, gstrae, gstrat, icno, indem, insddr
            , insref, instot, issdat, jktref, langug, li_cer, li_dr, li_ri, li_sch, maint, maintold, marsts, memotxt, mobile
            , mrpdat, mrpdwl, mrpsta, mrpupd, mthcan, name1, name2, name3, namedet, ncdae, ncdper, ncdyrs, no_cer, no_dr, no_ri, no_sch, no_tax, nr_pol
            , ntitle, occupn, occupn1, opnpol, pdco_t, pdfa_t, pdqs_t, pdst_t, pdty_t, pfee, phone, piform, planno, pmcd, pmhead, polae, REPLACE(policy, ' ', '') AS policy, polsta
            , poltyp, postcd, ppexp, prem_g, prem_t, premrefd, previn, prog, promot, prtcnt, prtcnt2, prvpol, pscheme, pstp, ptax, quotno, rag, receit, recip
            , reduc1, reduc2, reduc3, reldat, releas, reltim, rencnt, rendat, renno, renpol, rensrc, retdat, rfee_t, ri_p, RIIN_P, rilate, rstp_t, rt_er, rtax_t
            , sales, scform, sch_p, schcod, schda, schdp, sg_cod, sg_grp, short, sico_p, sifa_p, sigr_p, siqs_p, sist_p, sity_p, source, spcbus, srcren
            , steam, styp20, subdat, sval20, syid, tax_p, terdat, test_p, tranty, trndat, trty11, trty12, trty13, tundyr, undyr, user_id, usrid, usridr, valid, wcert_p,uwriter,referee,referee2,acnohdl
              FROM aw_stg.premium_singapore.uwm100_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt)
            WHEN NOT MATCHED 
              THEN INSERT ( acc_hand, accdat, acctim, acno1, acno2, acno3, addr1, addr2, addr3, addr4, agent, agsi1, agsi2, agtref, ahname, anam1, anam2, apptax
              , bckdat, bckid, bensts, billco, billmd, birth, biz_lock, bizcust, bizcustold, bizren, bptr01, bptr02, bptr03, bptr04, bptr05, bptr06, bptr07
              , bptr08, branch, bs_cd, busdiv, ccbank, ccexdt, cchdnm, ccicno, ccinsts, ccno, ccsfx, cctype, cedces, cedco, cedpol, cedsi, cerbor, cert_p, cheque
              , clcode, clname, clname2, clname3, cn_dat, cn_no, cn_no2, cn_typ, cntry, cntryt, co_per, coco_t, cofa_t, coins, collec, com1_g, com1_t, com2_c, com2_t
              , com3_g, com3_t, com4_g, com4_t, comdat, comi_t, como_t, consnt, contel, coqs_t, cost_t, coty_t, cr_1, cr_2, cr_3, curate, curbil, dept
              , desdat, dir_ri, discp, dl1_p, dl1cod, dl1sch, dl2_p, dl2cod, dl2red, dl2sch, dl3_p, dl3cod, dl3red, dl3sch, docno1, docno2, docno3, dreg_p, drn_p
              , drnoae, email, endcnt, enddat, endno, enform, entdat, enttim, expdat, extdis, extid, fiform, finint, finno, fintref, fname, fptr01
              , fptr02, fptr03, fptr04, fptr05, fptr06, fptr07, fptr08, fstdat, gap_p, gender, grpper, grppol, grsind, gstae, gstrae, gstrat, icno, indem, insddr
              , insref, instot, issdat, jktref, langug, li_cer, li_dr, li_ri, li_sch, maint, maintold, marsts, memotxt, mobile
              , mrpdat, mrpdwl, mrpsta, mrpupd, mthcan, name1, name2, name3, namedet, ncdae, ncdper, ncdyrs, no_cer, no_dr, no_ri, no_sch, no_tax, nr_pol
              , ntitle, occupn, occupn1, opnpol, pdco_t, pdfa_t, pdqs_t, pdst_t, pdty_t, pfee, phone, piform, planno, pmcd, pmhead, polae, policy, polsta
              , poltyp, postcd, ppexp, prem_g, prem_t, premrefd, previn, prog, promot, prtcnt, prtcnt2, prvpol, pscheme, pstp, ptax, quotno, rag, receit, recip
              , reduc1, reduc2, reduc3, reldat, releas, reltim, rencnt, rendat, renno, renpol, rensrc, retdat, rfee_t, ri_p, RIIN_P, rilate, rstp_t, rt_er, rtax_t
              , sales, scform, sch_p, schcod, schda, schdp, sg_cod, sg_grp, short, sico_p, sifa_p, sigr_p, siqs_p, sist_p, sity_p, source, spcbus, srcren
              , steam, styp20, subdat, sval20, syid, tax_p, terdat, test_p, tranty, trndat, trty11, trty12, trty13, tundyr, undyr, user_id, usrid, usridr, valid, wcert_p,uwriter,referee,referee2,acnohdl
			        )
             VALUES ( src.acc_hand, src.accdat, src.acctim, src.acno1, src.acno2, src.acno3, src.addr1, src.addr2, src.addr3, src.addr4, src.agent, src.agsi1, src.agsi2
             , src.agtref, src.ahname, src.anam1, src.anam2, src.apptax, src.bckdat, src.bckid, src.bensts, src.billco, src.billmd, src.birth, src.biz_lock, src.bizcust
             , src.bizcustold, src.bizren, src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr05, src.bptr06, src.bptr07, src.bptr08, src.branch, src.bs_cd
             , src.busdiv, src.ccbank, src.ccexdt, src.cchdnm, src.ccicno, src.ccinsts, src.ccno, src.ccsfx, src.cctype, src.cedces, src.cedco, src.cedpol, src.cedsi
             , src.cerbor, src.cert_p, src.cheque, src.clcode, src.clname, src.clname2, src.clname3, src.cn_dat, src.cn_no, src.cn_no2, src.cn_typ, src.cntry, src.cntryt
             , src.co_per, src.coco_t, src.cofa_t, src.coins, src.collec, src.com1_g, src.com1_t, src.com2_c, src.com2_t, src.com3_g, src.com3_t, src.com4_g, src.com4_t
             , src.comdat, src.comi_t, src.como_t, src.consnt, src.contel, src.coqs_t, src.cost_t, src.coty_t, src.cr_1, src.cr_2, src.cr_3, src.curate, src.curbil
             , src.dept, src.desdat, src.dir_ri, src.discp, src.dl1_p, src.dl1cod, src.dl1sch, src.dl2_p, src.dl2cod, src.dl2red, src.dl2sch, src.dl3_p, src.dl3cod
             , src.dl3red, src.dl3sch, src.docno1, src.docno2, src.docno3, src.dreg_p, src.drn_p, src.drnoae, src.email, src.endcnt, src.enddat, src.endno, src.enform
             , src.entdat, src.enttim, src.expdat, src.extdis, src.extid, src.fiform, src.finint, src.finno, src.fintref, src.fname, src.fptr01, src.fptr02, src.fptr03
             , src.fptr04, src.fptr05, src.fptr06, src.fptr07, src.fptr08, src.fstdat, src.gap_p, src.gender, src.grpper, src.grppol, src.grsind, src.gstae, src.gstrae
             , src.gstrat, src.icno, src.indem, src.insddr, src.insref, src.instot, src.issdat, src.jktref, src.langug, src.li_cer, src.li_dr, src.li_ri, src.li_sch
             , src.maint, src.maintold, src.marsts, src.memotxt, src.mobile, src.mrpdat, src.mrpdwl, src.mrpsta, src.mrpupd, src.mthcan, src.name1, src.name2, src.name3
             , src.namedet, src.ncdae, src.ncdper, src.ncdyrs, src.no_cer, src.no_dr, src.no_ri, src.no_sch, src.no_tax, src.nr_pol, src.ntitle, src.occupn, src.occupn1
             , src.opnpol, src.pdco_t, src.pdfa_t, src.pdqs_t, src.pdst_t, src.pdty_t, src.pfee, src.phone, src.piform, src.planno, src.pmcd, src.pmhead, src.polae
             , src.policy, src.polsta, src.poltyp, src.postcd, src.ppexp, src.prem_g, src.prem_t, src.premrefd, src.previn, src.prog, src.promot, src.prtcnt, src.prtcnt2
             , src.prvpol, src.pscheme, src.pstp, src.ptax, src.quotno, src.rag, src.receit, src.recip, src.reduc1, src.reduc2, src.reduc3, src.reldat, src.releas
             , src.reltim, src.rencnt, src.rendat, src.renno, src.renpol, src.rensrc, src.retdat, src.rfee_t, src.ri_p, src.RIIN_P, src.rilate, src.rstp_t, src.rt_er
             , src.rtax_t, src.sales, src.scform, src.sch_p, src.schcod, src.schda, src.schdp, src.sg_cod, src.sg_grp, src.short, src.sico_p, src.sifa_p, src.sigr_p
             , src.siqs_p, src.sist_p, src.sity_p, src.source, src.spcbus, src.srcren, src.steam, src.styp20, src.subdat, src.sval20, src.syid, src.tax_p, src.terdat
             , src.test_p, src.tranty, src.trndat, src.trty11, src.trty12, src.trty13, src.tundyr, src.undyr, src.user_id, src.usrid, src.usridr, src.valid, src.wcert_p,src.uwriter,src.referee,src.referee2,src.acnohdl
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.acc_hand = src.acc_hand,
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
                target.agsi1 = src.agsi1,
                target.agsi2 = src.agsi2,
                target.agtref = src.agtref,
                target.ahname = src.ahname,
                target.anam1 = src.anam1,
                target.anam2 = src.anam2,
                target.apptax = src.apptax,
                target.bckdat = src.bckdat,
                target.bckid = src.bckid,
                target.bensts = src.bensts,
                target.billco = src.billco,
                target.billmd = src.billmd,
                target.birth = src.birth,
                target.biz_lock = src.biz_lock,
                target.bizcust = src.bizcust,
                target.bizcustold = src.bizcustold,
                target.bizren = src.bizren,
                target.bptr01 = src.bptr01,
                target.bptr02 = src.bptr02,
                target.bptr03 = src.bptr03,
                target.bptr04 = src.bptr04,
                target.bptr05 = src.bptr05,
                target.bptr06 = src.bptr06,
                target.bptr07 = src.bptr07,
                target.bptr08 = src.bptr08,
                target.branch = src.branch,
                target.bs_cd = src.bs_cd,
                target.busdiv = src.busdiv,
                target.ccbank = src.ccbank,
                target.ccexdt = src.ccexdt,
                target.cchdnm = src.cchdnm,
                target.ccicno = src.ccicno,
                target.ccinsts = src.ccinsts,
                target.ccno = src.ccno,
                target.ccsfx = src.ccsfx,
                target.cctype = src.cctype,
                target.cedces = src.cedces,
                target.cedco = src.cedco,
                target.cedpol = src.cedpol,
                target.cedsi = src.cedsi,
                target.cerbor = src.cerbor,
                target.cert_p = src.cert_p,
                target.cheque = src.cheque,
                target.clcode = src.clcode,
                target.clname = src.clname,
                target.clname2 = src.clname2,
                target.clname3 = src.clname3,
                target.cn_dat = src.cn_dat,
                target.cn_no = src.cn_no,
                target.cn_no2 = src.cn_no2,
                target.cn_typ = src.cn_typ,
                target.cntry = src.cntry,
                target.cntryt = src.cntryt,
                target.co_per = src.co_per,
                target.coco_t = src.coco_t,
                target.cofa_t = src.cofa_t,
                target.coins = src.coins,
                target.collec = src.collec,
                target.com1_g = src.com1_g,
                target.com1_t = src.com1_t,
                target.com2_c = src.com2_c,
                target.com2_t = src.com2_t,
                target.com3_g = src.com3_g,
                target.com3_t = src.com3_t,
                target.com4_g = src.com4_g,
                target.com4_t = src.com4_t,
                target.comdat = src.comdat,
                target.comi_t = src.comi_t,
                target.como_t = src.como_t,
                target.consnt = src.consnt,
                target.contel = src.contel,
                target.coqs_t = src.coqs_t,
                target.cost_t = src.cost_t,
                target.coty_t = src.coty_t,
                target.cr_1 = src.cr_1,
                target.cr_2 = src.cr_2,
                target.cr_3 = src.cr_3,
                target.curate = src.curate,
                target.curbil = src.curbil,
                target.dept = src.dept,
                target.desdat = src.desdat,
                target.dir_ri = src.dir_ri,
                target.discp = src.discp,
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
                target.email = src.email,
                target.endcnt = src.endcnt,
                target.enddat = src.enddat,
                target.endno = src.endno,
                target.enform = src.enform,
                target.entdat = src.entdat,
                target.enttim = src.enttim,
                target.expdat = src.expdat,
                target.extdis = src.extdis,
                target.extid = src.extid,
                target.fiform = src.fiform,
                target.finint = src.finint,
                target.finno = src.finno,
                target.fintref = src.fintref,
                target.fname = src.fname,
                target.fptr01 = src.fptr01,
                target.fptr02 = src.fptr02,
                target.fptr03 = src.fptr03,
                target.fptr04 = src.fptr04,
                target.fptr05 = src.fptr05,
                target.fptr06 = src.fptr06,
                target.fptr07 = src.fptr07,
                target.fptr08 = src.fptr08,
                target.fstdat = src.fstdat,
                target.gap_p = src.gap_p,
                target.gender = src.gender,
                target.grpper = src.grpper,
                target.grppol = src.grppol,
                target.grsind = src.grsind,
                target.gstae = src.gstae,
                target.gstrae = src.gstrae,
                target.gstrat = src.gstrat,
                target.icno = src.icno,
                target.indem = src.indem,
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
                target.maint = src.maint,
                target.maintold = src.maintold,
                target.marsts = src.marsts,
                target.memotxt = src.memotxt,
                target.mobile = src.mobile,
                target.mrpdat = src.mrpdat,
                target.mrpdwl = src.mrpdwl,
                target.mrpsta = src.mrpsta,
                target.mrpupd = src.mrpupd,
                target.mthcan = src.mthcan,
                target.name1 = src.name1,
                target.name2 = src.name2,
                target.name3 = src.name3,
                target.namedet = src.namedet,
                target.ncdae = src.ncdae,
                target.ncdper = src.ncdper,
                target.ncdyrs = src.ncdyrs,
                target.no_cer = src.no_cer,
                target.no_dr = src.no_dr,
                target.no_ri = src.no_ri,
                target.no_sch = src.no_sch,
                target.no_tax = src.no_tax,
                target.nr_pol = src.nr_pol,
                target.ntitle = src.ntitle,
                target.occupn = src.occupn,
                target.occupn1 = src.occupn1,
                target.opnpol = src.opnpol,
                target.pdco_t = src.pdco_t,
                target.pdfa_t = src.pdfa_t,
                target.pdqs_t = src.pdqs_t,
                target.pdst_t = src.pdst_t,
                target.pdty_t = src.pdty_t,
                target.pfee = src.pfee,
                target.phone = src.phone,
                target.piform = src.piform,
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
                target.premrefd = src.premrefd,
                target.previn = src.previn,
                target.prog = src.prog,
                target.promot = src.promot,
                target.prtcnt = src.prtcnt,
                target.prtcnt2 = src.prtcnt2,
                target.prvpol = src.prvpol,
                target.pscheme = src.pscheme,
                target.pstp = src.pstp,
                target.ptax = src.ptax,
                target.quotno = src.quotno,
                target.rag = src.rag,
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
                target.rensrc = src.rensrc,
                target.retdat = src.retdat,
                target.rfee_t = src.rfee_t,
                target.ri_p = src.ri_p,
                target.RIIN_P = src.RIIN_P,
                target.rilate = src.rilate,
                target.rstp_t = src.rstp_t,
                target.rt_er = src.rt_er,
                target.rtax_t = src.rtax_t,
                target.sales = src.sales,
                target.scform = src.scform,
                target.sch_p = src.sch_p,
                target.schcod = src.schcod,
                target.schda = src.schda,
                target.schdp = src.schdp,
                target.sg_cod = src.sg_cod,
                target.sg_grp = src.sg_grp,
                target.short = src.short,
                target.sico_p = src.sico_p,
                target.sifa_p = src.sifa_p,
                target.sigr_p = src.sigr_p,
                target.siqs_p = src.siqs_p,
                target.sist_p = src.sist_p,
                target.sity_p = src.sity_p,
                target.source = src.source,
                target.spcbus = src.spcbus,
                target.srcren = src.srcren,
                target.steam = src.steam,
                target.styp20 = src.styp20,
                target.subdat = src.subdat,
                target.sval20 = src.sval20,
                target.syid = src.syid,
                target.tax_p = src.tax_p,
                target.terdat = src.terdat,
                target.test_p = src.test_p,
                target.tranty = src.tranty,
                target.trndat = src.trndat,
                target.trty11 = src.trty11,
                target.trty12 = src.trty12,
                target.trty13 = src.trty13,
                target.tundyr = src.tundyr,
                target.undyr = src.undyr,
                target.user_id = src.user_id,
                target.usrid = src.usrid,
                target.usridr = src.usridr,
                target.valid = src.valid,
                target.wcert_p = src.wcert_p,
				target.uwriter = src.uwriter,
				target.referee = src.referee,
				target.referee2 = src.referee2,
				target.acnohdl = src.acnohdl,
                target.modify_datetime = @vdt_process_start_datetime,
                target.end_datetime = NULL,  -- ensure updated records get undeleted!
                target.deleted_flag = 0

            WHEN NOT MATCHED BY SOURCE AND target.trndat BETWEEN @SSISEnvDateLoadStart AND @SSISEnvDateLoadEnd AND target.reldat IS NULL
              THEN UPDATE SET end_datetime = @vdt_process_start_datetime, deleted_flag = 1

            OUTPUT $Action Action_Out, src.acc_hand, src.accdat, src.acctim, src.acno1, src.acno2, src.acno3, src.addr1, src.addr2
			, src.addr3, src.addr4, src.agent, src.agsi1, src.agsi2, src.agtref, src.ahname, src.anam1, src.anam2, src.apptax, src.bckdat
			, src.bckid, src.bensts, src.billco, src.billmd, src.birth, src.biz_lock, src.bizcust, src.bizcustold, src.bizren, src.bptr01
			, src.bptr02, src.bptr03, src.bptr04, src.bptr05, src.bptr06, src.bptr07, src.bptr08, src.branch, src.bs_cd, src.busdiv, src.ccbank
			, src.ccexdt, src.cchdnm, src.ccicno, src.ccinsts, src.ccno, src.ccsfx, src.cctype, src.cedces, src.cedco, src.cedpol, src.cedsi
			, src.cerbor, src.cert_p, src.cheque, src.clcode, src.clname, src.clname2, src.clname3, src.cn_dat, src.cn_no, src.cn_no2, src.cn_typ
			, src.cntry, src.cntryt, src.co_per, src.coco_t, src.cofa_t, src.coins, src.collec, src.com1_g, src.com1_t, src.com2_c, src.com2_t
			, src.com3_g, src.com3_t, src.com4_g, src.com4_t, src.comdat, src.comi_t, src.como_t, src.consnt, src.contel, src.coqs_t, src.cost_t
			, src.coty_t, src.cr_1, src.cr_2, src.cr_3, src.curate, src.curbil, src.dept, src.desdat, src.dir_ri, src.discp, src.dl1_p
			, src.dl1cod, src.dl1sch, src.dl2_p, src.dl2cod, src.dl2red, src.dl2sch, src.dl3_p, src.dl3cod, src.dl3red, src.dl3sch, src.docno1, src.docno2
			, src.docno3, src.dreg_p, src.drn_p, src.drnoae, src.email, src.endcnt, src.enddat, src.endno, src.enform, src.entdat
			, src.enttim, src.expdat, src.extdis, src.extid, src.fiform, src.finint, src.finno, src.fintref, src.fname, src.fptr01, src.fptr02, src.fptr03
			, src.fptr04, src.fptr05, src.fptr06, src.fptr07, src.fptr08, src.fstdat, src.gap_p, src.gender, src.grpper, src.grppol, src.grsind, src.gstae
			, src.gstrae, src.gstrat, src.icno, src.indem, src.insddr, src.insref, src.instot, src.issdat, src.jktref, src.langug
			, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.maint, src.maintold, src.marsts, src.memotxt, src.mobile, src.mrpdat
			, src.mrpdwl, src.mrpsta, src.mrpupd, src.mthcan, src.name1, src.name2, src.name3, src.namedet, src.ncdae, src.ncdper, src.ncdyrs, src.no_cer
			, src.no_dr, src.no_ri, src.no_sch, src.no_tax, src.nr_pol, src.ntitle, src.occupn, src.occupn1, src.opnpol, src.pdco_t, src.pdfa_t, src.pdqs_t
			, src.pdst_t, src.pdty_t, src.pfee, src.phone, src.piform, src.planno, src.pmcd, src.pmhead, src.polae, src.policy, src.polsta, src.poltyp, src.postcd
			, src.ppexp, src.prem_g, src.prem_t, src.premrefd, src.previn, src.prog, src.promot, src.prtcnt, src.prtcnt2, src.prvpol, src.pscheme, src.pstp
			, src.ptax, src.quotno, src.rag, src.receit, src.recip, src.reduc1, src.reduc2, src.reduc3, src.reldat, src.releas, src.reltim, src.rencnt, src.rendat
			, src.renno, src.renpol, src.rensrc, src.retdat, src.rfee_t, src.ri_p, src.RIIN_P, src.rilate, src.rstp_t, src.rt_er, src.rtax_t, src.sales, src.scform
			, src.sch_p, src.schcod, src.schda, src.schdp, src.sg_cod, src.sg_grp, src.short, src.sico_p, src.sifa_p, src.sigr_p, src.siqs_p, src.sist_p, src.sity_p
			, src.source, src.spcbus, src.srcren, src.steam, src.styp20, src.subdat, src.sval20, src.syid, src.tax_p, src.terdat, src.test_p
			, src.tranty, src.trndat, src.trty11, src.trty12, src.trty13, src.tundyr, src.undyr, src.user_id, src.usrid, src.usridr, src.valid, src.wcert_p,src.uwriter,src.referee,src.referee2,src.acnohdl
            INTO ##temp_uwm100_merge_output;
    
       /*start clean up code block*/
       UPDATE aw_src.premium_singapore.uwm100 SET expdat='2005-03-15' WHERE policy='AATPSB0001010406' AND expdat='4005-04-15';
       UPDATE aw_src.premium_singapore.uwm100 SET expdat='2004-04-27' WHERE policy='ZPHRSB0089780400' AND expdat='2040-12-31';
       UPDATE aw_src.premium_singapore.uwm100 SET expdat='2004-04-30' WHERE policy='ZPHRSB0089620400' AND expdat='2040-12-31';
       /*end clean up code block*/

	   --This is to Undelete unreleased policies with in last 60 days E.G: APBDSB0000172009
			UPDATE U
		    SET u.deleted_flag = 0,U.modify_datetime = GETDATE()
			FROM AW_SRC.premium_singapore.uwm100 AS U
			WHERE  U.deleted_flag = 1     
			AND U.reldat IS NULL
			AND U.releas = 0     
			AND u.trndat BETWEEN   @SSISEnvDateLoadStart AND @SSISEnvDateLoadEnd
			AND u.expdat > GETDATE() - ( 365 * 2 )
			AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.uwt002 AS del
							WHERE U.policy = del.policy
							AND U.rencnt = del.rencnt
							AND U.endcnt = del.endcnt
 							)
			 AND EXISTS
			(
				SELECT 1
				FROM DM_DataStandard.premium.accumulation_products AS AP
				WHERE U.poltyp = AP.poltyp
					  AND AP.source_key = 5

			);

        /*Gather info for etl_controller*/

        SELECT @InsertString = 'Rows inserted: ' +  CAST(COUNT(*) AS VARCHAR) + ', '
        FROM ##temp_uwm100_merge_output WHERE MergeAction = 'INSERT'
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm100_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm100_merge_output
        DECLARE @etlControllerComment VARCHAR(255)
        SET @etlControllerComment = 'Merged data between ' + CAST(@SSISEnvDateLoadStart AS varchar) + ' and '
        + CAST(@SSISEnvDateLoadEnd AS varchar)
        + '. ' + @DeleteString + @UnDeleteString + @InsertString + @UpdateString       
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
                      
