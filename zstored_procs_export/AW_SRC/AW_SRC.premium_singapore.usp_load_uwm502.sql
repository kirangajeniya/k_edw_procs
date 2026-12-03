-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm502


--exec aw_Src.premium_singapore.usp_load_uwm502

CREATE PROCEDURE premium_singapore.usp_load_uwm502

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm502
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm502_merge_output'))  
      DROP TABLE ##temp_uwm502_merge_output
    
    CREATE TABLE ##temp_uwm502_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    afteml numeric(15,0) NULL,
baslvl int NULL,
bckdat date NULL,
bldflr int NULL,
bldhgt int NULL,
blok_d varchar(130) NULL,
blok_n varchar(12) NULL,
bsurlt int NULL,
constr varchar(4) NULL,
crtdat date NULL,
crtid varchar(12) NULL,
dist_n varchar(4) NULL,
distct varchar(8) NULL,
effdat date NULL,
emlbld int NULL,
emlcts int NULL,
emlper numeric(15,0) NULL,
emlpft int NULL,
entdat date NULL,
entid varchar(12) NULL,
latude numeric(22,7) NULL,
lotude numeric(22,7) NULL,
ltsvar bit NULL,
obtdat date NULL,
occlim varchar(2) NULL,
prov_n varchar(4) NULL,
sgrang varchar(2) NULL,
staccm bit NULL,
stauto bit NULL,
syid varchar(4) NULL,
town_n varchar(4) NULL,
unconn bit NULL,
yrcnst int NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwm502 target
            USING 
            ( SELECT afteml, baslvl, bckdat, bldflr, bldhgt, blok_d, blok_n, bsurlt, constr, crtdat, crtid, dist_n, distct, effdat, emlbld, emlcts, emlper, emlpft, entdat, entid, latude, lotude, ltsvar, obtdat, occlim, prov_n, sgrang, staccm, stauto, syid, town_n, unconn, yrcnst
              FROM aw_stg.premium_singapore.uwm502_Latest
            ) src
            ON ( target.prov_n = src.prov_n AND target.dist_n = src.dist_n
	     AND target.blok_n = src.blok_n AND target.effdat = src.effdat)
            WHEN NOT MATCHED 
              THEN INSERT ( afteml, baslvl, bckdat, bldflr, bldhgt, blok_d, blok_n, bsurlt, constr, crtdat, crtid, dist_n, distct, effdat, emlbld, emlcts, emlper, emlpft, entdat, entid, latude, lotude, ltsvar, obtdat, occlim, prov_n, sgrang, staccm, stauto, syid, town_n, unconn, yrcnst
			        )
             VALUES ( src.afteml, src.baslvl, src.bckdat, src.bldflr, src.bldhgt, src.blok_d, src.blok_n, src.bsurlt, src.constr, src.crtdat, src.crtid, src.dist_n, src.distct, src.effdat, src.emlbld, src.emlcts, src.emlper, src.emlpft, src.entdat, src.entid, src.latude, src.lotude, src.ltsvar, src.obtdat, src.occlim, src.prov_n, src.sgrang, src.staccm, src.stauto, src.syid, src.town_n, src.unconn, src.yrcnst
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.afteml = src.afteml,
target.baslvl = src.baslvl,
target.bckdat = src.bckdat,
target.bldflr = src.bldflr,
target.bldhgt = src.bldhgt,
target.blok_d = src.blok_d,
target.blok_n = src.blok_n,
target.bsurlt = src.bsurlt,
target.constr = src.constr,
target.crtdat = src.crtdat,
target.crtid = src.crtid,
target.dist_n = src.dist_n,
target.distct = src.distct,
target.effdat = src.effdat,
target.emlbld = src.emlbld,
target.emlcts = src.emlcts,
target.emlper = src.emlper,
target.emlpft = src.emlpft,
target.entdat = src.entdat,
target.entid = src.entid,
target.latude = src.latude,
target.lotude = src.lotude,
target.ltsvar = src.ltsvar,
target.obtdat = src.obtdat,
target.occlim = src.occlim,
target.prov_n = src.prov_n,
target.sgrang = src.sgrang,
target.staccm = src.staccm,
target.stauto = src.stauto,
target.syid = src.syid,
target.town_n = src.town_n,
target.unconn = src.unconn,
target.yrcnst = src.yrcnst

            OUTPUT $Action Action_Out, src.afteml, src.baslvl, src.bckdat, src.bldflr, src.bldhgt, src.blok_d, src.blok_n, src.bsurlt, src.constr, src.crtdat, src.crtid, src.dist_n, src.distct, src.effdat, src.emlbld, src.emlcts, src.emlper, src.emlpft, src.entdat, src.entid, src.latude, src.lotude, src.ltsvar, src.obtdat, src.occlim, src.prov_n, src.sgrang, src.staccm, src.stauto, src.syid, src.town_n, src.unconn, src.yrcnst
            INTO ##temp_uwm502_merge_output;
 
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
                      
