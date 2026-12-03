-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clm300


--exec aw_Src.premium_labuan.usp_load_clm300

CREATE PROCEDURE premium_labuan.usp_load_clm300

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clm300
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm300_merge_output'))  
      DROP TABLE ##temp_clm300_merge_output
    
    CREATE TABLE ##temp_clm300_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    c_no int NULL,
c_year int NULL,
claim varchar(24) NULL,
csftq varchar(2) NULL,
datadv date NULL,
entdat date NULL,
entid varchar(12) NULL,
enttim varchar(16) NULL,
lano varchar(30) NULL,
pad varchar(2) NULL,
placec varchar(8) NULL,
pladat date NULL,
prior numeric(17,2) NULL,
progid varchar(12) NULL,
proxol varchar(2) NULL,
recip varchar(2) NULL,
resadv numeric(17,2) NULL,
rico varchar(14) NULL,
risi numeric(17,2) NULL,
risi_p numeric(21,6) NULL,
tclaim varchar(32) NULL,
termed bit NULL,
thpol varchar(32) NULL,
tundyr int NULL,
vcount int NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 
      
        TRUNCATE TABLE aw_src.premium_labuan.clm300
        INSERT INTO aw_src.premium_labuan.clm300 ( c_no, c_year, claim, csftq, datadv, entdat, entid, enttim, lano, pad, placec, pladat, prior, progid, proxol, recip, resadv, rico, risi, risi_p, tclaim, termed, thpol, tundyr, vcount)
        SELECT c_no, c_year, claim, csftq, datadv, entdat, entid, enttim, lano, pad, placec, pladat, prior, progid, proxol, recip, resadv, rico, risi, risi_p, tclaim, termed, thpol, tundyr, vcount
        FROM aw_stg.premium_labuan.clm300_Latest
/*
			   MERGE aw_src.premium_labuan.clm300 target
            USING 
            ( SELECT c_no, c_year, claim, csftq, datadv, entdat, entid, enttim, lano, pad, placec, pladat, prior, progid, proxol, recip, resadv, rico, risi, risi_p, tclaim, termed, thpol, tundyr, vcount
              FROM aw_stg.premium_labuan.clm300_Latest
            ) src
            ON ( target.claim = src.claim AND target.csftq = src.csftq
	    AND target.rico = src.rico AND target.vcount = src.vcount)
            WHEN NOT MATCHED 
              THEN INSERT ( c_no, c_year, claim, csftq, datadv, entdat, entid, enttim, lano, pad, placec, pladat, prior, progid, proxol, recip, resadv, rico, risi, risi_p, tclaim, termed, thpol, tundyr, vcount
			        )
             VALUES ( src.c_no, src.c_year, src.claim, src.csftq, src.datadv, src.entdat, src.entid, src.enttim, src.lano, src.pad, src.placec, src.pladat, src.prior, src.progid, src.proxol, src.recip, src.resadv, src.rico, src.risi, src.risi_p, src.tclaim, src.termed, src.thpol, src.tundyr, src.vcount
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.c_no = src.c_no,
target.c_year = src.c_year,
target.claim = src.claim,
target.csftq = src.csftq,
target.datadv = src.datadv,
target.entdat = src.entdat,
target.entid = src.entid,
target.enttim = src.enttim,
target.lano = src.lano,
target.pad = src.pad,
target.placec = src.placec,
target.pladat = src.pladat,
target.prior = src.prior,
target.progid = src.progid,
target.proxol = src.proxol,
target.recip = src.recip,
target.resadv = src.resadv,
target.rico = src.rico,
target.risi = src.risi,
target.risi_p = src.risi_p,
target.tclaim = src.tclaim,
target.termed = src.termed,
target.thpol = src.thpol,
target.tundyr = src.tundyr,
target.vcount = src.vcount

            OUTPUT $Action Action_Out, src.c_no, src.c_year, src.claim, src.csftq, src.datadv, src.entdat, src.entid, src.enttim, src.lano, src.pad, src.placec, src.pladat, src.prior, src.progid, src.proxol, src.recip, src.resadv, src.rico, src.risi, src.risi_p, src.tclaim, src.termed, src.thpol, src.tundyr, src.vcount
            INTO ##temp_clm300_merge_output;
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
                      
