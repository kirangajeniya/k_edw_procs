-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwm304


--exec aw_Src.premium_labuan.usp_load_uwm304

CREATE PROCEDURE premium_labuan.usp_load_uwm304

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwm304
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
  **    08/09/2016  Robert Mc Gonigle  Revised delete code to handle 'unreleased'
  **                                   policies.
  **                                   AccuRev 2746. INC0309586, CCB #7434.
  **    04/01/2017  Robert Mc Gonigle  Made import full truncate and reload.
  **                                   AccuRev 3158. INC0342901, CCB #7978.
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

/*
	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm304_merge_output'))  
      DROP TABLE ##temp_uwm304_merge_output
    
    CREATE TABLE ##temp_uwm304_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    acno varchar(14) NULL,
[AREA] varchar(14) NULL,
beam varchar(30) NULL,
bptr01 bigint NULL,
bptr02 bigint NULL,
clatch varchar(40) NULL,
constr varchar(4) NULL,
distct varchar(8) NULL,
endcnt int NULL,
[FLOOR] varchar(30) NULL,
fptr01 bigint NULL,
fptr02 bigint NULL,
front int NULL,
ind_period varchar(40) NULL,
[LEFT] int NULL,
locn1 varchar(80) NULL,
locn2 varchar(80) NULL,
locn3 varchar(80) NULL,
locn4 varchar(80) NULL,
nohong int NULL,
occlim varchar(2) NULL,
occupn varchar(12) NULL,
occupy varchar(80) NULL,
OCCUPY1 varchar(16) NULL,
ownten varchar(2) NULL,
pcrisk varchar(16) NULL,
policy varchar(32) NULL,
rear int NULL,
rencnt int NULL,
[RIGHT] int NULL,
riskgp int NULL,
riskno int NULL,
roof varchar(40) NULL,
storey varchar(14) NULL,
wall varchar(40) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 

            TRUNCATE TABLE aw_src.premium_labuan.uwm304
            
            INSERT INTO aw_src.premium_labuan.uwm304 ( acno, [AREA], beam, bptr01, bptr02, clatch, constr, distct
              , endcnt, [FLOOR], fptr01, fptr02, front, ind_period, [LEFT], locn1, locn2
              , locn3, locn4, nohong, occlim, occupn, occupy, OCCUPY1, ownten, pcrisk
              , policy, rear, rencnt, [RIGHT], riskgp, riskno, roof, storey, wall )
            SELECT src.acno, src.[AREA], src.beam, src.bptr01, src.bptr02, src.clatch, src.constr, src.distct, src.endcnt, src.[FLOOR], src.fptr01, src.fptr02, src.front, src.ind_period, src.[LEFT], src.locn1, src.locn2, src.locn3, src.locn4, src.nohong, src.occlim, src.occupn, src.occupy, src.OCCUPY1, src.ownten, src.pcrisk, REPLACE(src.policy, ' ', '') AS policy, src.rear, src.rencnt, src.[RIGHT], src.riskgp, src.riskno, src.roof, src.storey, src.wall
            FROM aw_stg.premium_labuan.uwm304_Latest src
            
/*
        --
        -- Before merging aw_stg data into aw_src, mark the deleted_flag and dates to match
        -- the parent record in uwm100.
        --
        UPDATE target
        SET target.deleted_flag = u100.deleted_flag
        , target.modify_datetime = u100.modify_datetime
        , target.end_datetime = u100.end_datetime
        FROM aw_src.premium_labuan.uwm304 target
        JOIN aw_src.premium_labuan.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        
        SELECT @RowsDeleted = @@ROWCOUNT
        
			   MERGE aw_src.premium_labuan.uwm304 target
            USING 
            ( SELECT acno, [AREA], beam, bptr01, bptr02, clatch, constr, distct, endcnt
            , [FLOOR], fptr01, fptr02, front, ind_period, [LEFT], locn1, locn2, locn3
            , locn4, nohong, occlim, occupn, occupy, OCCUPY1, ownten, pcrisk, REPLACE(policy, ' ', '') AS policy
            , rear, rencnt, [RIGHT], riskgp, riskno, roof, storey, wall
              FROM aw_stg.premium_labuan.uwm304_Latest
              --SELECT * FROM aw_src.premium_labuan.uwm304
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )
            
            WHEN MATCHED
              THEN DELETE

            OUTPUT $Action Action_Out, src.acno, src.[AREA], src.beam, src.bptr01, src.bptr02, src.clatch, src.constr, src.distct, src.endcnt, src.[FLOOR], src.fptr01, src.fptr02, src.front, src.ind_period, src.[LEFT], src.locn1, src.locn2, src.locn3, src.locn4, src.nohong, src.occlim, src.occupn, src.occupy, src.OCCUPY1, src.ownten, src.pcrisk, src.policy, src.rear, src.rencnt, src.[RIGHT], src.riskgp, src.riskno, src.roof, src.storey, src.wall
            INTO ##temp_uwm304_merge_output;
 
            INSERT INTO aw_src.premium_labuan.uwm304 ( acno, [AREA], beam, bptr01, bptr02, clatch, constr, distct
              , endcnt, [FLOOR], fptr01, fptr02, front, ind_period, [LEFT], locn1, locn2
              , locn3, locn4, nohong, occlim, occupn, occupy, OCCUPY1, ownten, pcrisk
              , policy, rear, rencnt, [RIGHT], riskgp, riskno, roof, storey, wall )
            SELECT src.acno, src.[AREA], src.beam, src.bptr01, src.bptr02, src.clatch, src.constr, src.distct, src.endcnt, src.[FLOOR], src.fptr01, src.fptr02, src.front, src.ind_period, src.[LEFT], src.locn1, src.locn2, src.locn3, src.locn4, src.nohong, src.occlim, src.occupn, src.occupy, src.OCCUPY1, src.ownten, src.pcrisk, REPLACE(src.policy, ' ', '') AS policy, src.rear, src.rencnt, src.[RIGHT], src.riskgp, src.riskno, src.roof, src.storey, src.wall
            FROM aw_stg.premium_labuan.uwm304_Latest src
            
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

*/
        SELECT @vn_rows_processed = @@ROWCOUNT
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
                      
