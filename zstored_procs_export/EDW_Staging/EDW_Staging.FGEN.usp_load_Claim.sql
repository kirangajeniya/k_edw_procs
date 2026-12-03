-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_Claim


CREATE PROCEDURE FGEN.usp_load_Claim
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
        
        DELETE  FGEN.Claim
        WHERE   source_key = @source_key; 

                INSERT  INTO EDW_Staging.FGEN.Claim
                SELECT  CLAIMNO AS CLM_CD ,
                        CLAIMNO + '_' + NATURE_OF_CLAIM AS CLM_NAME ,
                        CLAIMNO AS CLM_MSTR_REF ,
                        POLICYNO AS MSTR_PLCY_CD ,
                        '1' AS CLM_TYP ,
                        CLAIMSTATUSCD AS CLM_STAT_CD ,
                        '-9999 ' AS LOSS_BRKR_REF1 ,
                        '-9999 ' AS LOSS_BRKR_REF2 ,
                        EDW_Staging.fgen.convert_to_date(LOSSDATE) AS DT_LOSS_FROM ,
                        EDW_Staging.FGEN.convert_to_date(LOSSDATE) AS DT_LOSS_TO ,
                        EDW_Staging.FGEN.convert_to_date(LOSSDATE) AS EVNT_DT ,
                        EDW_Staging.fgen.convert_to_date(NOTICEDATE) AS ADVSD_DT ,
                        EDW_Staging.fgen.convert_to_date(RECEIPTOFALLDOC) AS ATTACH_DT ,
                        '' AS DT_LAST_MVMT ,
                        '' AS DT_LAST_SEEN ,
                        CLOSEDATE AS NEXT_REV_DT ,
                        '' AS DT_LAST_UPDT ,
                        CLOSEDATE AS CLM_CLSD_DT ,
                        '-9999' AS DT_LOSS_QUAL_CD ,
                        CATASTROPHECODE AS LVL1_CAT_CD ,
                        '-9999 ' AS LVL2_CAT_CD ,
                        '-9999 ' AS LVL3_CAT_CD ,
                        'SINGPO' AS HNDL_BRANCH_CD ,
                        'SINGPO' AS ORGN_BRANCH_CD ,
                        SUBROGATION AS SBRGTN_CD ,
                        '-9999' AS DNL_REASON_CD ,
                        '-9999' AS ACTN_CD ,
                        ISNULL(REGISTRATIONOPERATOR, '-9999') AS CLM_HNDLR_CD ,
                        ISNULL(REGISTRATIONOPERATOR, '-9999') AS EMP_CLM_HNDLR_CD ,
                        '-9999' AS INTGRTD_OCC_CD ,
                        '-9999' AS NRTV_GRP_CD ,
                        CLAIMANTCD AS CLMT_CD ,
                        'FSG' + AGENTCD AS LOSS_BRKR_CD ,
                        'FSG' + CLIENTCD AS ASSRD_CD ,
                        OPERATORID AS USR_LAST_UPDT_CD ,
                        LOCATIONCODE AS LOSS_AREA_CD ,
                        '-9999' AS LOSS_CAUSE_CD ,
                        '-9999' AS LOSS_ANLYS2_CD ,
                        '-9999' AS LOSS_ANLYS3_CD ,
                        '-9999' AS LOSS_ANLYS4_CD ,
                        '-9999 ' AS ADVICE_TYPE_QUALIFIER ,
                        CLOSEDATE AS DIARY_DUE_DT ,
                        '-9999' AS DIARY_FREQ ,
                        '-9999' AS DIARY_EMPLOYEE_NM ,
                        9 AS source_key
                FROM    AW_SRC.FGEN_SG.FICC_S_CHDR;
                   

        SET @vn_rows_processed = ROWCOUNT_BIG();
        		

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	


