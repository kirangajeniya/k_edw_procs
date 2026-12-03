-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm304


--exec aw_Src.premium_hongkong.usp_load_uwm304

CREATE PROCEDURE premium_hongkong.usp_load_uwm304

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm304
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
  **    30/06/2016  Robert Mc Gonigle  Revised MERGE.
  **                                   When a new set of records (defined by the
  **                                   uwm100 key) is available, replace the old
  **                                   set (defined by the same key value) entirely.
  **                                   This ensures no old records get left behind.
  **                                   AccuRev 2440. INC0292800, CCB #7091.		
  **    15/09/2016  Robert Mc Gonigle  Revised delete code to handle 'unreleased'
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
    DECLARE @DeleteString VARCHAR(100)
    DECLARE @InsertString VARCHAR(100)
    DECLARE @UpdateString VARCHAR(100)
    DECLARE @etlControllerComment VARCHAR(255)
    DECLARE @RowsDeleted INT
    DECLARE @RowsInserted INT
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm304_merge_output'))  
      DROP TABLE ##temp_uwm304_merge_output
    
    CREATE TABLE ##temp_uwm304_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    area varchar(28) NULL,
beam varchar(60) NULL,
bidf int NULL,
bidt varchar(4) NULL,
bptr01 int NULL,
bptr02 int NULL,
clatch varchar(80) NULL,
constr varchar(8) NULL,
distct varchar(16) NULL,
endcnt int NULL,
extsc numeric(15,0) NULL,
extss numeric(15,0) NULL,
extuc numeric(15,0) NULL,
extus numeric(15,0) NULL,
floor varchar(60) NULL,
FloorNo int NULL,
fptr01 int NULL,
fptr02 int NULL,
front int NULL,
intint numeric(15,0) NULL,
[left] int NULL,
lmtear numeric(15,0) NULL,
lmtfld numeric(15,0) NULL,
lmthal numeric(15,0) NULL,
lmtice numeric(15,0) NULL,
lmtlan numeric(15,0) NULL,
lmtrain numeric(15,0) NULL,
lmtriot numeric(15,0) NULL,
lmtsea numeric(15,0) NULL,
lmtsub numeric(15,0) NULL,
lmttor numeric(15,0) NULL,
lmttsu numeric(15,0) NULL,
lmttyp numeric(15,0) NULL,
lmtvol numeric(15,0) NULL,
lmtwil numeric(15,0) NULL,
lmtwin numeric(15,0) NULL,
locn1 varchar(160) NULL,
locn2 varchar(160) NULL,
locn3 varchar(160) NULL,
locn4 varchar(160) NULL,
lowflo int NULL,
nohong int NULL,
occlim varchar(4) NULL,
occupn varchar(24) NULL,
occupy varchar(160) NULL,
ownten varchar(4) NULL,
pcrisk varchar(32) NULL,
pda numeric(15,0) NULL,
pdfa numeric(15,0) NULL,
pdfp int NULL,
pdlsa numeric(15,0) NULL,
pdlsp int NULL,
pdp int NULL,
pdta numeric(15,0) NULL,
pdtp int NULL,
pdwa numeric(15,0) NULL,
pdwp int NULL,
policy varchar(64) NULL,
rear int NULL,
rencnt int NULL,
[right] int NULL,
riskgp int NULL,
riskno int NULL,
rmscom bit NULL,
rmsdat date NULL,
rmsdis date NULL,
roof varchar(80) NULL,
storey varchar(28) NULL,
tda numeric(15,0) NULL,
tdfa numeric(15,0) NULL,
wall varchar(80) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

        --
        -- Before merging aw_stg data into aw_src, mark the deleted_flag and dates to match
        -- the parent record in uwm100.
        --
        UPDATE target
        SET target.deleted_flag = u100.deleted_flag
        , target.modify_datetime = u100.modify_datetime
        , target.end_datetime = u100.end_datetime
        FROM aw_src.premium_hongkong.uwm304 target
        JOIN aw_src.premium_hongkong.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        SELECT @RowsDeleted = @@ROWCOUNT
        
			   MERGE aw_src.premium_hongkong.uwm304 target
            USING 
            ( SELECT area, beam, bidf, bidt, bptr01, bptr02, clatch, constr, distct, endcnt, extsc, extss, extuc, extus, floor, FloorNo, fptr01, fptr02, front, intint, [left], lmtear, lmtfld, lmthal, lmtice, lmtlan, lmtrain, lmtriot, lmtsea, lmtsub, lmttor, lmttsu, lmttyp, lmtvol, lmtwil, lmtwin, locn1, locn2, locn3, locn4, lowflo, nohong, occlim, occupn, occupy, ownten, pcrisk, pda, pdfa, pdfp, pdlsa, pdlsp, pdp, pdta, pdtp, pdwa, pdwp, REPLACE(policy, ' ', '') AS policy, rear, rencnt, [right], riskgp, riskno, rmscom, rmsdat, rmsdis, roof, storey, tda, tdfa, wall
              FROM aw_stg.premium_hongkong.uwm304_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE

            OUTPUT $Action Action_Out, src.area, src.beam, src.bidf, src.bidt, src.bptr01, src.bptr02, src.clatch, src.constr, src.distct, src.endcnt, src.extsc, src.extss, src.extuc, src.extus, src.floor, src.FloorNo, src.fptr01, src.fptr02, src.front, src.intint, src.[left], src.lmtear, src.lmtfld, src.lmthal, src.lmtice, src.lmtlan, src.lmtrain, src.lmtriot, src.lmtsea, src.lmtsub, src.lmttor, src.lmttsu, src.lmttyp, src.lmtvol, src.lmtwil, src.lmtwin, src.locn1, src.locn2, src.locn3, src.locn4, src.lowflo, src.nohong, src.occlim, src.occupn, src.occupy, src.ownten, src.pcrisk, src.pda, src.pdfa, src.pdfp, src.pdlsa, src.pdlsp, src.pdp, src.pdta, src.pdtp, src.pdwa, src.pdwp, src.policy, src.rear, src.rencnt, src.[right], src.riskgp, src.riskno, src.rmscom, src.rmsdat, src.rmsdis, src.roof, src.storey, src.tda, src.tdfa, src.wall
            INTO ##temp_uwm304_merge_output;
 
            INSERT INTO aw_src.premium_hongkong.uwm304 ( area, beam, bidf, bidt, bptr01, bptr02, clatch, constr, distct, endcnt, extsc, extss, extuc, extus, floor, FloorNo, fptr01, fptr02, front, intint, [left], lmtear, lmtfld, lmthal, lmtice, lmtlan, lmtrain, lmtriot, lmtsea, lmtsub, lmttor, lmttsu, lmttyp, lmtvol, lmtwil, lmtwin, locn1, locn2, locn3, locn4, lowflo, nohong, occlim, occupn, occupy, ownten, pcrisk, pda, pdfa, pdfp, pdlsa, pdlsp, pdp, pdta, pdtp, pdwa, pdwp, policy, rear, rencnt, [right], riskgp, riskno, rmscom, rmsdat, rmsdis, roof, storey, tda, tdfa, wall
			        )
            SELECT src.area, src.beam, src.bidf, src.bidt, src.bptr01, src.bptr02, src.clatch, src.constr, src.distct, src.endcnt, src.extsc, src.extss, src.extuc, src.extus, src.floor, src.FloorNo, src.fptr01, src.fptr02, src.front, src.intint, src.[left], src.lmtear, src.lmtfld, src.lmthal, src.lmtice, src.lmtlan, src.lmtrain, src.lmtriot, src.lmtsea, src.lmtsub, src.lmttor, src.lmttsu, src.lmttyp, src.lmtvol, src.lmtwil, src.lmtwin, src.locn1, src.locn2, src.locn3, src.locn4, src.lowflo, src.nohong, src.occlim, src.occupn, src.occupy, src.ownten, src.pcrisk, src.pda, src.pdfa, src.pdfp, src.pdlsa, src.pdlsp, src.pdp, src.pdta, src.pdtp, src.pdwa, src.pdwp, REPLACE(src.policy, ' ', '') AS policy, src.rear, src.rencnt, src.[right], src.riskgp, src.riskno, src.rmscom, src.rmsdat, src.rmsdis, src.roof, src.storey, src.tda, src.tdfa, src.wall
            FROM aw_stg.premium_hongkong.uwm304_Latest src
              
        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm304_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm304_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm304_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm304_merge_output        
        SET @etlControllerComment = @DeleteString + @InsertString + @UpdateString       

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
                      
