-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwd132


--exec aw_Src.premium_labuan.usp_load_uwd132

CREATE PROCEDURE premium_labuan.usp_load_uwd132

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwd132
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
    DECLARE @DeleteString VARCHAR(100)
    DECLARE @InsertString VARCHAR(100)
    DECLARE @UpdateString VARCHAR(100)
    DECLARE @etlControllerComment VARCHAR(255)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

/*
	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwd132_merge_output'))  
      DROP TABLE ##temp_uwd132_merge_output
    
    CREATE TABLE ##temp_uwd132_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bencod varchar(8) NULL,
benvar varchar(120) NULL,
bizpae bit NULL,
bptr bigint NULL,
dl1_c numeric(17,2) NULL,
dl2_c numeric(17,2) NULL,
dl3_c numeric(17,2) NULL,
endcnt int NULL,
fptr bigint NULL,
gap_ae bit NULL,
gap_c numeric(17,2) NULL,
itemno int NULL,
pd_aep varchar(2) NULL,
policy varchar(32) NULL,
prem_c numeric(17,2) NULL,
prmrat numeric(17,2) NULL,
rate numeric(22,7) NULL,
rateae bit NULL,
rencnt int NULL,
riskgp int NULL,
riskno int NULL,
rowid BIGINT NULL
    )
*/
    BEGIN TRY

      BEGIN TRANSACTION 
        DECLARE @stgRowCount INT = 0
        SELECT @stgRowCount = COUNT(*) FROM aw_stg.premium_labuan.uwd132_Latest
        IF (@stgRowCount > 0)--don't truncate aw_src if aw_stg is empty - maybe the load failed
        BEGIN
        
          TRUNCATE TABLE aw_src.premium_labuan.uwd132
        
          INSERT INTO aw_src.premium_labuan.uwd132 (bencod, benvar, bizpae, bptr, dl1_c, dl2_c, dl3_c
          , endcnt, fptr, gap_ae, gap_c, itemno, pd_aep, policy, prem_c
          , prmrat, rate, rateae, rencnt, riskgp, riskno, rowid)
          SELECT bencod, benvar, bizpae, bptr, dl1_c, dl2_c, dl3_c
          , endcnt, fptr, gap_ae, gap_c, itemno, pd_aep, REPLACE(policy, ' ', '') AS policy, prem_c
          , prmrat, rate, rateae, rencnt, riskgp, riskno, rowid      
          FROM aw_stg.premium_labuan.uwd132_Latest
        END
/*
        --
        -- Before merging aw_stg data into aw_src, delete any records that are gone
        -- from uwm100.
        --
        DELETE target
        FROM aw_src.premium_labuan.uwd132 target
        JOIN aw_src.premium_labuan.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag = 1
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@@ROWCOUNT AS VARCHAR) + ', '
			   MERGE aw_src.premium_labuan.uwd132 target
            USING 
            ( SELECT bencod, benvar, bizpae, bptr, dl1_c, dl2_c, dl3_c, endcnt, fptr, gap_ae, gap_c, itemno, pd_aep, REPLACE(policy, ' ', '') AS policy, prem_c, prmrat, rate, rateae, rencnt, riskgp, riskno, rowid
              FROM aw_stg.premium_labuan.uwd132_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt
             AND target.riskgp = src.riskgp AND target.riskno = src.riskno
             AND target.fptr = src.fptr
             AND target.bptr = src.bptr
             AND target.bizpae = src.bizpae
             AND target.itemno = src.itemno
             AND target.rowid = src.rowid
             )
            WHEN NOT MATCHED 
              THEN INSERT ( bencod, benvar, bizpae, bptr, dl1_c, dl2_c, dl3_c, endcnt, fptr, gap_ae, gap_c, itemno, pd_aep, policy, prem_c, prmrat, rate, rateae, rencnt, riskgp, riskno, rowid
			        )
             VALUES ( src.bencod, src.benvar, src.bizpae, src.bptr, src.dl1_c, src.dl2_c, src.dl3_c, src.endcnt, src.fptr, src.gap_ae, src.gap_c, src.itemno, src.pd_aep, src.policy, src.prem_c, src.prmrat, src.rate, src.rateae, src.rencnt, src.riskgp, src.riskno, src.rowid
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bencod = src.bencod,
target.benvar = src.benvar,
target.bizpae = src.bizpae,
target.bptr = src.bptr,
target.dl1_c = src.dl1_c,
target.dl2_c = src.dl2_c,
target.dl3_c = src.dl3_c,
target.endcnt = src.endcnt,
target.fptr = src.fptr,
target.gap_ae = src.gap_ae,
target.gap_c = src.gap_c,
target.itemno = src.itemno,
target.pd_aep = src.pd_aep,
target.policy = src.policy,
target.prem_c = src.prem_c,
target.prmrat = src.prmrat,
target.rate = src.rate,
target.rateae = src.rateae,
target.rencnt = src.rencnt,
target.riskgp = src.riskgp,
target.riskno = src.riskno,
target.rowid = src.rowid

            OUTPUT $Action Action_Out, src.bencod, src.benvar, src.bizpae, src.bptr, src.dl1_c, src.dl2_c, src.dl3_c, src.endcnt, src.fptr, src.gap_ae, src.gap_c, src.itemno, src.pd_aep, src.policy, src.prem_c, src.prmrat, src.rate, src.rateae, src.rencnt, src.riskgp, src.riskno, src.rowid
            INTO ##temp_uwd132_merge_output;
 
        /*Gather info for etl_controller*/
        SELECT @InsertString = 'Rows inserted: ' +  CAST(COUNT(*) AS VARCHAR) + ', '
        FROM ##temp_uwd132_merge_output WHERE MergeAction = 'INSERT'
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwd132_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwd132_merge_output        
        SET @etlControllerComment = @DeleteString + @InsertString + @UpdateString       
*/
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
                      
