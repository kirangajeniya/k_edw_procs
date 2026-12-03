-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwm120


--exec aw_Src.premium_labuan.usp_load_uwm120

CREATE PROCEDURE premium_labuan.usp_load_uwm120

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwm120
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
  **    24/04/2020  Punna Reddy        Include Rd1,Rd2 columns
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm120_merge_output'))  
      DROP TABLE ##temp_uwm120_merge_output
    
    CREATE TABLE ##temp_uwm120_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bptr01 bigint NULL,
bptr02 bigint NULL,
bptr03 bigint NULL,
bptr04 bigint NULL,
bptr08 bigint NULL,
bptr09 bigint NULL,
bptr10 bigint NULL,
class varchar(8) NULL,
com1_r numeric(17,2) NULL,
com1ae bit NULL,
com1p numeric(18,3) NULL,
com2_r numeric(17,2) NULL,
com2ae bit NULL,
com2p numeric(18,3) NULL,
com3_r numeric(17,2) NULL,
com3ae bit NULL,
com3p numeric(18,3) NULL,
com4_r numeric(17,2) NULL,
com4ae bit NULL,
com4p numeric(18,3) NULL,
comco numeric(17,2) NULL,
comfac numeric(17,2) NULL,
comi_r numeric(17,2) NULL,
comip numeric(18,3) NULL,
como_r numeric(17,2) NULL,
comop numeric(18,3) NULL,
comqs numeric(17,2) NULL,
comst numeric(17,2) NULL,
comtty numeric(17,2) NULL,
dl1_r numeric(17,2) NULL,
dl2_r numeric(17,2) NULL,
dl3_r numeric(17,2) NULL,
endcnt int NULL,
feeae bit NULL,
fptr01 bigint NULL,
fptr02 bigint NULL,
fptr03 bigint NULL,
fptr04 bigint NULL,
fptr08 bigint NULL,
fptr09 bigint NULL,
fptr10 bigint NULL,
gap_r numeric(17,2) NULL,
lives int NULL,
pdco numeric(17,2) NULL,
pdfac numeric(17,2) NULL,
pdqs numeric(17,2) NULL,
pdst numeric(17,2) NULL,
pdtty numeric(17,2) NULL,
per1ae bit NULL,
per2ae bit NULL,
per3ae bit NULL,
per4ae bit NULL,
policy varchar(32) NULL,
prem_r numeric(17,2) NULL,
r_text varchar(6) NULL,
rencnt int NULL,
rfee_r numeric(17,2) NULL,
riskgp int NULL,
riskno int NULL,
rskdel bit NULL,
rstp_r numeric(17,2) NULL,
rtax_r numeric(17,2) NULL,
sico numeric(17,2) NULL,
sicurr varchar(6) NULL,
siexch numeric(22,7) NULL,
sifac numeric(17,2) NULL,
sigr numeric(17,2) NULL,
siqs numeric(17,2) NULL,
sist numeric(17,2) NULL,
sitty numeric(17,2) NULL,
stmpae bit NULL,
styp20 varchar(160) NULL,
sval20 varchar(160) NULL,
taxae bit NULL,
tprem_r numeric(17,2) NULL,
  prfcde varchar(10) NULL,
    Overwrite BIT NULL,
    usrido varchar(12) NULL,
  ovrdat date NULL,
  ovrtim varchar(16) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 

            TRUNCATE TABLE aw_src.premium_labuan.uwm120
            
            INSERT INTO aw_src.premium_labuan.uwm120 ( bptr01, bptr02, bptr03, bptr04, bptr08, bptr09, bptr10, class, com1_r, com1ae, com1p, com2_r, com2ae, com2p, com3_r
              , com3ae, com3p, com4_r, com4ae, com4p, comco, comfac, comi_r, comip, como_r, comop, comqs, comst, comtty, dl1_r, dl2_r
              , dl3_r, endcnt, feeae, fptr01, fptr02, fptr03, fptr04, fptr08, fptr09, fptr10, gap_r, lives, pdco, pdfac, pdqs, pdst
              , pdtty, per1ae, per2ae, per3ae, per4ae, policy, prem_r, r_text, rencnt, rfee_r, riskgp, riskno, rskdel, rstp_r, rtax_r
              , sico, sicurr, siexch, sifac, sigr, siqs, sist, sitty, stmpae, styp20, sval20, taxae, tprem_r, prfcde, Overwrite, usrido
              , ovrdat, ovrtim,rd1,rd2 )
            SELECT src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr08, src.bptr09, src.bptr10, src.class, src.com1_r
             , src.com1ae, src.com1p, src.com2_r, src.com2ae, src.com2p, src.com3_r, src.com3ae, src.com3p, src.com4_r, src.com4ae
             , src.com4p, src.comco, src.comfac, src.comi_r, src.comip, src.como_r, src.comop, src.comqs, src.comst, src.comtty
             , src.dl1_r, src.dl2_r, src.dl3_r, src.endcnt, src.feeae, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr08
             , src.fptr09, src.fptr10, src.gap_r, src.lives, src.pdco, src.pdfac, src.pdqs, src.pdst, src.pdtty, src.per1ae
             , src.per2ae, src.per3ae, src.per4ae, REPLACE(src.policy, ' ', '') AS policy, src.prem_r, src.r_text, src.rencnt, src.rfee_r, src.riskgp
             , src.riskno, src.rskdel, src.rstp_r, src.rtax_r, src.sico, src.sicurr, src.siexch, src.sifac, src.sigr, src.siqs
             , src.sist, src.sitty, src.stmpae, src.styp20, src.sval20, src.taxae, src.tprem_r
             , src.prfcde, src.Overwrite, src.usrido
             , src.ovrdat, src.ovrtim,rd1,rd2
            FROM aw_stg.premium_labuan.uwm120_Latest src
            
