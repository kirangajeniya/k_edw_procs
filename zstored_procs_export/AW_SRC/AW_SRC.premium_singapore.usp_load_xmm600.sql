-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm600


--exec aw_Src.premium_singapore.usp_load_xmm600

CREATE PROCEDURE premium_singapore.usp_load_xmm600

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm600
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
	**    SD-239599    					naic add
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
    abname varchar(40) NULL,
acccod varchar(4) NULL,
acno varchar(14) NULL,
addr1 varchar(138) NULL,
addr2 varchar(112) NULL,
addr3 varchar(134) NULL,
addr4 varchar(96) NULL,
addrto varchar(2) NULL,
agent varchar(14) NULL,
agtmon varchar(2) NULL,
agtreg varchar(20) NULL,
alevel int NULL,
anlyc1 varchar(10) NULL,
anlyc5 varchar(10) NULL,
athagt bit NULL,
autoap bit NULL,
bankab varchar(10) NULL,
bankac varchar(60) NULL,
bankbr varchar(12) NULL,
bankna varchar(100) NULL,
batch int NULL,
bckdat date NULL,
bckid varchar(4) NULL,
billac varchar(14) NULL,
birth date NULL,
cardno varchar(32) NULL,
ccack bit NULL,
chgpol bit NULL,
clicod varchar(4) NULL,
closed date NULL,
cntry varchar(4) NULL,
commnt varchar(218) NULL,
contel varchar(38) NULL,
crcon bit NULL,
crddte date NULL,
crdrat varchar(12) NULL,
crper numeric(15,0) NULL,
cshcrd varchar(2) NULL,
cshdat date NULL,
debtyn bit NULL,
debtyp varchar(2) NULL,
dnc bit NULL,
dnf bit NULL,
dns bit NULL,
dtyp20 varchar(80) NULL,
dval20 varchar(320) NULL,
dwlcg varchar(2) NULL,
dwlpv bit NULL,
email varchar(114) NULL,
entdat datetime NULL,
enttim varchar(16) NULL,
[exec] varchar(14) NULL,
fax varchar(34) NULL,
finno varchar(40) NULL,
fname varchar(70) NULL,
gender varchar(12) NULL,
gpage varchar(14) NULL,
gpstcs varchar(14) NULL,
gpstmt varchar(14) NULL,
gstreg varchar(30) NULL,
homebr varchar(4) NULL,
iblack varchar(2) NULL,
icno varchar(40) NULL,
insmon varchar(2) NULL,
langug varchar(2) NULL,
legal varchar(2) NULL,
ltamt numeric(26,0) NULL,
ltcurr varchar(6) NULL,
mobile varchar(46) NULL,
mrtsts varchar(16) NULL,
muldeb bit NULL,
nachg bit NULL,
name varchar(136) NULL,
name2 varchar(100) NULL,
name3 varchar(100) NULL,
notes1 varchar(114) NULL,
notes2 varchar(112) NULL,
ntitle varchar(30) NULL,
oldic varchar(30) NULL,
opened date NULL,
or1com numeric(18,3) NULL,
or1gn varchar(2) NULL,
or1mon varchar(2) NULL,
or1ref varchar(14) NULL,
or2com numeric(18,3) NULL,
or2gn varchar(2) NULL,
or2mon varchar(2) NULL,
or2ref varchar(14) NULL,
otbill bit NULL,
phone varchar(38) NULL,
portdl bit NULL,
postcd varchar(32) NULL,
prindr int NULL,
prtcc bit NULL,
pvfeq numeric(15,0) NULL,
ragdft varchar(8) NULL,
rcvdat date NULL,
rcvtim varchar(16) NULL,
reg varchar(2) NULL,
regagt varchar(2) NULL,
relate varchar(14) NULL,
renfrm varchar(4) NULL,
riplaced bit NULL,
schdef varchar(8) NULL,
schman bit NULL,
schper varchar(100) NULL,
sg_cod varchar(4) NULL,
sg_grp varchar(4) NULL,
SOAForm varchar(2) NULL,
stattp varchar(2) NULL,
styp20 varchar(160) NULL,
sval20 varchar(160) NULL,
tabno varchar(8) NULL,
telex varchar(34) NULL,
usrid varchar(14) NULL,
wcack bit NULL,
[emailrn1] [varchar] (60) NULL,
[emailrn2] [varchar] (60) NULL,
[emailrn3] [varchar] (60) NULL,
[rectyp] [varchar] (16)NULL,
[emailpd1] [varchar] (80) NULL,
[emailpd2] [varchar] (80) NULL,
[emailpd3] [varchar] (80) NULL,
[rnrectyp] [VARCHAR] (16) NULL,
[rep_id] [varchar](14) NULL,
[apac_portal_id] [varchar](40) NULL,
[street_number] [varchar](12) NULL,
[street_name] [varchar](60) NULL,
[property_name] [varchar](60) NULL,
[floor_unit_number] [varchar](40) NULL,
[city_area] [varchar](60) NULL,
[state_region] [varchar](40) NULL,
[country] [varchar](48) null,
[addr_usr] [varchar](16) NULL,
[addr_upd] [date] NULL,
[floor_num] [varchar](16) NULL,
[lstnam] [varchar](60) NULL,
[fstnam] [varchar](60) NULL,
[isorg] [varchar](2) NULL,
[naic] [varchar](6) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm600 target
            USING 
            ( SELECT abname, acccod, acno, addr1, addr2, addr3, addr4, addrto, agent, agtmon, agtreg, alevel, anlyc1, anlyc5, athagt, autoap, bankab, bankac, bankbr, bankna, batch, bckdat, bckid, billac, birth, cardno, ccack, chgpol, clicod, closed, cntry, commnt, contel, crcon, crddte, crdrat, crper, cshcrd, cshdat, debtyn, debtyp, dnc, dnf, dns, dtyp20, dval20, dwlcg, dwlpv, email, entdat, enttim, [exec], fax, finno, fname, gender, gpage, gpstcs, gpstmt, gstreg, homebr, iblack, icno, insmon, langug, legal, ltamt, ltcurr, mobile, mrtsts, muldeb, nachg, name, name2, name3, notes1, notes2, ntitle, oldic, opened, or1com, or1gn, or1mon, or1ref, or2com, or2gn, or2mon, or2ref, otbill, phone, portdl, postcd, prindr, prtcc, pvfeq, ragdft, rcvdat, rcvtim, reg, regagt, relate, renfrm, riplaced, schdef, schman, schper, sg_cod, sg_grp, SOAForm, stattp, styp20, sval20, tabno, telex, usrid, wcack,[emailrn1],[emailrn2],[emailrn3],[rectyp],[emailpd1],[emailpd2],[emailpd3],[rnrectyp],[rep_id],[apac_portal_id],[street_number] ,[street_name] ,[property_name],[floor_unit_number],[city_area],[state_region],[country],[addr_usr],[addr_upd],[floor_num],[lstnam],[fstnam],[isorg],[naic]
              FROM aw_stg.premium_singapore.xmm600_Latest
            ) src
            ON ( target.acno = src.acno)
            WHEN NOT MATCHED 
              THEN INSERT ( abname, acccod, acno, addr1, addr2, addr3, addr4, addrto, agent, agtmon, agtreg, alevel, anlyc1, anlyc5, athagt, autoap, bankab, bankac, bankbr, bankna, batch, bckdat, bckid, billac, birth, cardno, ccack, chgpol, clicod, closed, cntry, commnt, contel, crcon, crddte, crdrat, crper, cshcrd, cshdat, debtyn, debtyp, dnc, dnf, dns, dtyp20, dval20, dwlcg, dwlpv, email, entdat, enttim, [exec], fax, finno, fname, gender, gpage, gpstcs, gpstmt, gstreg, homebr, iblack, icno, insmon, langug, legal, ltamt, ltcurr, mobile, mrtsts, muldeb, nachg, name, name2, name3, notes1, notes2, ntitle, oldic, opened, or1com, or1gn, or1mon, or1ref, or2com, or2gn, or2mon, or2ref, otbill, phone, portdl, postcd, prindr, prtcc, pvfeq, ragdft, rcvdat, rcvtim, reg, regagt, relate, renfrm, riplaced, schdef, schman, schper, sg_cod, sg_grp, SOAForm, stattp, styp20, sval20, tabno, telex, usrid, wcack,emailrn1,emailrn2,emailrn3,rectyp,emailpd1,emailpd2,emailpd3,rnrectyp,rep_id,apac_portal_id,street_number ,street_name ,property_name,floor_unit_number,city_area,state_region,country,addr_usr,addr_upd,floor_num,lstnam,fstnam,isorg,naic
			        )
             VALUES ( src.abname, src.acccod, src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.addrto, src.agent, src.agtmon, src.agtreg, src.alevel, src.anlyc1, src.anlyc5, src.athagt, src.autoap, src.bankab, src.bankac, src.bankbr, src.bankna, src.batch, src.bckdat, src.bckid, src.billac, src.birth, src.cardno, src.ccack, src.chgpol, src.clicod, src.closed, src.cntry, src.commnt, src.contel, src.crcon, src.crddte, src.crdrat, src.crper, src.cshcrd, src.cshdat, src.debtyn, src.debtyp, src.dnc, src.dnf, src.dns, src.dtyp20, src.dval20, src.dwlcg, src.dwlpv, src.email, src.entdat, src.enttim, src.[exec], src.fax, src.finno, src.fname, src.gender, src.gpage, src.gpstcs, src.gpstmt, src.gstreg, src.homebr, src.iblack, src.icno, src.insmon, src.langug, src.legal, src.ltamt, src.ltcurr, src.mobile, src.mrtsts, src.muldeb, src.nachg, src.name, src.name2, src.name3, src.notes1, src.notes2, src.ntitle, src.oldic, src.opened, src.or1com, src.or1gn, src.or1mon, src.or1ref, src.or2com, src.or2gn, src.or2mon, src.or2ref, src.otbill, src.phone, src.portdl, src.postcd, src.prindr, src.prtcc, src.pvfeq, src.ragdft, src.rcvdat, src.rcvtim, src.reg, src.regagt, src.relate, src.renfrm, src.riplaced, src.schdef, src.schman, src.schper, src.sg_cod, src.sg_grp, src.SOAForm, src.stattp, src.styp20, src.sval20, src.tabno, src.telex, src.usrid, src.wcack,src.emailrn1,src.emailrn2,src.emailrn3,src.rectyp,src.emailpd1,src.emailpd2,src.emailpd3,src.rnrectyp,src.rep_id,src.apac_portal_id,src.street_number ,src.street_name ,src.property_name,src.floor_unit_number,src.city_area,src.state_region,src.country,src.addr_usr,src.addr_upd,src.floor_num,src.lstnam,src.fstnam,src.isorg,src.naic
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
target.addrto = src.addrto,
target.agent = src.agent,
target.agtmon = src.agtmon,
target.agtreg = src.agtreg,
target.alevel = src.alevel,
target.anlyc1 = src.anlyc1,
target.anlyc5 = src.anlyc5,
target.athagt = src.athagt,
target.autoap = src.autoap,
target.bankab = src.bankab,
target.bankac = src.bankac,
target.bankbr = src.bankbr,
target.bankna = src.bankna,
target.batch = src.batch,
target.bckdat = src.bckdat,
target.bckid = src.bckid,
target.billac = src.billac,
target.birth = src.birth,
target.cardno = src.cardno,
target.ccack = src.ccack,
target.chgpol = src.chgpol,
target.clicod = src.clicod,
target.closed = src.closed,
target.cntry = src.cntry,
target.commnt = src.commnt,
target.contel = src.contel,
target.crcon = src.crcon,
target.crddte = src.crddte,
target.crdrat = src.crdrat,
target.crper = src.crper,
target.cshcrd = src.cshcrd,
target.cshdat = src.cshdat,
target.debtyn = src.debtyn,
target.debtyp = src.debtyp,
target.dnc = src.dnc,
target.dnf = src.dnf,
target.dns = src.dns,
target.dtyp20 = src.dtyp20,
target.dval20 = src.dval20,
target.dwlcg = src.dwlcg,
target.dwlpv = src.dwlpv,
target.email = src.email,
target.entdat = src.entdat,
target.enttim = src.enttim,
target.[exec] = src.[exec],
target.fax = src.fax,
target.finno = src.finno,
target.fname = src.fname,
target.gender = src.gender,
target.gpage = src.gpage,
target.gpstcs = src.gpstcs,
target.gpstmt = src.gpstmt,
target.gstreg = src.gstreg,
target.homebr = src.homebr,
target.iblack = src.iblack,
target.icno = src.icno,
target.insmon = src.insmon,
target.langug = src.langug,
target.legal = src.legal,
target.ltamt = src.ltamt,
target.ltcurr = src.ltcurr,
target.mobile = src.mobile,
target.mrtsts = src.mrtsts,
target.muldeb = src.muldeb,
target.nachg = src.nachg,
target.name = src.name,
target.name2 = src.name2,
target.name3 = src.name3,
target.notes1 = src.notes1,
target.notes2 = src.notes2,
target.ntitle = src.ntitle,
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
target.portdl = src.portdl,
target.postcd = src.postcd,
target.prindr = src.prindr,
target.prtcc = src.prtcc,
target.pvfeq = src.pvfeq,
target.ragdft = src.ragdft,
target.rcvdat = src.rcvdat,
target.rcvtim = src.rcvtim,
target.reg = src.reg,
target.regagt = src.regagt,
target.relate = src.relate,
target.renfrm = src.renfrm,
target.riplaced = src.riplaced,
target.schdef = src.schdef,
target.schman = src.schman,
target.schper = src.schper,
target.sg_cod = src.sg_cod,
target.sg_grp = src.sg_grp,
target.SOAForm = src.SOAForm,
target.stattp = src.stattp,
target.styp20 = src.styp20,
target.sval20 = src.sval20,
target.tabno = src.tabno,
target.telex = src.telex,
target.usrid = src.usrid,
target.wcack = src.wcack,
target.emailrn1 = src.emailrn1,
target.emailrn2 = src.emailrn2,
target.emailrn3 = src.emailrn3,
target.rectyp =  src.rectyp,
target.emailpd1 = src.emailpd1,
target.emailpd2 = src.emailpd2,
target.emailpd3 = src.emailpd3,
target.rnrectyp = src.rnrectyp,
target.rep_id = src.rep_id,
target.apac_portal_id = src.apac_portal_id,
target.street_number = src.street_number,
target.street_name = src.street_name,
target.property_name = src.property_name,
target.floor_unit_number = src.floor_unit_number,
target.city_area = src.city_area,
target.state_region = src.state_region,
target.country = src.country,
target.addr_usr = src.addr_usr,
target.addr_upd = src.addr_upd,
target.floor_num = src.floor_num,
target.lstnam = src.lstnam,
target.fstnam = src.fstnam,
target.isorg = src.isorg,
target.naic = src.naic

            OUTPUT $Action Action_Out, src.abname, src.acccod, src.acno, src.addr1, src.addr2, src.addr3, src.addr4, src.addrto, src.agent, src.agtmon, src.agtreg, src.alevel, src.anlyc1, src.anlyc5, src.athagt, src.autoap, src.bankab, src.bankac, src.bankbr, src.bankna, src.batch, src.bckdat, src.bckid, src.billac, src.birth, src.cardno, src.ccack, src.chgpol, src.clicod, src.closed, src.cntry, src.commnt, src.contel, src.crcon, src.crddte, src.crdrat, src.crper, src.cshcrd, src.cshdat, src.debtyn, src.debtyp, src.dnc, src.dnf, src.dns, src.dtyp20, src.dval20, src.dwlcg, src.dwlpv, src.email, src.entdat, src.enttim, src.[exec], src.fax, src.finno, src.fname, src.gender, src.gpage, src.gpstcs, src.gpstmt, src.gstreg, src.homebr, src.iblack, src.icno, src.insmon, src.langug, src.legal, src.ltamt, src.ltcurr, src.mobile, src.mrtsts, src.muldeb, src.nachg, src.name, src.name2, src.name3, src.notes1, src.notes2, src.ntitle, src.oldic, src.opened, src.or1com, src.or1gn, src.or1mon, src.or1ref, src.or2com, src.or2gn, src.or2mon, src.or2ref, src.otbill, src.phone, src.portdl, src.postcd, src.prindr, src.prtcc, src.pvfeq, src.ragdft, src.rcvdat, src.rcvtim, src.reg, src.regagt, src.relate, src.renfrm, src.riplaced, src.schdef, src.schman, src.schper, src.sg_cod, src.sg_grp, src.SOAForm, src.stattp, src.styp20, src.sval20, src.tabno, src.telex, src.usrid, src.wcack,src.emailrn1,src.emailrn2,src.emailrn3,src.rectyp,src.emailpd1,src.emailpd2,src.emailpd3,src.rnrectyp,src.rep_id,src.apac_portal_id,src.street_number ,src.street_name ,src.property_name,src.floor_unit_number,src.city_area,src.state_region,src.country,src.addr_usr,src.addr_upd,src.floor_num,src.lstnam,src.fstnam,src.isorg,src.naic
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
                      
