-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_xmm016


--exec aw_Src.premium_singapore.usp_load_xmm016

CREATE PROCEDURE premium_singapore.usp_load_xmm016

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_xmm016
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_xmm016_merge_output'))  
      DROP TABLE ##temp_xmm016_merge_output
    
    CREATE TABLE ##temp_xmm016_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    addtxt varchar(2) NULL,
anlyc1 varchar(10) NULL,
bcgrp varchar(2) NULL,
bcsoft varchar(4) NULL,
bcsoft2 varchar(4) NULL,
capuom varchar(2) NULL,
cdes_t varchar(70) NULL,
cerfor varchar(2) NULL,
chqdet bit NULL,
clabac varchar(8) NULL,
class varchar(8) NULL,
clsd45 varchar(90) NULL,
clsdes varchar(70) NULL,
clsdes_m varchar(70) NULL,
compsi bit NULL,
defcert varchar(16) NULL,
deftxtaf varchar(6) NULL,
deftxtat varchar(6) NULL,
des12 varchar(24) NULL,
emlpmt bit NULL,
exrsi bit NULL,
exrsk bit NULL,
extacc bit NULL,
flepol varchar(2) NULL,
gapaed varchar(2) NULL,
gstapp bit NULL,
icmand bit NULL,
impdat date NULL,
instyp varchar(2) NULL,
it2per bit NULL,
it2sch varchar(606) NULL,
limtyp int NULL,
linew bit NULL,
livesp varchar(2) NULL,
mthpoi int NULL,
newtsi varchar(2) NULL,
no_ack int NULL,
pa_3mbsi bit NULL,
pcha_no bit NULL,
pcref bit NULL,
pdaed varchar(2) NULL,
peremp bit NULL,
progauto varchar(16) NULL,
progmanu varchar(16) NULL,
protic bit NULL,
prtack bit NULL,
prtfrsk bit NULL,
prtves bit NULL,
regmot bit NULL,
ricat varchar(2) NULL,
sexmd bit NULL,
si_d_t varchar(294) NULL,
spccom bit NULL,
subper bit NULL,
subsch varchar(606) NULL,
tardef varchar(2) NULL,
tarren bit NULL,
tprem varchar(2) NULL,
ttymtd varchar(2) NULL,
umracc bit NULL,
uom1 varchar(4) NULL,
uom2 varchar(4) NULL,
uom3 varchar(4) NULL,
uom4 varchar(4) NULL,
uom5 varchar(4) NULL,
uom6 varchar(4) NULL,
uom7 varchar(4) NULL,
updcol bit NULL,
used_t varchar(2) NULL,
vehage int NULL,
vehcod varchar(2) NULL,
vreg_ci bit NULL,
vreg_cn bit NULL,
wrkcmp bit NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.xmm016 target
            USING 
            ( SELECT addtxt, anlyc1, bcgrp, bcsoft, bcsoft2, capuom, cdes_t, cerfor, chqdet, clabac, class, clsd45, clsdes, clsdes_m, compsi, defcert, deftxtaf, deftxtat, des12, emlpmt, exrsi, exrsk, extacc, flepol, gapaed, gstapp, icmand, impdat, instyp, it2per, it2sch, limtyp, linew, livesp, mthpoi, newtsi, no_ack, pa_3mbsi, pcha_no, pcref, pdaed, peremp, progauto, progmanu, protic, prtack, prtfrsk, prtves, regmot, ricat, sexmd, si_d_t, spccom, subper, subsch, tardef, tarren, tprem, ttymtd, umracc, uom1, uom2, uom3, uom4, uom5, uom6, uom7, updcol, used_t, vehage, vehcod, vreg_ci, vreg_cn, wrkcmp
              FROM aw_stg.premium_singapore.xmm016_Latest
            ) src
            ON ( target.class = src.class)
            WHEN NOT MATCHED 
              THEN INSERT ( addtxt, anlyc1, bcgrp, bcsoft, bcsoft2, capuom, cdes_t, cerfor, chqdet, clabac, class, clsd45, clsdes, clsdes_m, compsi, defcert, deftxtaf, deftxtat, des12, emlpmt, exrsi, exrsk, extacc, flepol, gapaed, gstapp, icmand, impdat, instyp, it2per, it2sch, limtyp, linew, livesp, mthpoi, newtsi, no_ack, pa_3mbsi, pcha_no, pcref, pdaed, peremp, progauto, progmanu, protic, prtack, prtfrsk, prtves, regmot, ricat, sexmd, si_d_t, spccom, subper, subsch, tardef, tarren, tprem, ttymtd, umracc, uom1, uom2, uom3, uom4, uom5, uom6, uom7, updcol, used_t, vehage, vehcod, vreg_ci, vreg_cn, wrkcmp
			        )
             VALUES ( src.addtxt, src.anlyc1, src.bcgrp, src.bcsoft, src.bcsoft2, src.capuom, src.cdes_t, src.cerfor, src.chqdet, src.clabac, src.class, src.clsd45, src.clsdes, src.clsdes_m, src.compsi, src.defcert, src.deftxtaf, src.deftxtat, src.des12, src.emlpmt, src.exrsi, src.exrsk, src.extacc, src.flepol, src.gapaed, src.gstapp, src.icmand, src.impdat, src.instyp, src.it2per, src.it2sch, src.limtyp, src.linew, src.livesp, src.mthpoi, src.newtsi, src.no_ack, src.pa_3mbsi, src.pcha_no, src.pcref, src.pdaed, src.peremp, src.progauto, src.progmanu, src.protic, src.prtack, src.prtfrsk, src.prtves, src.regmot, src.ricat, src.sexmd, src.si_d_t, src.spccom, src.subper, src.subsch, src.tardef, src.tarren, src.tprem, src.ttymtd, src.umracc, src.uom1, src.uom2, src.uom3, src.uom4, src.uom5, src.uom6, src.uom7, src.updcol, src.used_t, src.vehage, src.vehcod, src.vreg_ci, src.vreg_cn, src.wrkcmp
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.addtxt = src.addtxt,
target.anlyc1 = src.anlyc1,
target.bcgrp = src.bcgrp,
target.bcsoft = src.bcsoft,
target.bcsoft2 = src.bcsoft2,
target.capuom = src.capuom,
target.cdes_t = src.cdes_t,
target.cerfor = src.cerfor,
target.chqdet = src.chqdet,
target.clabac = src.clabac,
target.class = src.class,
target.clsd45 = src.clsd45,
target.clsdes = src.clsdes,
target.clsdes_m = src.clsdes_m,
target.compsi = src.compsi,
target.defcert = src.defcert,
target.deftxtaf = src.deftxtaf,
target.deftxtat = src.deftxtat,
target.des12 = src.des12,
target.emlpmt = src.emlpmt,
target.exrsi = src.exrsi,
target.exrsk = src.exrsk,
target.extacc = src.extacc,
target.flepol = src.flepol,
target.gapaed = src.gapaed,
target.gstapp = src.gstapp,
target.icmand = src.icmand,
target.impdat = src.impdat,
target.instyp = src.instyp,
target.it2per = src.it2per,
target.it2sch = src.it2sch,
target.limtyp = src.limtyp,
target.linew = src.linew,
target.livesp = src.livesp,
target.mthpoi = src.mthpoi,
target.newtsi = src.newtsi,
target.no_ack = src.no_ack,
target.pa_3mbsi = src.pa_3mbsi,
target.pcha_no = src.pcha_no,
target.pcref = src.pcref,
target.pdaed = src.pdaed,
target.peremp = src.peremp,
target.progauto = src.progauto,
target.progmanu = src.progmanu,
target.protic = src.protic,
target.prtack = src.prtack,
target.prtfrsk = src.prtfrsk,
target.prtves = src.prtves,
target.regmot = src.regmot,
target.ricat = src.ricat,
target.sexmd = src.sexmd,
target.si_d_t = src.si_d_t,
target.spccom = src.spccom,
target.subper = src.subper,
target.subsch = src.subsch,
target.tardef = src.tardef,
target.tarren = src.tarren,
target.tprem = src.tprem,
target.ttymtd = src.ttymtd,
target.umracc = src.umracc,
target.uom1 = src.uom1,
target.uom2 = src.uom2,
target.uom3 = src.uom3,
target.uom4 = src.uom4,
target.uom5 = src.uom5,
target.uom6 = src.uom6,
target.uom7 = src.uom7,
target.updcol = src.updcol,
target.used_t = src.used_t,
target.vehage = src.vehage,
target.vehcod = src.vehcod,
target.vreg_ci = src.vreg_ci,
target.vreg_cn = src.vreg_cn,
target.wrkcmp = src.wrkcmp

            OUTPUT $Action Action_Out, src.addtxt, src.anlyc1, src.bcgrp, src.bcsoft, src.bcsoft2, src.capuom, src.cdes_t, src.cerfor, src.chqdet, src.clabac, src.class, src.clsd45, src.clsdes, src.clsdes_m, src.compsi, src.defcert, src.deftxtaf, src.deftxtat, src.des12, src.emlpmt, src.exrsi, src.exrsk, src.extacc, src.flepol, src.gapaed, src.gstapp, src.icmand, src.impdat, src.instyp, src.it2per, src.it2sch, src.limtyp, src.linew, src.livesp, src.mthpoi, src.newtsi, src.no_ack, src.pa_3mbsi, src.pcha_no, src.pcref, src.pdaed, src.peremp, src.progauto, src.progmanu, src.protic, src.prtack, src.prtfrsk, src.prtves, src.regmot, src.ricat, src.sexmd, src.si_d_t, src.spccom, src.subper, src.subsch, src.tardef, src.tarren, src.tprem, src.ttymtd, src.umracc, src.uom1, src.uom2, src.uom3, src.uom4, src.uom5, src.uom6, src.uom7, src.updcol, src.used_t, src.vehage, src.vehcod, src.vreg_ci, src.vreg_cn, src.wrkcmp
            INTO ##temp_xmm016_merge_output;
 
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
                      