/*
        --
        -- Before merging aw_stg data into aw_src, mark the deleted_flag and dates to match
        -- the parent record in uwm100.
        --
        UPDATE target
        SET target.deleted_flag = u100.deleted_flag
        , target.modify_datetime = u100.modify_datetime
        , target.end_datetime = u100.end_datetime
        FROM aw_src.premium_labuan.uwm120 target
        JOIN aw_src.premium_labuan.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        
        SELECT @RowsDeleted = @@ROWCOUNT
        
			   MERGE aw_src.premium_labuan.uwm120 target
            USING 
            ( SELECT bptr01, bptr02, bptr03, bptr04, bptr08, bptr09, bptr10, class, com1_r, com1ae, com1p, com2_r, com2ae, com2p, com3_r
            , com3ae, com3p, com4_r, com4ae, com4p, comco, comfac, comi_r, comip, como_r, comop, comqs, comst, comtty, dl1_r, dl2_r
            , dl3_r, endcnt, feeae, fptr01, fptr02, fptr03, fptr04, fptr08, fptr09, fptr10, gap_r, lives, pdco, pdfac, pdqs, pdst
            , pdtty, per1ae, per2ae, per3ae, per4ae, REPLACE(policy, ' ', '') AS policy, prem_r, r_text, rencnt, rfee_r, riskgp, riskno, rskdel, rstp_r, rtax_r
            , sico, sicurr, siexch, sifac, sigr, siqs, sist, sitty, stmpae, styp20, sval20, taxae, tprem_r, prfcde, Overwrite, usrido
            , ovrdat, ovrtim
              FROM aw_stg.premium_labuan.uwm120_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE  -- a new set of records (based on the uwm100 composite key) should overwrite the existing set entirely

            OUTPUT $Action Action_Out, src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr08
            , src.bptr09, src.bptr10, src.class, src.com1_r, src.com1ae, src.com1p, src.com2_r
            , src.com2ae, src.com2p, src.com3_r, src.com3ae, src.com3p, src.com4_r, src.com4ae
            , src.com4p, src.comco, src.comfac, src.comi_r, src.comip, src.como_r, src.comop
            , src.comqs, src.comst, src.comtty, src.dl1_r, src.dl2_r, src.dl3_r, src.endcnt
            , src.feeae, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr08, src.fptr09
            , src.fptr10, src.gap_r, src.lives, src.pdco, src.pdfac, src.pdqs, src.pdst, src.pdtty
            , src.per1ae, src.per2ae, src.per3ae, src.per4ae, src.policy, src.prem_r, src.r_text
            , src.rencnt, src.rfee_r, src.riskgp, src.riskno, src.rskdel, src.rstp_r, src.rtax_r
            , src.sico, src.sicurr, src.siexch, src.sifac, src.sigr, src.siqs, src.sist, src.sitty
            , src.stmpae, src.styp20, src.sval20, src.taxae, src.tprem_r, src.prfcde, src.Overwrite
            , src.usrido, src.ovrdat, src.ovrtim
            INTO ##temp_uwm120_merge_output;

            --Insert new version of existing records (deleted above, based on uwm100 composite key) - this is more accurate then an update, which can leave records
            --that are gone from source
            INSERT INTO aw_src.premium_labuan.uwm120 ( bptr01, bptr02, bptr03, bptr04, bptr08, bptr09, bptr10, class, com1_r, com1ae, com1p, com2_r, com2ae, com2p, com3_r
              , com3ae, com3p, com4_r, com4ae, com4p, comco, comfac, comi_r, comip, como_r, comop, comqs, comst, comtty, dl1_r, dl2_r
              , dl3_r, endcnt, feeae, fptr01, fptr02, fptr03, fptr04, fptr08, fptr09, fptr10, gap_r, lives, pdco, pdfac, pdqs, pdst
              , pdtty, per1ae, per2ae, per3ae, per4ae, policy, prem_r, r_text, rencnt, rfee_r, riskgp, riskno, rskdel, rstp_r, rtax_r
              , sico, sicurr, siexch, sifac, sigr, siqs, sist, sitty, stmpae, styp20, sval20, taxae, tprem_r, prfcde, Overwrite, usrido
              , ovrdat, ovrtim )
            SELECT src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.bptr08, src.bptr09, src.bptr10, src.class, src.com1_r
             , src.com1ae, src.com1p, src.com2_r, src.com2ae, src.com2p, src.com3_r, src.com3ae, src.com3p, src.com4_r, src.com4ae
             , src.com4p, src.comco, src.comfac, src.comi_r, src.comip, src.como_r, src.comop, src.comqs, src.comst, src.comtty
             , src.dl1_r, src.dl2_r, src.dl3_r, src.endcnt, src.feeae, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.fptr08
             , src.fptr09, src.fptr10, src.gap_r, src.lives, src.pdco, src.pdfac, src.pdqs, src.pdst, src.pdtty, src.per1ae
             , src.per2ae, src.per3ae, src.per4ae, REPLACE(src.policy, ' ', '') AS policy, src.prem_r, src.r_text, src.rencnt, src.rfee_r, src.riskgp
             , src.riskno, src.rskdel, src.rstp_r, src.rtax_r, src.sico, src.sicurr, src.siexch, src.sifac, src.sigr, src.siqs
             , src.sist, src.sitty, src.stmpae, src.styp20, src.sval20, src.taxae, src.tprem_r
             , src.prfcde, src.Overwrite, src.usrido
             , src.ovrdat, src.ovrtim
            FROM aw_stg.premium_labuan.uwm120_Latest src
 
        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm120_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm120_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '

        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm120_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm120_merge_output        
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
                      
