-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwm130


--exec aw_Src.premium_labuan.usp_load_uwm130

CREATE PROCEDURE premium_labuan.usp_load_uwm130

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwm130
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm130_merge_output'))  
      DROP TABLE ##temp_uwm130_merge_output
    
    CREATE TABLE ##temp_uwm130_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bptr01 bigint NULL,
bptr02 bigint NULL,
bptr03 bigint NULL,
bptr04 bigint NULL,
bptr05 bigint NULL,
descry varchar(92) NULL,
dl1per numeric(18,3) NULL,
dl2per numeric(18,3) NULL,
dl3per numeric(18,3) NULL,
emlor int NULL,
endcnt int NULL,
fptr01 bigint NULL,
fptr02 bigint NULL,
fptr03 bigint NULL,
fptr04 bigint NULL,
fptr05 bigint NULL,
i_text varchar(6) NULL,
insurd varchar(2) NULL,
itemno int NULL,
itmdel bit NULL,
[ncb%] numeric(17,2) NULL,
[ncb%ae] bit NULL,
ncbamt numeric(17,2) NULL,
ncbamtae bit NULL,
ncbper numeric(17,2) NULL,
number int NULL,
policy varchar(32) NULL,
[prvncb%] numeric(17,2) NULL,
prvncbamt numeric(17,2) NULL,
prvuom1 numeric(17,2) NULL,
rencnt int NULL,
riskgp int NULL,
riskno int NULL,
styp20 varchar(320) NULL,
sval20 varchar(320) NULL,
uom1_c varchar(4) NULL,
uom1_u varchar(2) NULL,
uom1_v numeric(17,2) NULL,
uom2_c varchar(4) NULL,
uom2_u varchar(2) NULL,
uom2_v numeric(17,2) NULL,
uom3_c varchar(4) NULL,
uom3_u varchar(2) NULL,
uom3_v numeric(17,2) NULL,
uom4_c varchar(4) NULL,
uom4_u varchar(2) NULL,
uom4_v numeric(17,2) NULL,
uom5_c varchar(4) NULL,
uom5_u varchar(2) NULL,
uom5_v numeric(17,2) NULL,
uom6_c varchar(4) NULL,
uom6_u varchar(2) NULL,
uom6_v numeric(17,2) NULL,
uom7_c varchar(4) NULL,
uom7_u varchar(2) NULL,
uom7_v numeric(17,2) NULL,
uplif1 numeric(17,2) NULL,
uplif2 numeric(17,2) NULL,
uplif3 numeric(17,2) NULL,
uplif4 numeric(17,2) NULL,
uplif5 numeric(17,2) NULL,
uplif6 numeric(17,2) NULL,
uplif7 numeric(17,2) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 

            TRUNCATE TABLE aw_src.premium_labuan.uwm130

            INSERT INTO aw_src.premium_labuan.uwm130 ( bptr01, bptr02, bptr03, bptr04, bptr05, descry, dl1per
              , dl2per, dl3per, emlor, endcnt, fptr01, fptr02, fptr03, fptr04, fptr05
              , i_text, insurd, itemno, itmdel, [ncb%], [ncb%ae], ncbamt, ncbamtae
              , ncbper, number, policy, [prvncb%], prvncbamt, prvuom1, rencnt
              , riskgp, riskno, styp20, sval20, uom1_c, uom1_u, uom1_v, uom2_c
              , uom2_u, uom2_v, uom3_c, uom3_u, uom3_v, uom4_c, uom4_u, uom4_v
              , uom5_c, uom5_u, uom5_v, uom6_c, uom6_u, uom6_v, uom7_c, uom7_u
              , uom7_v, uplif1, uplif2, uplif3, uplif4, uplif5, uplif6, uplif7 )
            SELECT src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr05, src.descry
             , src.dl1per, src.dl2per, src.dl3per, src.emlor, src.endcnt, src.fptr01
             , src.fptr02, src.fptr03, src.fptr04, src.fptr05, src.i_text, src.insurd
             , src.itemno, src.itmdel, src.[ncb%], src.[ncb%ae], src.ncbamt, src.ncbamtae
             , src.ncbper, src.number, REPLACE(src.policy, ' ', '') AS policy, src.[prvncb%], src.prvncbamt, src.prvuom1
             , src.rencnt, src.riskgp, src.riskno, src.styp20, src.sval20, src.uom1_c
             , src.uom1_u, src.uom1_v, src.uom2_c, src.uom2_u, src.uom2_v, src.uom3_c
             , src.uom3_u, src.uom3_v, src.uom4_c, src.uom4_u, src.uom4_v, src.uom5_c
             , src.uom5_u, src.uom5_v, src.uom6_c, src.uom6_u, src.uom6_v, src.uom7_c
             , src.uom7_u, src.uom7_v, src.uplif1
             , src.uplif2, src.uplif3, src.uplif4, src.uplif5, src.uplif6, src.uplif7
            FROM aw_stg.premium_labuan.uwm130_Latest src

