-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm031


--exec aw_Src.premium_singapore.usp_load_xmm031

CREATE PROCEDURE premium_singapore.usp_load_xmm031

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm031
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
    atitle varchar(30) NULL,
autoncb bit NULL,
bptr01 bigint NULL,
carbon bit NULL,
cdmon varchar(2) NULL,
cf_def bit NULL,
chpol bit NULL,
chpoltyp bit NULL,
ciprep bit NULL,
claren bit NULL,
cnewn varchar(2) NULL,
conend varchar(2) NULL,
coslip bit NULL,
daysbin int NULL,
def_lf bit NULL,
def_tu bit NULL,
defbrbil varchar(14) NULL,
defbrsch varchar(8) NULL,
defmtrcl bit NULL,
dept varchar(2) NULL,
des12 varchar(24) NULL,
dlang bit NULL,
dolexp bit NULL,
dpscheme varchar(6) NULL,
driren bit NULL,
emailin bit NULL,
endtfmt varchar(2) NULL,
endyn bit NULL,
exptim numeric(15,0) NULL,
extrat bit NULL,
facred bit NULL,
fcbath bit NULL,
finren bit NULL,
flepol varchar(2) NULL,
fp_ctchk bit NULL,
fptr01 bigint NULL,
genpdf varchar(2) NULL,
icpclen bit NULL,
inaddp bit NULL,
insddr bit NULL,
insdef varchar(2) NULL,
insper bit NULL,
instal bit NULL,
intrvl numeric(15,0) NULL,
jktman bit NULL,
lang_d varchar(2) NULL,
li_cer bit NULL,
li_dr bit NULL,
li_ri bit NULL,
li_sch bit NULL,
limren bit NULL,
maintprd varchar(2) NULL,
mangst bit NULL,
maxpoi int NULL,
mthpoi int NULL,
name50 bit NULL,
no_cer int NULL,
no_ri int NULL,
no_sch int NULL,
nottxt varchar(60) NULL,
nr_dp int NULL,
occren bit NULL,
occupy varchar(12) NULL,
opnper varchar(2) NULL,
pagent bit NULL,
phsno int NULL,
pmhead varchar(2) NULL,
pode_t varchar(70) NULL,
polbac varchar(8) NULL,
poldes varchar(70) NULL,
poldes_m varchar(70) NULL,
polfmt numeric(15,0) NULL,
polltx bit NULL,
polrsk bit NULL,
polsta varchar(4) NULL,
poltyp varchar(8) NULL,
poltypgp varchar(4) NULL,
postgl varchar(2) NULL,
postmd bit NULL,
ppfend varchar(2) NULL,
prcanc bit NULL,
prclas bit NULL,
prexch bit NULL,
prexpdt bit NULL,
prordc bit NULL,
prorsc bit NULL,
prscri bit NULL,
prtdlv bit NULL,
prtpdf bit NULL,
prtrnl bit NULL,
prtuwdet bit NULL,
ptsoft varchar(4) NULL,
pwappl bit NULL,
rdatyn bit NULL,
refmca bit NULL,
renabl bit NULL,
renper bit NULL,
renyn bit NULL,
rip2_d numeric(21,6) NULL,
rskltx bit NULL,
rsksct varchar(2) NULL,
rvcmdt bit NULL,
rvsldt bit NULL,
scfo_d varchar(2) NULL,
schsfx bit NULL,
shortd bit NULL,
signby varchar(60) NULL,
stdren bit NULL,
stpfee bit NULL,
supagt bit NULL,
supblok bit NULL,
supced bit NULL,
supmanu bit NULL,
supnam bit NULL,
supsi bit NULL,
trtychk bit NULL,
tsirgp bit NULL,
upddes varchar(2) NULL,
updsta varchar(2) NULL,
valid int NULL,
vehcom bit NULL,
vehexp bit NULL,
vessgp bit NULL,
warerr bit NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm031 target
            USING 
            ( SELECT atitle, autoncb, bptr01, carbon, cdmon, cf_def, chpol, chpoltyp, ciprep, claren, cnewn, conend, coslip, daysbin, def_lf, def_tu, defbrbil, defbrsch, defmtrcl, dept, des12, dlang, dolexp, dpscheme, driren, emailin, endtfmt, endyn, exptim, extrat, facred, fcbath, finren, flepol, fp_ctchk, fptr01, genpdf, icpclen, inaddp, insddr, insdef, insper, instal, intrvl, jktman, lang_d, li_cer, li_dr, li_ri, li_sch, limren, maintprd, mangst, maxpoi, mthpoi, name50, no_cer, no_ri, no_sch, nottxt, nr_dp, occren, occupy, opnper, pagent, phsno, pmhead, pode_t, polbac, poldes, poldes_m, polfmt, polltx, polrsk, polsta, poltyp, poltypgp, postgl, postmd, ppfend, prcanc, prclas, prexch, prexpdt, prordc, prorsc, prscri, prtdlv, prtpdf, prtrnl, prtuwdet, ptsoft, pwappl, rdatyn, refmca, renabl, renper, renyn, rip2_d, rskltx, rsksct, rvcmdt, rvsldt, scfo_d, schsfx, shortd, signby, stdren, stpfee, supagt, supblok, supced, supmanu, supnam, supsi, trtychk, tsirgp, upddes, updsta, valid, vehcom, vehexp, vessgp, warerr
              FROM aw_stg.premium_singapore.xmm031_Latest
            ) src
            ON ( target.poltyp = src.poltyp)
            WHEN NOT MATCHED 
              THEN INSERT ( atitle, autoncb, bptr01, carbon, cdmon, cf_def, chpol, chpoltyp, ciprep, claren, cnewn, conend, coslip, daysbin, def_lf, def_tu, defbrbil, defbrsch, defmtrcl, dept, des12, dlang, dolexp, dpscheme, driren, emailin, endtfmt, endyn, exptim, extrat, facred, fcbath, finren, flepol, fp_ctchk, fptr01, genpdf, icpclen, inaddp, insddr, insdef, insper, instal, intrvl, jktman, lang_d, li_cer, li_dr, li_ri, li_sch, limren, maintprd, mangst, maxpoi, mthpoi, name50, no_cer, no_ri, no_sch, nottxt, nr_dp, occren, occupy, opnper, pagent, phsno, pmhead, pode_t, polbac, poldes, poldes_m, polfmt, polltx, polrsk, polsta, poltyp, poltypgp, postgl, postmd, ppfend, prcanc, prclas, prexch, prexpdt, prordc, prorsc, prscri, prtdlv, prtpdf, prtrnl, prtuwdet, ptsoft, pwappl, rdatyn, refmca, renabl, renper, renyn, rip2_d, rskltx, rsksct, rvcmdt, rvsldt, scfo_d, schsfx, shortd, signby, stdren, stpfee, supagt, supblok, supced, supmanu, supnam, supsi, trtychk, tsirgp, upddes, updsta, valid, vehcom, vehexp, vessgp, warerr
			        )
             VALUES ( src.atitle, src.autoncb, src.bptr01, src.carbon, src.cdmon, src.cf_def, src.chpol, src.chpoltyp, src.ciprep, src.claren, src.cnewn, src.conend, src.coslip, src.daysbin, src.def_lf, src.def_tu, src.defbrbil, src.defbrsch, src.defmtrcl, src.dept, src.des12, src.dlang, src.dolexp, src.dpscheme, src.driren, src.emailin, src.endtfmt, src.endyn, src.exptim, src.extrat, src.facred, src.fcbath, src.finren, src.flepol, src.fp_ctchk, src.fptr01, src.genpdf, src.icpclen, src.inaddp, src.insddr, src.insdef, src.insper, src.instal, src.intrvl, src.jktman, src.lang_d, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.limren, src.maintprd, src.mangst, src.maxpoi, src.mthpoi, src.name50, src.no_cer, src.no_ri, src.no_sch, src.nottxt, src.nr_dp, src.occren, src.occupy, src.opnper, src.pagent, src.phsno, src.pmhead, src.pode_t, src.polbac, src.poldes, src.poldes_m, src.polfmt, src.polltx, src.polrsk, src.polsta, src.poltyp, src.poltypgp, src.postgl, src.postmd, src.ppfend, src.prcanc, src.prclas, src.prexch, src.prexpdt, src.prordc, src.prorsc, src.prscri, src.prtdlv, src.prtpdf, src.prtrnl, src.prtuwdet, src.ptsoft, src.pwappl, src.rdatyn, src.refmca, src.renabl, src.renper, src.renyn, src.rip2_d, src.rskltx, src.rsksct, src.rvcmdt, src.rvsldt, src.scfo_d, src.schsfx, src.shortd, src.signby, src.stdren, src.stpfee, src.supagt, src.supblok, src.supced, src.supmanu, src.supnam, src.supsi, src.trtychk, src.tsirgp, src.upddes, src.updsta, src.valid, src.vehcom, src.vehexp, src.vessgp, src.warerr
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.atitle = src.atitle,
target.autoncb = src.autoncb,
target.bptr01 = src.bptr01,
target.carbon = src.carbon,
target.cdmon = src.cdmon,
target.cf_def = src.cf_def,
target.chpol = src.chpol,
target.chpoltyp = src.chpoltyp,
target.ciprep = src.ciprep,
target.claren = src.claren,
target.cnewn = src.cnewn,
target.conend = src.conend,
target.coslip = src.coslip,
target.daysbin = src.daysbin,
target.def_lf = src.def_lf,
target.def_tu = src.def_tu,
target.defbrbil = src.defbrbil,
target.defbrsch = src.defbrsch,
target.defmtrcl = src.defmtrcl,
target.dept = src.dept,
target.des12 = src.des12,
target.dlang = src.dlang,
target.dolexp = src.dolexp,
target.dpscheme = src.dpscheme,
target.driren = src.driren,
target.emailin = src.emailin,
target.endtfmt = src.endtfmt,
target.endyn = src.endyn,
target.exptim = src.exptim,
target.extrat = src.extrat,
target.facred = src.facred,
target.fcbath = src.fcbath,
target.finren = src.finren,
target.flepol = src.flepol,
target.fp_ctchk = src.fp_ctchk,
target.fptr01 = src.fptr01,
target.genpdf = src.genpdf,
target.icpclen = src.icpclen,
target.inaddp = src.inaddp,
target.insddr = src.insddr,
target.insdef = src.insdef,
target.insper = src.insper,
target.instal = src.instal,
target.intrvl = src.intrvl,
target.jktman = src.jktman,
target.lang_d = src.lang_d,
target.li_cer = src.li_cer,
target.li_dr = src.li_dr,
target.li_ri = src.li_ri,
target.li_sch = src.li_sch,
target.limren = src.limren,
target.maintprd = src.maintprd,
target.mangst = src.mangst,
target.maxpoi = src.maxpoi,
target.mthpoi = src.mthpoi,
target.name50 = src.name50,
target.no_cer = src.no_cer,
target.no_ri = src.no_ri,
target.no_sch = src.no_sch,
target.nottxt = src.nottxt,
target.nr_dp = src.nr_dp,
target.occren = src.occren,
target.occupy = src.occupy,
target.opnper = src.opnper,
target.pagent = src.pagent,
target.phsno = src.phsno,
target.pmhead = src.pmhead,
target.pode_t = src.pode_t,
target.polbac = src.polbac,
target.poldes = src.poldes,
target.poldes_m = src.poldes_m,
target.polfmt = src.polfmt,
target.polltx = src.polltx,
target.polrsk = src.polrsk,
target.polsta = src.polsta,
target.poltyp = src.poltyp,
target.poltypgp = src.poltypgp,
target.postgl = src.postgl,
target.postmd = src.postmd,
target.ppfend = src.ppfend,
target.prcanc = src.prcanc,
target.prclas = src.prclas,
target.prexch = src.prexch,
target.prexpdt = src.prexpdt,
target.prordc = src.prordc,
target.prorsc = src.prorsc,
target.prscri = src.prscri,
target.prtdlv = src.prtdlv,
target.prtpdf = src.prtpdf,
target.prtrnl = src.prtrnl,
target.prtuwdet = src.prtuwdet,
target.ptsoft = src.ptsoft,
target.pwappl = src.pwappl,
target.rdatyn = src.rdatyn,
target.refmca = src.refmca,
target.renabl = src.renabl,
target.renper = src.renper,
target.renyn = src.renyn,
target.rip2_d = src.rip2_d,
target.rskltx = src.rskltx,
target.rsksct = src.rsksct,
target.rvcmdt = src.rvcmdt,
target.rvsldt = src.rvsldt,
target.scfo_d = src.scfo_d,
target.schsfx = src.schsfx,
target.shortd = src.shortd,
target.signby = src.signby,
target.stdren = src.stdren,
target.stpfee = src.stpfee,
target.supagt = src.supagt,
target.supblok = src.supblok,
target.supced = src.supced,
target.supmanu = src.supmanu,
target.supnam = src.supnam,
target.supsi = src.supsi,
target.trtychk = src.trtychk,
target.tsirgp = src.tsirgp,
target.upddes = src.upddes,
target.updsta = src.updsta,
target.valid = src.valid,
target.vehcom = src.vehcom,
target.vehexp = src.vehexp,
target.vessgp = src.vessgp,
target.warerr = src.warerr

            OUTPUT $Action Action_Out, src.atitle, src.autoncb, src.bptr01, src.carbon, src.cdmon, src.cf_def, src.chpol, src.chpoltyp, src.ciprep, src.claren, src.cnewn, src.conend, src.coslip, src.daysbin, src.def_lf, src.def_tu, src.defbrbil, src.defbrsch, src.defmtrcl, src.dept, src.des12, src.dlang, src.dolexp, src.dpscheme, src.driren, src.emailin, src.endtfmt, src.endyn, src.exptim, src.extrat, src.facred, src.fcbath, src.finren, src.flepol, src.fp_ctchk, src.fptr01, src.genpdf, src.icpclen, src.inaddp, src.insddr, src.insdef, src.insper, src.instal, src.intrvl, src.jktman, src.lang_d, src.li_cer, src.li_dr, src.li_ri, src.li_sch, src.limren, src.maintprd, src.mangst, src.maxpoi, src.mthpoi, src.name50, src.no_cer, src.no_ri, src.no_sch, src.nottxt, src.nr_dp, src.occren, src.occupy, src.opnper, src.pagent, src.phsno, src.pmhead, src.pode_t, src.polbac, src.poldes, src.poldes_m, src.polfmt, src.polltx, src.polrsk, src.polsta, src.poltyp, src.poltypgp, src.postgl, src.postmd, src.ppfend, src.prcanc, src.prclas, src.prexch, src.prexpdt, src.prordc, src.prorsc, src.prscri, src.prtdlv, src.prtpdf, src.prtrnl, src.prtuwdet, src.ptsoft, src.pwappl, src.rdatyn, src.refmca, src.renabl, src.renper, src.renyn, src.rip2_d, src.rskltx, src.rsksct, src.rvcmdt, src.rvsldt, src.scfo_d, src.schsfx, src.shortd, src.signby, src.stdren, src.stpfee, src.supagt, src.supblok, src.supced, src.supmanu, src.supnam, src.supsi, src.trtychk, src.tsirgp, src.upddes, src.updsta, src.valid, src.vehcom, src.vehexp, src.vessgp, src.warerr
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
                      
