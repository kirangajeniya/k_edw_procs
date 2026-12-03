-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_xmm600


--exec aw_Src.premium_hongkong.usp_load_xmm600

CREATE PROCEDURE premium_hongkong.usp_load_xmm600

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_xmm600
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm600_merge_output'))  
      DROP TABLE ##temp_xmm600_merge_output
    
    CREATE TABLE ##temp_xmm600_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    abname varchar(80) NULL,
acccod varchar(8) NULL,
acno varchar(28) NULL,
addr1 varchar(140) NULL,
addr2 varchar(140) NULL,
addr3 varchar(140) NULL,
addr4 varchar(80) NULL,
agent varchar(28) NULL,
agtmon varchar(4) NULL,
agtreg varchar(40) NULL,
agyref varchar(8) NULL,
alevel int NULL,
anlyc1 varchar(20) NULL,
anlyc5 varchar(20) NULL,
athagt bit NULL,
autoap bit NULL,
bckdat date NULL,
bckid varchar(8) NULL,
billac varchar(28) NULL,
cardno varchar(64) NULL,
chgpol bit NULL,
clicod varchar(8) NULL,
closed date NULL,
cntry varchar(8) NULL,
coflag bit NULL,
comtab numeric(15,0) NULL,
contel varchar(64) NULL,
crcon bit NULL,
credat date NULL,
cretim varchar(32) NULL,
crper numeric(15,0) NULL,
cshcrd varchar(4) NULL,
cshdat date NULL,
cusrid varchar(24) NULL,
debtyn bit NULL,
debtyp varchar(4) NULL,
dtyp20 varchar(160) NULL,
dval20 varchar(640) NULL,
email varchar(160) NULL,
entdat date NULL,
enttim varchar(32) NULL,
[exec] varchar(28) NULL,
fax varchar(68) NULL,
fname varchar(140) NULL,
gender varchar(4) NULL,
gpage varchar(28) NULL,
gpstcs varchar(28) NULL,
gpstmt varchar(28) NULL,
gstreg varchar(60) NULL,
hkexpdat date NULL,
hkfidat date NULL,
hkfiid varchar(24) NULL,
hkfistdat date NULL,
hkfitim varchar(32) NULL,
hkregdat date NULL,
hkregno varchar(40) NULL,
homebr varchar(8) NULL,
homphn varchar(64) NULL,
iblack varchar(4) NULL,
icno varchar(60) NULL,
insmon varchar(4) NULL,
langug varchar(4) NULL,
lasdat date NULL,
lastim varchar(32) NULL,
legal varchar(4) NULL,
ltamt numeric(15,0) NULL,
ltcurr varchar(12) NULL,
lusrid varchar(24) NULL,
mobi2 varchar(64) NULL,
muldeb bit NULL,
nachg bit NULL,
name varchar(200) NULL,
name2 varchar(200) NULL,
name3 varchar(200) NULL,
notes1 varchar(224) NULL,
notes2 varchar(224) NULL,
ntitle varchar(60) NULL,
ofcphn varchar(64) NULL,
oldic varchar(60) NULL,
opened date NULL,
or1com numeric(18,3) NULL,
or1gn varchar(4) NULL,
or1mon varchar(4) NULL,
or1ref varchar(28) NULL,
or2com numeric(18,3) NULL,
or2gn varchar(4) NULL,
or2mon varchar(4) NULL,
or2ref varchar(28) NULL,
otbill bit NULL,
phone varchar(64) NULL,
postcd varchar(32) NULL,
prindr int NULL,
Prtname varchar(200) NULL,
Prttitle varchar(60) NULL,
pvfeq numeric(15,0) NULL,
regagt varchar(4) NULL,
relate varchar(28) NULL,
Salutation varchar(200) NULL,
schdef varchar(16) NULL,
schman bit NULL,
schper varchar(200) NULL,
sg_cod varchar(8) NULL,
signsta varchar(8) NULL,
spcano varchar(24) NULL,
stattp varchar(4) NULL,
styp20 varchar(320) NULL,
sval20 varchar(320) NULL,
tabno varchar(16) NULL,
telex varchar(68) NULL,
usrid varchar(24) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.xmm600 target
            USING 
            ( SELECT abname, acccod, acno, addr1, addr2, addr3, addr4, agent, agtmon, agtreg, agyref, alevel, anlyc1, anlyc5
            , athagt, autoap, bckdat, bckid, billac, cardno, chgpol, clicod, closed, cntry, coflag, comtab, contel, crcon
            , credat, cretim, crper, cshcrd, cshdat, cusrid, debtyn, debtyp, dtyp20, dval20, email, entdat, enttim, [exec]
            , fax, fname, gender, gpage, gpstcs, gpstmt, gstreg, hkexpdat, hkfidat, hkfiid, hkfistdat, hkfitim, hkregdat
            , hkregno, homebr, homphn, iblack, icno, insmon, langug, lasdat, lastim, legal, ltamt, ltcurr, lusrid, mobi2
            , muldeb, nachg, name, name2, name3, notes1, notes2, ntitle, ofcphn, oldic, opened, or1com, or1gn, or1mon
            , or1ref, or2com, or2gn, or2mon, or2ref, otbill, phone, postcd, prindr, Prtname, Prttitle, pvfeq, regagt
            , relate, Salutation, schdef, schman, schper, sg_cod, signsta, spcano, stattp, styp20, sval20, tabno, telex, usrid
              FROM aw_stg.premium_hongkong.xmm600_Latest
            ) src
            ON ( target.acno = src.acno)
            WHEN NOT MATCHED 
              THEN INSERT ( abname, acccod, acno, addr1, addr2, addr3, addr4, agent, agtmon, agtreg, agyref, alevel
              , anlyc1, anlyc5, athagt, autoap, bckdat, bckid, billac, cardno, chgpol, clicod, closed, cntry, coflag
              , comtab, contel, crcon, credat, cretim, crper, cshcrd, cshdat, cusrid, debtyn, debtyp, dtyp20, dval20
              , email, entdat, enttim, [exec], fax, fname, gender, gpage, gpstcs, gpstmt, gstreg, hkexpdat, hkfidat
              , hkfiid, hkfistdat, hkfitim, hkregdat, hkregno, homebr, homphn, iblack, icno, insmon, langug, lasdat
              , lastim, legal, ltamt, ltcurr, lusrid, mobi2, muldeb, nachg, name, name2, name3, notes1, notes2, ntitle
              , ofcphn, oldic, opened, or1com, or1gn, or1mon, or1ref, or2com, or2gn, or2mon, or2ref, otbill, phone
              , postcd, prindr, Prtname, Prttitle, pvfeq, regagt, relate, Salutation, schdef, schman, schper, sg_cod
              , signsta, spcano, stattp, styp20, sval20, tabno, telex, usrid
			        )
             VALUES ( src.abname, src.acccod, src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.agent, src.agtmon
             , src.agtreg, src.agyref, src.alevel, src.anlyc1, src.anlyc5, src.athagt, src.autoap, src.bckdat, src.bckid
             , src.billac, src.cardno, src.chgpol, src.clicod, src.closed, src.cntry, src.coflag, src.comtab, src.contel
             , src.crcon, src.credat, src.cretim, src.crper, src.cshcrd, src.cshdat, src.cusrid, src.debtyn, src.debtyp
             , src.dtyp20, src.dval20, src.email, src.entdat, src.enttim, src.[exec], src.fax, src.fname, src.gender
             , src.gpage, src.gpstcs, src.gpstmt, src.gstreg, src.hkexpdat, src.hkfidat, src.hkfiid, src.hkfistdat
             , src.hkfitim, src.hkregdat, src.hkregno, src.homebr, src.homphn, src.iblack, src.icno, src.insmon
             , src.langug, src.lasdat, src.lastim, src.legal, src.ltamt, src.ltcurr, src.lusrid, src.mobi2, src.muldeb
             , src.nachg, src.name, src.name2, src.name3, src.notes1, src.notes2, src.ntitle, src.ofcphn, src.oldic
             , src.opened, src.or1com, src.or1gn, src.or1mon, src.or1ref, src.or2com, src.or2gn, src.or2mon, src.or2ref
             , src.otbill, src.phone, src.postcd, src.prindr, src.Prtname, src.Prttitle, src.pvfeq, src.regagt, src.relate
             , src.Salutation, src.schdef, src.schman, src.schper, src.sg_cod, src.signsta, src.spcano, src.stattp
             , src.styp20, src.sval20, src.tabno, src.telex, src.usrid
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.abname = src.abname,
target.acccod = src.acccod,
target.acno = src.acno,
target.addr1 = src.addr1,
target.addr2 = src.addr2,
target.addr3 = src.addr3,
target.addr4 = src.addr4,
target.agent = src.agent,
target.agtmon = src.agtmon,
target.agtreg = src.agtreg,
target.agyref = src.agyref,
target.alevel = src.alevel,
target.anlyc1 = src.anlyc1,
target.anlyc5 = src.anlyc5,
target.athagt = src.athagt,
target.autoap = src.autoap,
target.bckdat = src.bckdat,
target.bckid = src.bckid,
target.billac = src.billac,
target.cardno = src.cardno,
target.chgpol = src.chgpol,
target.clicod = src.clicod,
target.closed = src.closed,
target.cntry = src.cntry,
target.coflag = src.coflag,
target.comtab = src.comtab,
target.contel = src.contel,
target.crcon = src.crcon,
target.credat = src.credat,
target.cretim = src.cretim,
target.crper = src.crper,
target.cshcrd = src.cshcrd,
target.cshdat = src.cshdat,
target.cusrid = src.cusrid,
target.debtyn = src.debtyn,
target.debtyp = src.debtyp,
target.dtyp20 = src.dtyp20,
target.dval20 = src.dval20,
target.email = src.email,
target.entdat = src.entdat,
target.enttim = src.enttim,
target.[exec] = src.[exec],
target.fax = src.fax,
target.fname = src.fname,
target.gender = src.gender,
target.gpage = src.gpage,
target.gpstcs = src.gpstcs,
target.gpstmt = src.gpstmt,
target.gstreg = src.gstreg,
target.hkexpdat = src.hkexpdat,
target.hkfidat = src.hkfidat,
target.hkfiid = src.hkfiid,
target.hkfistdat = src.hkfistdat,
target.hkfitim = src.hkfitim,
target.hkregdat = src.hkregdat,
target.hkregno = src.hkregno,
target.homebr = src.homebr,
target.homphn = src.homphn,
target.iblack = src.iblack,
target.icno = src.icno,
target.insmon = src.insmon,
target.langug = src.langug,
target.lasdat = src.lasdat,
target.lastim = src.lastim,
target.legal = src.legal,
target.ltamt = src.ltamt,
target.ltcurr = src.ltcurr,
target.lusrid = src.lusrid,
target.mobi2 = src.mobi2,
target.muldeb = src.muldeb,
target.nachg = src.nachg,
target.name = src.name,
target.name2 = src.name2,
target.name3 = src.name3,
target.notes1 = src.notes1,
target.notes2 = src.notes2,
target.ntitle = src.ntitle,
target.ofcphn = src.ofcphn,
target.oldic = src.oldic,
target.opened = src.opened,
target.or1com = src.or1com,
target.or1gn = src.or1gn,
target.or1mon = src.or1mon,
target.or1ref = src.or1ref,
target.or2com = src.or2com,
target.or2gn = src.or2gn,
target.or2mon = src.or2mon,
target.or2ref = src.or2ref,
target.otbill = src.otbill,
target.phone = src.phone,
target.postcd = src.postcd,
target.prindr = src.prindr,
target.Prtname = src.Prtname,
target.Prttitle = src.Prttitle,
target.pvfeq = src.pvfeq,
target.regagt = src.regagt,
target.relate = src.relate,
target.Salutation = src.Salutation,
target.schdef = src.schdef,
target.schman = src.schman,
target.schper = src.schper,
target.sg_cod = src.sg_cod,
target.signsta = src.signsta,
target.spcano = src.spcano,
target.stattp = src.stattp,
target.styp20 = src.styp20,
target.sval20 = src.sval20,
target.tabno = src.tabno,
target.telex = src.telex,
target.usrid = src.usrid

            OUTPUT $Action Action_Out, src.abname, src.acccod, src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.agent
            , src.agtmon, src.agtreg, src.agyref, src.alevel, src.anlyc1, src.anlyc5, src.athagt, src.autoap, src.bckdat, src.bckid
            , src.billac, src.cardno, src.chgpol, src.clicod, src.closed, src.cntry, src.coflag, src.comtab, src.contel, src.crcon
            , src.credat, src.cretim, src.crper, src.cshcrd, src.cshdat, src.cusrid, src.debtyn, src.debtyp, src.dtyp20, src.dval20
            , src.email, src.entdat, src.enttim, src.[exec], src.fax, src.fname, src.gender, src.gpage, src.gpstcs, src.gpstmt
            , src.gstreg, src.hkexpdat, src.hkfidat, src.hkfiid, src.hkfistdat, src.hkfitim, src.hkregdat, src.hkregno, src.homebr
            , src.homphn, src.iblack, src.icno, src.insmon, src.langug, src.lasdat, src.lastim, src.legal, src.ltamt, src.ltcurr
            , src.lusrid, src.mobi2, src.muldeb, src.nachg, src.name, src.name2, src.name3, src.notes1, src.notes2, src.ntitle
            , src.ofcphn, src.oldic, src.opened, src.or1com, src.or1gn, src.or1mon, src.or1ref, src.or2com, src.or2gn, src.or2mon
            , src.or2ref, src.otbill, src.phone, src.postcd, src.prindr, src.Prtname, src.Prttitle, src.pvfeq, src.regagt, src.relate
            , src.Salutation, src.schdef, src.schman, src.schper, src.sg_cod, src.signsta, src.spcano, src.stattp, src.styp20
            , src.sval20, src.tabno, src.telex, src.usrid
            INTO ##temp_xmm600_merge_output;
 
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
                      
