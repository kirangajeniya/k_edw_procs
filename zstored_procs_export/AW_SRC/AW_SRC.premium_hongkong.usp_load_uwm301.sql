-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm301


--exec aw_Src.premium_hongkong.usp_load_uwm301

CREATE PROCEDURE premium_hongkong.usp_load_uwm301

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm301
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  01/12/2016  Robert Mc Gonigle  Initial creation.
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm301_merge_output'))  
      DROP TABLE ##temp_uwm301_merge_output
    
    CREATE TABLE ##temp_uwm301_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    act_ae bit NULL,
actprm numeric(17,2) NULL,
body varchar(60) NULL,
cert varchar(32) NULL,
cha_no varchar(80) NULL,
claimed varchar(2) NULL,
cocae bit NULL,
cocno int NULL,
colour varchar(60) NULL,
covcod varchar(4) NULL,
deprate numeric(10,2) NULL,
driage varchar(200) NULL,
dridip varchar(120) NULL,
driexp varchar(200) NULL,
driicno varchar(100) NULL,
drinam varchar(100) NULL,
driocc varchar(100) NULL,
endcnt int NULL,
eng_no varchar(80) NULL,
engine int NULL,
est_val numeric(34,2) NULL,
est_year int NULL,
ex_comp numeric(34,2) NULL,
ex_inexp_drv numeric(34,2) NULL,
ex_parking numeric(34,2) NULL,
ex_theft numeric(34,2) NULL,
ex_third numeric(34,2) NULL,
ex_unn_drv numeric(34,2) NULL,
ex_young_drv numeric(34,2) NULL,
itemno int NULL,
logbok varchar(32) NULL,
marsts varchar(80) NULL,
modcod varchar(16) NULL,
moddes varchar(160) NULL,
nation varchar(200) NULL,
ncbper numeric(17,2) NULL,
ncbyrs int NULL,
occ_c varchar(16) NULL,
park_loc varchar(12) NULL,
policy varchar(64) NULL,
pt_deduct varchar(8) NULL,
pt_high varchar(8) NULL,
rencnt int NULL,
riskgp int NULL,
riskno int NULL,
seats int NULL,
sex varchar(80) NULL,
sg_cod varchar(8) NULL,
tariff varchar(4) NULL,
tons numeric(17,2) NULL,
tp_ae bit NULL,
tpprm numeric(17,2) NULL,
trareg varchar(40) NULL,
upddat date NULL,
vehgrp varchar(4) NULL,
vehreg varchar(40) NULL,
vehuse varchar(4) NULL,
yrmanu int NULL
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
        FROM aw_src.premium_hongkong.uwm301 target
        JOIN aw_src.premium_hongkong.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        SELECT @RowsDeleted = @@ROWCOUNT
			   MERGE aw_src.premium_hongkong.uwm301 target
            USING 
            ( SELECT act_ae, actprm, body, cert, cha_no, claimed, cocae, cocno, colour, covcod, deprate, driage, dridip, driexp, driicno, drinam, driocc, endcnt, eng_no, engine, est_val, est_year, ex_comp, ex_inexp_drv, ex_parking, ex_theft, ex_third, ex_unn_drv, ex_young_drv, itemno, logbok, marsts, modcod, moddes, nation, ncbper, ncbyrs, occ_c, park_loc, policy, pt_deduct, pt_high, rencnt, riskgp, riskno, seats, sex, sg_cod, tariff, tons, tp_ae, tpprm, trareg, upddat, vehgrp, vehreg, vehuse, yrmanu
              FROM aw_stg.premium_hongkong.uwm301_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE

            OUTPUT $Action Action_Out, src.act_ae, src.actprm, src.body, src.cert, src.cha_no, src.claimed, src.cocae, src.cocno, src.colour, src.covcod, src.deprate, src.driage, src.dridip, src.driexp, src.driicno, src.drinam, src.driocc, src.endcnt, src.eng_no, src.engine, src.est_val, src.est_year, src.ex_comp, src.ex_inexp_drv, src.ex_parking, src.ex_theft, src.ex_third, src.ex_unn_drv, src.ex_young_drv, src.itemno, src.logbok, src.marsts, src.modcod, src.moddes, src.nation, src.ncbper, src.ncbyrs, src.occ_c, src.park_loc, src.policy, src.pt_deduct, src.pt_high, src.rencnt, src.riskgp, src.riskno, src.seats, src.sex, src.sg_cod, src.tariff, src.tons, src.tp_ae, src.tpprm, src.trareg, src.upddat, src.vehgrp, src.vehreg, src.vehuse, src.yrmanu
            INTO ##temp_uwm301_merge_output;
 
            INSERT INTO aw_src.premium_hongkong.uwm301 ( act_ae, actprm, body, cert, cha_no, claimed, cocae, cocno, colour, covcod, deprate, driage, dridip, driexp, driicno, drinam, driocc, endcnt, eng_no, engine, est_val, est_year, ex_comp, ex_inexp_drv, ex_parking, ex_theft, ex_third, ex_unn_drv, ex_young_drv, itemno, logbok, marsts, modcod, moddes, nation, ncbper, ncbyrs, occ_c, park_loc, policy, pt_deduct, pt_high, rencnt, riskgp, riskno, seats, sex, sg_cod, tariff, tons, tp_ae, tpprm, trareg, upddat, vehgrp, vehreg, vehuse, yrmanu )
            SELECT src.act_ae, src.actprm, src.body, src.cert, src.cha_no, src.claimed, src.cocae, src.cocno, src.colour, src.covcod, src.deprate, src.driage, src.dridip, src.driexp, src.driicno, src.drinam, src.driocc, src.endcnt, src.eng_no, src.engine, src.est_val, src.est_year, src.ex_comp, src.ex_inexp_drv, src.ex_parking, src.ex_theft, src.ex_third, src.ex_unn_drv, src.ex_young_drv, src.itemno, src.logbok, src.marsts, src.modcod, src.moddes, src.nation, src.ncbper, src.ncbyrs, src.occ_c, src.park_loc, REPLACE(src.policy, ' ', '') AS policy, src.pt_deduct, src.pt_high, src.rencnt, src.riskgp, src.riskno, src.seats, src.sex, src.sg_cod, src.tariff, src.tons, src.tp_ae, src.tpprm, src.trareg, src.upddat, src.vehgrp, src.vehreg, src.vehuse, src.yrmanu
            FROM aw_stg.premium_hongkong.uwm301_Latest src
              
        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm301_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm301_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm301_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm301_merge_output        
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
                      
