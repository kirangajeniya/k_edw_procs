-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwd141


--exec aw_Src.premium_labuan.usp_load_uwd141

CREATE PROCEDURE premium_labuan.usp_load_uwd141

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwd141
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwd141_merge_output'))  
      DROP TABLE ##temp_uwd141_merge_output
    
    CREATE TABLE ##temp_uwd141_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    blok_n varchar(12) NULL,
bptr int NULL,
cptadd decimal NULL,
dist_n varchar(4) NULL,
effdat datetime NULL,
emlper decimal NULL,
endcnt int NULL,
expdat datetime NULL,
fptr int NULL,
latude decimal NULL,
lotude decimal NULL,
policy varchar(32) NULL,
prov_n varchar(4) NULL,
rencnt int NULL,
riskgp int NULL,
riskno int NULL,
sisub decimal NULL,
sublmt decimal NULL,
rowid BIGINT NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 
        
        TRUNCATE TABLE aw_src.premium_labuan.uwd141
        
        INSERT INTO aw_src.premium_labuan.uwd141 (blok_n, bptr, cptadd, dist_n, effdat, emlper, endcnt, expdat, fptr, latude, lotude
        , policy, prov_n, rencnt, riskgp, riskno, sisub, sublmt, rowid)
        SELECT blok_n, bptr, cptadd, dist_n, effdat, emlper, endcnt, expdat, fptr, latude, lotude
        , REPLACE(policy, ' ', '') AS policy, prov_n, rencnt, riskgp, riskno, sisub, sublmt, rowid
        FROM aw_stg.premium_labuan.uwd141_Latest
              
        /*      
        --
        -- Before merging aw_stg data into aw_src, delete any records that are gone
        -- from uwm100.
        --
        --SELECT u141.policy, u141.rencnt, u141.endcnt, u141.riskgp, u141.riskno
        DELETE target
        FROM aw_src.premium_labuan.uwd141 target
        JOIN aw_src.premium_labuan.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag = 1
        
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@@ROWCOUNT AS VARCHAR) + ', '
			   MERGE aw_src.premium_labuan.uwd141 target
            USING 
            ( SELECT blok_n, bptr, cptadd, dist_n, effdat, emlper, endcnt, expdat, fptr, latude, lotude, REPLACE(policy, ' ', '') AS policy, prov_n, rencnt, riskgp, riskno, sisub, sublmt, rowid
              FROM aw_stg.premium_labuan.uwd141_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt
             AND target.dist_n = src.dist_n
             AND target.blok_n = src.blok_n
             AND target.riskgp = src.riskgp
             AND target.riskno = src.riskno
             AND target.prov_n = src.prov_n
             )
            WHEN NOT MATCHED 
              THEN INSERT ( blok_n, bptr, cptadd, dist_n, effdat, emlper, endcnt, expdat, fptr, latude, lotude, policy, prov_n, rencnt, riskgp, riskno, sisub, sublmt, rowid
			        )
             VALUES ( src.blok_n, src.bptr, src.cptadd, src.dist_n, src.effdat, src.emlper, src.endcnt, src.expdat, src.fptr, src.latude, src.lotude, src.policy, src.prov_n, src.rencnt, src.riskgp, src.riskno, src.sisub, src.sublmt, src.rowid
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.blok_n = src.blok_n,
target.bptr = src.bptr,
target.cptadd = src.cptadd,
target.dist_n = src.dist_n,
target.effdat = src.effdat,
target.emlper = src.emlper,
target.endcnt = src.endcnt,
target.expdat = src.expdat,
target.fptr = src.fptr,
target.latude = src.latude,
target.lotude = src.lotude,
target.policy = src.policy,
target.prov_n = src.prov_n,
target.rencnt = src.rencnt,
target.riskgp = src.riskgp,
target.riskno = src.riskno,
target.sisub = src.sisub,
target.sublmt = src.sublmt,
target.rowid = src.rowid

            OUTPUT $Action Action_Out, src.blok_n, src.bptr, src.cptadd, src.dist_n, src.effdat, src.emlper, src.endcnt, src.expdat, src.fptr, src.latude, src.lotude, src.policy, src.prov_n, src.rencnt, src.riskgp, src.riskno, src.sisub, src.sublmt, src.rowid
            INTO ##temp_uwd141_merge_output;
 
        /*Gather info for etl_controller*/
        SELECT @InsertString = 'Rows inserted: ' +  CAST(COUNT(*) AS VARCHAR) + ', '
        FROM ##temp_uwd141_merge_output WHERE MergeAction = 'INSERT'
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwd141_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwd141_merge_output        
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
                      