/*            
        --
        -- Before merging aw_stg data into aw_src, mark the deleted_flag and dates to match
        -- the parent record in uwm100.
        --
        UPDATE target
        SET target.deleted_flag = u100.deleted_flag
        , target.modify_datetime = u100.modify_datetime
        , target.end_datetime = u100.end_datetime
        FROM aw_src.premium_labuan.uwm130 target
        JOIN aw_src.premium_labuan.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        SELECT @RowsDeleted = @@ROWCOUNT
			   MERGE aw_src.premium_labuan.uwm130 target
            USING 
            ( SELECT bptr01, bptr02, bptr03, bptr04, bptr05, descry, dl1per, dl2per
            , dl3per, emlor, endcnt, fptr01, fptr02, fptr03, fptr04, fptr05, i_text
            , insurd, itemno, itmdel, [ncb%], [ncb%ae], ncbamt, ncbamtae, ncbper
            , number, REPLACE(policy, ' ', '') AS policy, [prvncb%], prvncbamt, prvuom1, rencnt, riskgp, riskno
            , styp20, sval20, uom1_c, uom1_u, uom1_v, uom2_c, uom2_u, uom2_v
            , uom3_c, uom3_u, uom3_v, uom4_c, uom4_u, uom4_v, uom5_c, uom5_u
            , uom5_v, uom6_c, uom6_u, uom6_v, uom7_c, uom7_u, uom7_v, uplif1
            , uplif2, uplif3, uplif4, uplif5, uplif6, uplif7
              FROM aw_stg.premium_labuan.uwm130_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE  -- a new set of records (based on the composite key) should overwrite the existing set entirely

            OUTPUT $Action Action_Out, src.bptr01, src.bptr02, src.bptr03, src.bptr04
            , src.bptr05, src.descry, src.dl1per, src.dl2per, src.dl3per, src.emlor
            , src.endcnt, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr05
            , src.i_text, src.insurd, src.itemno, src.itmdel, src.[ncb%], src.[ncb%ae]
            , src.ncbamt, src.ncbamtae, src.ncbper, src.number, src.policy, src.[prvncb%]
            , src.prvncbamt, src.prvuom1, src.rencnt, src.riskgp, src.riskno, src.styp20
            , src.sval20, src.uom1_c, src.uom1_u, src.uom1_v, src.uom2_c, src.uom2_u
            , src.uom2_v, src.uom3_c, src.uom3_u, src.uom3_v, src.uom4_c, src.uom4_u
            , src.uom4_v, src.uom5_c, src.uom5_u, src.uom5_v, src.uom6_c, src.uom6_u
            , src.uom6_v, src.uom7_c, src.uom7_u, src.uom7_v, src.uplif1
            , src.uplif2, src.uplif3, src.uplif4, src.uplif5, src.uplif6, src.uplif7
            INTO ##temp_uwm130_merge_output;
 
            --Insert new version of existing records - this is more accurate then an update, which can leave records
            --that are gone from source
            INSERT INTO aw_src.premium_labuan.uwm130 ( bptr01, bptr02, bptr03, bptr04, bptr05, descry, dl1per
              , dl2per, dl3per, emlor, endcnt, fptr01, fptr02, fptr03, fptr04, fptr05
              , i_text, insurd, itemno, itmdel, [ncb%], [ncb%ae], ncbamt, ncbamtae
              , ncbper, number, policy, [prvncb%], prvncbamt, prvuom1, rencnt
              , riskgp, riskno, styp20, sval20, uom1_c, uom1_u, uom1_v, uom2_c
              , uom2_u, uom2_v, uom3_c, uom3_u, uom3_v, uom4_c, uom4_u, uom4_v
              , uom5_c, uom5_u, uom5_v, uom6_c, uom6_u, uom6_v, uom7_c, uom7_u
              , uom7_v, uplif1, uplif2, uplif3, uplif4, uplif5, uplif6, uplif7 )
            SELECT src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr05, src.descry
             , src.dl1per, src.dl2per, src.dl3per, src.emlor, src.endcnt, src.fptr01
             , src.fptr02, src.fptr03, src.fptr04, src.fptr05, src.i_text, src.insurd
             , src.itemno, src.itmdel, src.[ncb%], src.[ncb%ae], src.ncbamt, src.ncbamtae
             , src.ncbper, src.number, REPLACE(src.policy, ' ', '') AS policy, src.[prvncb%], src.prvncbamt, src.prvuom1
             , src.rencnt, src.riskgp, src.riskno, src.styp20, src.sval20, src.uom1_c
             , src.uom1_u, src.uom1_v, src.uom2_c, src.uom2_u, src.uom2_v, src.uom3_c
             , src.uom3_u, src.uom3_v, src.uom4_c, src.uom4_u, src.uom4_v, src.uom5_c
             , src.uom5_u, src.uom5_v, src.uom6_c, src.uom6_u, src.uom6_v, src.uom7_c
             , src.uom7_u, src.uom7_v, src.uplif1
             , src.uplif2, src.uplif3, src.uplif4, src.uplif5, src.uplif6, src.uplif7
            FROM aw_stg.premium_labuan.uwm130_Latest src

        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm130_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm130_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '
                
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm130_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm130_merge_output        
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
                      
