-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm200


--exec aw_Src.premium_hongkong.usp_load_uwm200

CREATE PROCEDURE premium_hongkong.usp_load_uwm200

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm200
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm200_merge_output'))  
      DROP TABLE ##temp_uwm200_merge_output
    
    CREATE TABLE ##temp_uwm200_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bordno numeric(15,0) NULL,
bptr01 int NULL,
bptr02 int NULL,
bptr03 int NULL,
bptr04 int NULL,
c_enct int NULL,
c_enno int NULL,
c_no int NULL,
c_year int NULL,
com2gn bit NULL,
csftq varchar(4) NULL,
curbil varchar(12) NULL,
dept varchar(4) NULL,
docri varchar(28) NULL,
dreg_p bit NULL,
endcnt int NULL,
entdat date NULL,
entprg varchar(24) NULL,
enttim varchar(32) NULL,
entusr varchar(24) NULL,
fptr01 int NULL,
fptr02 int NULL,
fptr03 int NULL,
fptr04 int NULL,
oriri varchar(28) NULL,
panel varchar(4) NULL,
placec varchar(16) NULL,
policy varchar(64) NULL,
prdrcr bit NULL,
premgn bit NULL,
prntri bit NULL,
recip varchar(4) NULL,
reg_no numeric(15,0) NULL,
reinsnat bit NULL,
relation varchar(8) NULL,
rencnt int NULL,
rico varchar(28) NULL,
ricomm date NULL,
riendt date NULL,
riexp date NULL,
rilevy numeric(17,2) NULL,
rip1 numeric(21,6) NULL,
rip1ae bit NULL,
rip2 numeric(21,6) NULL,
rip2ae bit NULL,
ristmp numeric(17,2) NULL,
rsacode varchar(32) NULL,
thend varchar(64) NULL,
thpol varchar(100) NULL,
trndat date NULL,
trtyri varchar(4) NULL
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
        FROM aw_src.premium_hongkong.uwm200 target
        JOIN aw_src.premium_hongkong.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        SELECT @RowsDeleted = @@ROWCOUNT

			   MERGE aw_src.premium_hongkong.uwm200 target
            USING 
            ( SELECT bordno, bptr01, bptr02, bptr03, bptr04, c_enct, c_enno, c_no, c_year, com2gn, csftq, curbil, dept, docri, dreg_p, endcnt, entdat, entprg, enttim, entusr, fptr01, fptr02, fptr03, fptr04, oriri, panel, placec, REPLACE(policy, ' ', '') AS policy, prdrcr, premgn, prntri, recip, reg_no, reinsnat, relation, rencnt, rico, ricomm, riendt, riexp, rilevy, rip1, rip1ae, rip2, rip2ae, ristmp, rsacode, thend, thpol, trndat, trtyri
              FROM aw_stg.premium_hongkong.uwm200_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE

            OUTPUT $Action Action_Out, src.bordno, src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.c_enct, src.c_enno, src.c_no, src.c_year, src.com2gn, src.csftq, src.curbil, src.dept, src.docri, src.dreg_p, src.endcnt, src.entdat, src.entprg, src.enttim, src.entusr, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.oriri, src.panel, src.placec, src.policy, src.prdrcr, src.premgn, src.prntri, src.recip, src.reg_no, src.reinsnat, src.relation, src.rencnt, src.rico, src.ricomm, src.riendt, src.riexp, src.rilevy, src.rip1, src.rip1ae, src.rip2, src.rip2ae, src.ristmp, src.rsacode, src.thend, src.thpol, src.trndat, src.trtyri
            INTO ##temp_uwm200_merge_output;
 
            INSERT INTO aw_src.premium_hongkong.uwm200 ( bordno, bptr01, bptr02, bptr03, bptr04, c_enct, c_enno, c_no, c_year, com2gn, csftq, curbil, dept, docri, dreg_p, endcnt, entdat, entprg, enttim, entusr, fptr01, fptr02, fptr03, fptr04, oriri, panel, placec, policy, prdrcr, premgn, prntri, recip, reg_no, reinsnat, relation, rencnt, rico, ricomm, riendt, riexp, rilevy, rip1, rip1ae, rip2, rip2ae, ristmp, rsacode, thend, thpol, trndat, trtyri
			        )
            SELECT src.bordno, src.bptr01, src.bptr02, src.bptr03, src.bptr04, src.c_enct, src.c_enno, src.c_no, src.c_year, src.com2gn, src.csftq, src.curbil, src.dept, src.docri, src.dreg_p, src.endcnt, src.entdat, src.entprg, src.enttim, src.entusr, src.fptr01, src.fptr02, src.fptr03, src.fptr04, src.oriri, src.panel, src.placec, REPLACE(src.policy, ' ', '') AS policy, src.prdrcr, src.premgn, src.prntri, src.recip, src.reg_no, src.reinsnat, src.relation, src.rencnt, src.rico, src.ricomm, src.riendt, src.riexp, src.rilevy, src.rip1, src.rip1ae, src.rip2, src.rip2ae, src.ristmp, src.rsacode, src.thend, src.thpol, src.trndat, src.trtyri
            FROM aw_stg.premium_hongkong.uwm200_Latest src
              
        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm200_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm200_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm200_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm200_merge_output        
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
                      
