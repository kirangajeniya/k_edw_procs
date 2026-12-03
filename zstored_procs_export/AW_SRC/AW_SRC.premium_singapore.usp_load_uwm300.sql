-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm300


--exec aw_Src.premium_singapore.usp_load_uwm300

CREATE PROCEDURE premium_singapore.usp_load_uwm300

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm300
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


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm300_merge_output'))  
      DROP TABLE ##temp_uwm300_merge_output
    
    CREATE TABLE ##temp_uwm300_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    comcod varchar(8) NULL,
cvrcod varchar(6) NULL,
declrn varchar(16) NULL,
endcnt int NULL,
opnpol varchar(36) NULL,
pckcod varchar(8) NULL,
policy varchar(32) NULL,
rencnt int NULL,
riskgp int NULL,
riskno int NULL,
settle varchar(14) NULL,
sumins numeric(17,2) NULL,
survey varchar(14) NULL,
und_si numeric(17,2) NULL,
uplift int NULL,
vdat_c varchar(2) NULL,
vesno varchar(12) NULL,
vessel varchar(80) NULL,
vessel2 varchar(80) NULL,
voyage varchar(120) NULL,
voyage2 varchar(120) NULL,
voycod varchar(6) NULL,
voydat date NULL,
voyno varchar(12) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwm300 target
            USING 
            ( SELECT comcod, cvrcod, declrn, endcnt, opnpol, pckcod, REPLACE(policy, ' ', '') AS policy, rencnt, riskgp, riskno, settle, sumins, survey, und_si, uplift, vdat_c, vesno, vessel, vessel2, voyage, voyage2, voycod, voydat, voyno
              FROM aw_stg.premium_singapore.uwm300_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt
             AND target.riskgp = src.riskgp AND target.riskno = src.riskno)
            WHEN NOT MATCHED 
              THEN INSERT ( comcod, cvrcod, declrn, endcnt, opnpol, pckcod, policy, rencnt, riskgp, riskno, settle, sumins, survey, und_si, uplift, vdat_c, vesno, vessel, vessel2, voyage, voyage2, voycod, voydat, voyno
			        )
             VALUES ( src.comcod, src.cvrcod, src.declrn, src.endcnt, src.opnpol, src.pckcod, src.policy, src.rencnt, src.riskgp, src.riskno, src.settle, src.sumins, src.survey, src.und_si, src.uplift, src.vdat_c, src.vesno, src.vessel, src.vessel2, src.voyage, src.voyage2, src.voycod, src.voydat, src.voyno
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.comcod = src.comcod,
target.cvrcod = src.cvrcod,
target.declrn = src.declrn,
target.endcnt = src.endcnt,
target.opnpol = src.opnpol,
target.pckcod = src.pckcod,
target.policy = src.policy,
target.rencnt = src.rencnt,
target.riskgp = src.riskgp,
target.riskno = src.riskno,
target.settle = src.settle,
target.sumins = src.sumins,
target.survey = src.survey,
target.und_si = src.und_si,
target.uplift = src.uplift,
target.vdat_c = src.vdat_c,
target.vesno = src.vesno,
target.vessel = src.vessel,
target.vessel2 = src.vessel2,
target.voyage = src.voyage,
target.voyage2 = src.voyage2,
target.voycod = src.voycod,
target.voydat = src.voydat,
target.voyno = src.voyno

            OUTPUT $Action Action_Out, src.comcod, src.cvrcod, src.declrn, src.endcnt, src.opnpol, src.pckcod, src.policy, src.rencnt, src.riskgp, src.riskno, src.settle, src.sumins, src.survey, src.und_si, src.uplift, src.vdat_c, src.vesno, src.vessel, src.vessel2, src.voyage, src.voyage2, src.voycod, src.voydat, src.voyno
            INTO ##temp_uwm300_merge_output;
 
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
                      
