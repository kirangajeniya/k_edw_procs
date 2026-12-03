-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_xmm031


--exec aw_Src.premium_hongkong.usp_load_xmm031

CREATE PROCEDURE premium_hongkong.usp_load_xmm031

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_xmm031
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm031_merge_output'))  
      DROP TABLE ##temp_xmm031_merge_output
    
    CREATE TABLE ##temp_xmm031_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    active bit NULL,
afc int NULL,
agecheck bit NULL,
agel int NULL,
atitle varchar(60) NULL,
autoex_rngen bit NULL,
autoex_rnprint bit NULL,
autoex_rper int NULL,
autoncb bit NULL,
bptr01 int NULL,
cdmon varchar(4) NULL,
cf_def bit NULL,
chpol bit NULL,
ciprep bit NULL,
claren bit NULL,
comm1 numeric(18,3) NULL,
comm2 numeric(18,3) NULL,
comm3 numeric(18,3) NULL,
comm4 numeric(18,3) NULL,
comm5 numeric(18,3) NULL,
conend varchar(4) NULL,
coslip bit NULL,
def_lf bit NULL,
def_tu bit NULL,
defbrbil varchar(28) NULL,
defbrsch varchar(16) NULL,
dept varchar(4) NULL,
driren bit NULL,
endyn bit NULL,
exptim numeric(15,0) NULL,
fcbath bit NULL,
finren bit NULL,
fp_ctchk bit NULL,
fptr01 int NULL,
gstrat numeric(17,2) NULL,
inaddp bit NULL,
insddr bit NULL,
insdef varchar(4) NULL,
insper bit NULL,
instal bit NULL,
intrvl numeric(15,0) NULL,
lang_d varchar(4) NULL,
li_cer bit NULL,
li_dr bit NULL,
li_ri bit NULL,
li_sch bit NULL,
limren bit NULL,
mainearn_p int NULL,
no_cer int NULL,
no_main int NULL,
no_ri int NULL,
no_sch int NULL,
no_test int NULL,
nr_dp int NULL,
occren bit NULL,
occupy varchar(24) NULL,
opnper varchar(4) NULL,
pagent bit NULL,
peapmp bit NULL,
phsno int NULL,
pip int NULL,
pmhead varchar(4) NULL,
pmp bit NULL,
pode_t varchar(140) NULL,
poiearn_p int NULL,
poldes varchar(140) NULL,
polfmt numeric(15,0) NULL,
polltx bit NULL,
polrsk bit NULL,
polsta varchar(8) NULL,
poltyp varchar(16) NULL,
ppet bit NULL,
prcanc bit NULL,
prclas bit NULL,
prexch bit NULL,
prexpdt bit NULL,
prordc bit NULL,
prorsc bit NULL,
prscri bit NULL,
ptsoft varchar(8) NULL,
pwappl bit NULL,
rdatyn bit NULL,
renabl bit NULL,
renper bit NULL,
renyn bit NULL,
rip2_d numeric(21,6) NULL,
rskltx bit NULL,
rsksct varchar(4) NULL,
scfo_d varchar(4) NULL,
shortd bit NULL,
signby varchar(120) NULL,
spec_d bit NULL,
stdren bit NULL,
supagt bit NULL,
supblok bit NULL,
supced bit NULL,
supnam bit NULL,
supsi bit NULL,
testearn_p int NULL,
trtychk bit NULL,
tsirgp bit NULL,
valid int NULL,
vessgp bit NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.xmm031 target
            USING 
            ( SELECT active, afc, agecheck, agel, atitle, autoex_rngen, autoex_rnprint, autoex_rper, autoncb, bptr01, cdmon, cf_def, chpol, ciprep, claren, comm1, comm2, comm3, comm4, comm5, conend, coslip, def_lf, def_tu, defbrbil, defbrsch, dept, driren, endyn, exptim, fcbath, finren, fp_ctchk, fptr01, gstrat, inaddp, insddr, insdef, insper, instal, intrvl, lang_d, li_cer, li_dr, li_ri, li_sch, limren, mainearn_p, no_cer, no_main, no_ri, no_sch, no_test, nr_dp, occren, occupy, opnper, pagent, peapmp, phsno, pip, pmhead, pmp, pode_t, poiearn_p, poldes, polfmt, polltx, polrsk, polsta, poltyp, ppet, prcanc, prclas, prexch, prexpdt, prordc, prorsc, prscri, ptsoft, pwappl, rdatyn, renabl, renper, renyn, rip2_d, rskltx, rsksct, scfo_d, shortd, signby, spec_d, stdren, supagt, supblok, supced, supnam, supsi, testearn_p, trtychk, tsirgp, valid, vessgp
              FROM aw_stg.premium_hongkong.xmm031_Latest
            ) src
            ON ( target.poltyp = src.poltyp)
            WHEN NOT MATCHED 
              THEN INSERT ( active, afc, agecheck, agel, atitle, autoex_rngen, autoex_rnprint, autoex_rper, autoncb, bptr01, cdmon, cf_def, chpol, ciprep, claren, comm1, comm2, comm3, comm4, comm5, conend, coslip, def_lf, def_tu, defbrbil, defbrsch, dept, driren, endyn, exptim, fcbath, finren, fp_ctchk, fptr01, gstrat, inaddp, insddr, insdef, insper, instal, intrvl, lang_d, li_cer, li_dr, li_ri, li_sch, limren, mainearn_p, no_cer, no_main, no_ri, no_sch, no_test, nr_dp, occren, occupy, opnper, pagent, peapmp, phsno, pip, pmhead, pmp, pode_t, poiearn_p, poldes, polfmt, polltx, polrsk, polsta, poltyp, ppet, prcanc, prclas, prexch, prexpdt, prordc, prorsc, prscri, ptsoft, pwappl, rdatyn, renabl, renper, renyn, rip2_d, rskltx, rsksct, scfo_d, shortd, signby, spec_d, stdren, supagt, supblok, supced, supnam, supsi, testearn_p, trtychk, tsirgp, valid, vessgp
			        )
             VALUES ( src.active, src.afc, src.agecheck, src.agel, src.atitle, src.autoex_rngen, src.autoex_rnprint, src.autoex_rper, src.autoncb, src.bptr01, src.cdmon, src.cf_def, src.chpol, src.ciprep, src.claren, src.comm1, src.comm2, src.comm3, src.comm4, src.comm5, src.conend, src.coslip, src.def_lf, src.def_tu, src.defbrbil, src.defbrsch, src.dept, src.driren, src.endyn, src.exptim, src.fcbath, src.finren, src.fp_ctchk, src.fptr01, src.gstrat, src.inaddp, src.insddr, src.insdef, src.insper, src.instal, src.intrvl, src.lang_d, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.limren, src.mainearn_p, src.no_cer, src.no_main, src.no_ri, src.no_sch, src.no_test, src.nr_dp, src.occren, src.occupy, src.opnper, src.pagent, src.peapmp, src.phsno, src.pip, src.pmhead, src.pmp, src.pode_t, src.poiearn_p, src.poldes, src.polfmt, src.polltx, src.polrsk, src.polsta, src.poltyp, src.ppet, src.prcanc, src.prclas, src.prexch, src.prexpdt, src.prordc, src.prorsc, src.prscri, src.ptsoft, src.pwappl, src.rdatyn, src.renabl, src.renper, src.renyn, src.rip2_d, src.rskltx, src.rsksct, src.scfo_d, src.shortd, src.signby, src.spec_d, src.stdren, src.supagt, src.supblok, src.supced, src.supnam, src.supsi, src.testearn_p, src.trtychk, src.tsirgp, src.valid, src.vessgp
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.active = src.active,
target.afc = src.afc,
target.agecheck = src.agecheck,
target.agel = src.agel,
target.atitle = src.atitle,
target.autoex_rngen = src.autoex_rngen,
target.autoex_rnprint = src.autoex_rnprint,
target.autoex_rper = src.autoex_rper,
target.autoncb = src.autoncb,
target.bptr01 = src.bptr01,
target.cdmon = src.cdmon,
target.cf_def = src.cf_def,
target.chpol = src.chpol,
target.ciprep = src.ciprep,
target.claren = src.claren,
target.comm1 = src.comm1,
target.comm2 = src.comm2,
target.comm3 = src.comm3,
target.comm4 = src.comm4,
target.comm5 = src.comm5,
target.conend = src.conend,
target.coslip = src.coslip,
target.def_lf = src.def_lf,
target.def_tu = src.def_tu,
target.defbrbil = src.defbrbil,
target.defbrsch = src.defbrsch,
target.dept = src.dept,
target.driren = src.driren,
target.endyn = src.endyn,
target.exptim = src.exptim,
target.fcbath = src.fcbath,
target.finren = src.finren,
target.fp_ctchk = src.fp_ctchk,
target.fptr01 = src.fptr01,
target.gstrat = src.gstrat,
target.inaddp = src.inaddp,
target.insddr = src.insddr,
target.insdef = src.insdef,
target.insper = src.insper,
target.instal = src.instal,
target.intrvl = src.intrvl,
target.lang_d = src.lang_d,
target.li_cer = src.li_cer,
target.li_dr = src.li_dr,
target.li_ri = src.li_ri,
target.li_sch = src.li_sch,
target.limren = src.limren,
target.mainearn_p = src.mainearn_p,
target.no_cer = src.no_cer,
target.no_main = src.no_main,
target.no_ri = src.no_ri,
target.no_sch = src.no_sch,
target.no_test = src.no_test,
target.nr_dp = src.nr_dp,
target.occren = src.occren,
target.occupy = src.occupy,
target.opnper = src.opnper,
target.pagent = src.pagent,
target.peapmp = src.peapmp,
target.phsno = src.phsno,
target.pip = src.pip,
target.pmhead = src.pmhead,
target.pmp = src.pmp,
target.pode_t = src.pode_t,
target.poiearn_p = src.poiearn_p,
target.poldes = src.poldes,
target.polfmt = src.polfmt,
target.polltx = src.polltx,
target.polrsk = src.polrsk,
target.polsta = src.polsta,
target.poltyp = src.poltyp,
target.ppet = src.ppet,
target.prcanc = src.prcanc,
target.prclas = src.prclas,
target.prexch = src.prexch,
target.prexpdt = src.prexpdt,
target.prordc = src.prordc,
target.prorsc = src.prorsc,
target.prscri = src.prscri,
target.ptsoft = src.ptsoft,
target.pwappl = src.pwappl,
target.rdatyn = src.rdatyn,
target.renabl = src.renabl,
target.renper = src.renper,
target.renyn = src.renyn,
target.rip2_d = src.rip2_d,
target.rskltx = src.rskltx,
target.rsksct = src.rsksct,
target.scfo_d = src.scfo_d,
target.shortd = src.shortd,
target.signby = src.signby,
target.spec_d = src.spec_d,
target.stdren = src.stdren,
target.supagt = src.supagt,
target.supblok = src.supblok,
target.supced = src.supced,
target.supnam = src.supnam,
target.supsi = src.supsi,
target.testearn_p = src.testearn_p,
target.trtychk = src.trtychk,
target.tsirgp = src.tsirgp,
target.valid = src.valid,
target.vessgp = src.vessgp

            OUTPUT $Action Action_Out, src.active, src.afc, src.agecheck, src.agel, src.atitle, src.autoex_rngen, src.autoex_rnprint, src.autoex_rper, src.autoncb, src.bptr01, src.cdmon, src.cf_def, src.chpol, src.ciprep, src.claren, src.comm1, src.comm2, src.comm3, src.comm4, src.comm5, src.conend, src.coslip, src.def_lf, src.def_tu, src.defbrbil, src.defbrsch, src.dept, src.driren, src.endyn, src.exptim, src.fcbath, src.finren, src.fp_ctchk, src.fptr01, src.gstrat, src.inaddp, src.insddr, src.insdef, src.insper, src.instal, src.intrvl, src.lang_d, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.limren, src.mainearn_p, src.no_cer, src.no_main, src.no_ri, src.no_sch, src.no_test, src.nr_dp, src.occren, src.occupy, src.opnper, src.pagent, src.peapmp, src.phsno, src.pip, src.pmhead, src.pmp, src.pode_t, src.poiearn_p, src.poldes, src.polfmt, src.polltx, src.polrsk, src.polsta, src.poltyp, src.ppet, src.prcanc, src.prclas, src.prexch, src.prexpdt, src.prordc, src.prorsc, src.prscri, src.ptsoft, src.pwappl, src.rdatyn, src.renabl, src.renper, src.renyn, src.rip2_d, src.rskltx, src.rsksct, src.scfo_d, src.shortd, src.signby, src.spec_d, src.stdren, src.supagt, src.supblok, src.supced, src.supnam, src.supsi, src.testearn_p, src.trtychk, src.tsirgp, src.valid, src.vessgp
            INTO ##temp_xmm031_merge_output;
 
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
                      
