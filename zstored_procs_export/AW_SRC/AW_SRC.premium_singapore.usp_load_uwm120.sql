-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm120


--exec aw_Src.premium_singapore.usp_load_uwm120

--SELECT * 
--INTO aw_Src.premium_singapore.uwm120_RMG
--FROM aw_Src.premium_singapore.uwm120

CREATE PROCEDURE premium_singapore.usp_load_uwm120

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm120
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
  **    24/04/2020  PunnaReddy         Add Rd1, Rd2 columns to Load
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm120_merge_output'))  
      DROP TABLE ##temp_uwm120_merge_output
    
    CREATE TABLE ##temp_uwm120_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bptr01 int NULL,
bptr02 int NULL,
bptr03 int NULL,
bptr04 int NULL,
bptr08 int NULL,
bptr09 int NULL,
bptr10 int NULL,
class NVARCHAR(8) NULL,
com1_r decimal NULL,
com1ae bit NULL,
com1p decimal NULL,
com2_r decimal NULL,
com2ae bit NULL,
com2p decimal NULL,
com3_r decimal NULL,
com3ae bit NULL,
com3p decimal NULL,
com4_r decimal NULL,
com4ae bit NULL,
com4p decimal NULL,
comco decimal NULL,
comfac decimal NULL,
comi_r decimal NULL,
comip decimal NULL,
como_r decimal NULL,
comop decimal NULL,
comqs decimal NULL,
comst decimal NULL,
comtty decimal NULL,
dl1_r decimal NULL,
dl2_r decimal NULL,
dl3_r decimal NULL,
endcnt int NULL,
feeae bit NULL,
fptr01 int NULL,
fptr02 int NULL,
fptr03 int NULL,
fptr04 int NULL,
fptr08 int NULL,
fptr09 int NULL,
fptr10 int NULL,
gap_r decimal NULL,
lives int NULL,
pdco decimal NULL,
pdfac decimal NULL,
pdqs decimal NULL,
pdst decimal NULL,
pdtty decimal NULL,
per1ae bit NULL,
per2ae bit NULL,
per3ae bit NULL,
per4ae bit NULL,
policy varchar(32) NULL,
prem_r decimal NULL,
r_text NVARCHAR(6) NULL,
rencnt int NULL,
rfee_r decimal NULL,
riskgp int NULL,
riskno int NULL,
rskdel bit NULL,
rstp_r decimal NULL,
rtax_r decimal NULL,
sico decimal NULL,
sicurr NVARCHAR(6) NULL,
siexch decimal NULL,
sifac decimal NULL,
sigr decimal NULL,
siqs decimal NULL,
sist decimal NULL,
sitty decimal NULL,
stmpae bit NULL,
styp20 NVARCHAR(160) NULL,
sval20 NVARCHAR(160) NULL,
taxae bit NULL,
tprem_r decimal NULL,
  prfcde varchar(10) NULL,
    Overwrite BIT NULL,
    usrido varchar(12) NULL,
  ovrdat date NULL,
  ovrtim varchar(16) NULL,
  rd1 VARCHAR(10) NULL,
  rd2 VARCHAR(10) NULL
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
        FROM aw_src.premium_singapore.uwm120 target
        JOIN aw_src.premium_singapore.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        
        SELECT @RowsDeleted = @@ROWCOUNT
	
			   MERGE aw_src.premium_singapore.uwm120 target
            USING 
            ( SELECT bptr01, bptr02, bptr03, bptr04, bptr08, bptr09, bptr10, class, com1_r, com1ae, com1p, com2_r, com2ae, com2p, com3_r
            , com3ae, com3p, com4_r, com4ae, com4p, comco, comfac, comi_r, comip, como_r, comop, comqs, comst, comtty, dl1_r, dl2_r
            , dl3_r, endcnt, feeae, fptr01, fptr02, fptr03, fptr04, fptr08, fptr09, fptr10, gap_r, lives, pdco, pdfac, pdqs, pdst
            , pdtty, per1ae, per2ae, per3ae, per4ae, REPLACE(policy, ' ', '') AS policy, prem_r, r_text, rencnt, rfee_r, riskgp, riskno, rskdel, rstp_r, rtax_r
            , sico, sicurr, siexch, sifac, sigr, siqs, sist, sitty, stmpae, styp20, sval20, taxae, tprem_r, prfcde, Overwrite, usrido
            , ovrdat, ovrtim,rd1,rd2
              FROM aw_stg.premium_singapore.uwm120_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt)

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
            , src.usrido, src.ovrdat, src.ovrtim,src.rd1,src.rd2
            INTO ##temp_uwm120_merge_output;

            --Insert new version of existing records (deleted above, based on uwm100 composite key) - this is more accurate then an update, which can leave records
            --that are gone from source
            INSERT INTO aw_src.premium_singapore.uwm120 ( bptr01, bptr02, bptr03, bptr04, bptr08, bptr09, bptr10, class, com1_r, com1ae, com1p, com2_r, com2ae, com2p, com3_r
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
            FROM aw_stg.premium_singapore.uwm120_latest src
         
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
                      
