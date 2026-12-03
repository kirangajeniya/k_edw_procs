-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_xmm016


--exec aw_Src.premium_hongkong.usp_load_xmm016

CREATE PROCEDURE premium_hongkong.usp_load_xmm016

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_xmm016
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
    anlyc1 varchar(20) NULL,
bcsoft varchar(8) NULL,
capuom varchar(4) NULL,
cdes_t varchar(140) NULL,
cerfor varchar(4) NULL,
class varchar(16) NULL,
clsdes varchar(140) NULL,
deftxtaf varchar(12) NULL,
deftxtat varchar(12) NULL,
emlpmt bit NULL,
exrsi bit NULL,
exrsk bit NULL,
flepol varchar(4) NULL,
gapaed varchar(4) NULL,
it2per bit NULL,
it2sch varchar(1212) NULL,
limtyp int NULL,
linew bit NULL,
newtsi varchar(4) NULL,
no_ack int NULL,
pa_3mbsi bit NULL,
pdaed varchar(4) NULL,
peremp bit NULL,
progauto varchar(32) NULL,
progmanu varchar(32) NULL,
prtack bit NULL,
prtfrsk bit NULL,
ricat varchar(4) NULL,
si_d_t varchar(588) NULL,
spccom bit NULL,
subper bit NULL,
subsch varchar(1212) NULL,
tardef varchar(4) NULL,
ttymtd varchar(4) NULL,
umracc bit NULL,
uom1 varchar(8) NULL,
uom2 varchar(8) NULL,
uom3 varchar(8) NULL,
uom4 varchar(8) NULL,
uom5 varchar(8) NULL,
uom6 varchar(8) NULL,
uom7 varchar(8) NULL,
uom8 varchar(8) NULL,
updcol bit NULL,
used_t varchar(4) NULL,
vehage int NULL,
vehcod varchar(4) NULL,
wrkcmp bit NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.xmm016 target
            USING 
            ( SELECT anlyc1, bcsoft, capuom, cdes_t, cerfor, class, clsdes, deftxtaf, deftxtat, emlpmt, exrsi, exrsk, flepol, gapaed, it2per, it2sch, limtyp, linew, newtsi, no_ack, pa_3mbsi, pdaed, peremp, progauto, progmanu, prtack, prtfrsk, ricat, si_d_t, spccom, subper, subsch, tardef, ttymtd, umracc, uom1, uom2, uom3, uom4, uom5, uom6, uom7, uom8, updcol, used_t, vehage, vehcod, wrkcmp
              FROM aw_stg.premium_hongkong.xmm016_Latest
            ) src
            ON ( target.class = src.class)
            WHEN NOT MATCHED 
              THEN INSERT ( anlyc1, bcsoft, capuom, cdes_t, cerfor, class, clsdes, deftxtaf, deftxtat, emlpmt, exrsi, exrsk, flepol, gapaed, it2per, it2sch, limtyp, linew, newtsi, no_ack, pa_3mbsi, pdaed, peremp, progauto, progmanu, prtack, prtfrsk, ricat, si_d_t, spccom, subper, subsch, tardef, ttymtd, umracc, uom1, uom2, uom3, uom4, uom5, uom6, uom7, uom8, updcol, used_t, vehage, vehcod, wrkcmp
			        )
             VALUES ( src.anlyc1, src.bcsoft, src.capuom, src.cdes_t, src.cerfor, src.class, src.clsdes, src.deftxtaf, src.deftxtat, src.emlpmt, src.exrsi, src.exrsk, src.flepol, src.gapaed, src.it2per, src.it2sch, src.limtyp, src.linew, src.newtsi, src.no_ack, src.pa_3mbsi, src.pdaed, src.peremp, src.progauto, src.progmanu, src.prtack, src.prtfrsk, src.ricat, src.si_d_t, src.spccom, src.subper, src.subsch, src.tardef, src.ttymtd, src.umracc, src.uom1, src.uom2, src.uom3, src.uom4, src.uom5, src.uom6, src.uom7, src.uom8, src.updcol, src.used_t, src.vehage, src.vehcod, src.wrkcmp
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.anlyc1 = src.anlyc1,
target.bcsoft = src.bcsoft,
target.capuom = src.capuom,
target.cdes_t = src.cdes_t,
target.cerfor = src.cerfor,
target.class = src.class,
target.clsdes = src.clsdes,
target.deftxtaf = src.deftxtaf,
target.deftxtat = src.deftxtat,
target.emlpmt = src.emlpmt,
target.exrsi = src.exrsi,
target.exrsk = src.exrsk,
target.flepol = src.flepol,
target.gapaed = src.gapaed,
target.it2per = src.it2per,
target.it2sch = src.it2sch,
target.limtyp = src.limtyp,
target.linew = src.linew,
target.newtsi = src.newtsi,
target.no_ack = src.no_ack,
target.pa_3mbsi = src.pa_3mbsi,
target.pdaed = src.pdaed,
target.peremp = src.peremp,
target.progauto = src.progauto,
target.progmanu = src.progmanu,
target.prtack = src.prtack,
target.prtfrsk = src.prtfrsk,
target.ricat = src.ricat,
target.si_d_t = src.si_d_t,
target.spccom = src.spccom,
target.subper = src.subper,
target.subsch = src.subsch,
target.tardef = src.tardef,
target.ttymtd = src.ttymtd,
target.umracc = src.umracc,
target.uom1 = src.uom1,
target.uom2 = src.uom2,
target.uom3 = src.uom3,
target.uom4 = src.uom4,
target.uom5 = src.uom5,
target.uom6 = src.uom6,
target.uom7 = src.uom7,
target.uom8 = src.uom8,
target.updcol = src.updcol,
target.used_t = src.used_t,
target.vehage = src.vehage,
target.vehcod = src.vehcod,
target.wrkcmp = src.wrkcmp

            OUTPUT $Action Action_Out, src.anlyc1, src.bcsoft, src.capuom, src.cdes_t, src.cerfor, src.class, src.clsdes, src.deftxtaf, src.deftxtat, src.emlpmt, src.exrsi, src.exrsk, src.flepol, src.gapaed, src.it2per, src.it2sch, src.limtyp, src.linew, src.newtsi, src.no_ack, src.pa_3mbsi, src.pdaed, src.peremp, src.progauto, src.progmanu, src.prtack, src.prtfrsk, src.ricat, src.si_d_t, src.spccom, src.subper, src.subsch, src.tardef, src.ttymtd, src.umracc, src.uom1, src.uom2, src.uom3, src.uom4, src.uom5, src.uom6, src.uom7, src.uom8, src.updcol, src.used_t, src.vehage, src.vehcod, src.wrkcmp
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
                      
