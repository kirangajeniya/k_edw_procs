-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_CLAIM_SG


CREATE PROCEDURE FGEN.usp_load_CLAIM_SG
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
                SELECT  ch.CLAIMNO AS CLM_CD ,
                        ch.CLAIMNO + '_' + ISNULL(cmv.REMARKS1,'') AS CLM_NAME ,
                        ch.CLAIMNO AS CLM_MSTR_REF ,
                        ch.POLICYNO AS MSTR_PLCY_CD ,
                        '1' AS CLM_TYP ,
                        (CASE WHEN ch.CLAIMSTATUSCD = 'OP' THEN 
                        (CASE WHEN ISNULL(ch.REOPENDATE,'') <> '' THEN '2' ELSE '1' END)
                        WHEN ch.CLAIMSTATUSCD = 'PN' THEN 
                        (CASE WHEN ISNULL(ch.REOPENDATE,'') <> '' THEN '2' ELSE '1' END)
                        WHEN ch.CLAIMSTATUSCD = 'CL' THEN '4'
                        ELSE '-9999' END) AS CLM_STAT_CD ,
                        '-9999 ' AS LOSS_BRKR_REF1 ,
                        '-9999 ' AS LOSS_BRKR_REF2 ,
                        EDW_Staging.fgen.convert_to_date(ch.LOSSDATE) AS DT_LOSS_FROM ,
                        EDW_Staging.FGEN.convert_to_date(ch.LOSSDATE) AS DT_LOSS_TO ,
                        EDW_Staging.FGEN.convert_to_date(ch.LOSSDATE) AS EVNT_DT ,
                        EDW_Staging.fgen.convert_to_date(ch.NOTICEDATE) AS ADVSD_DT ,
                        EDW_Staging.fgen.convert_to_date(ch.RECEIPTOFALLDOC) AS ATTACH_DT ,
                        '' AS DT_LAST_MVMT ,
                        '' AS DT_LAST_SEEN ,
                        ch.CLOSEDATE AS NEXT_REV_DT ,
                        '' AS DT_LAST_UPDT ,
                        ch.CLOSEDATE AS CLM_CLSD_DT ,
                        '-9999' AS DT_LOSS_QUAL_CD ,
                        dbo.IsNullOrBlank(ch.CATASTROPHECODE,'-9999') AS LVL1_CAT_CD ,
                        '-9999 ' AS LVL2_CAT_CD ,
                        '-9999 ' AS LVL3_CAT_CD ,
                        'SINGPO' AS HNDL_BRANCH_CD ,
                        'SINGPO' AS ORGN_BRANCH_CD ,
                        dbo.IsNullOrBlank(ch.SUBROGATION,'-9999') AS SBRGTN_CD ,
                        '-9999' AS DNL_REASON_CD ,
                        '-9999' AS ACTN_CD ,
                        dbo.IsNullOrBlank(REGISTRATIONOPERATOR, '-9999') AS CLM_HNDLR_CD ,
                        dbo.IsNullOrBlank(REGISTRATIONOPERATOR, '-9999') AS EMP_CLM_HNDLR_CD ,
                        '-9999' AS INTGRTD_OCC_CD ,
                        '-9999' AS NRTV_GRP_CD ,
                        dbo.IsNullOrBlank(ch.CLAIMANTCD,'-9999') AS CLMT_CD ,
                        CASE WHEN ISNULL(AGENTCD,'') = '' THEN '-9999' ELSE 'FSG' + AGENTCD END  AS LOSS_BRKR_CD ,
                        CASE WHEN ISNULL(CLIENTCD,'') = '' THEN '-9999' ELSE 'FSG' + CLIENTCD END AS ASSRD_CD ,
                        OPERATORID AS USR_LAST_UPDT_CD ,
                        dbo.IsNullOrBlank(ca.PLACE_OF_LOSS_CD,'-9999') AS LOSS_AREA_CD ,
                        dbo.IsNullOrBlank(ch.CLAIMTYPE,'-9999') AS LOSS_CAUSE_CD ,
                        dbo.IsNullOrBlank(ch.NATURE_OF_CLAIM,'-9999') AS LOSS_ANLYS2_CD ,
                        '-9999' AS LOSS_ANLYS3_CD ,
                        '-9999' AS LOSS_ANLYS4_CD ,
                        '-9999 ' AS ADVICE_TYPE_QUALIFIER ,
                        CLOSEDATE AS DIARY_DUE_DT ,
                        '-9999' AS DIARY_FREQ ,
                        '-9999' AS DIARY_EMPLOYEE_NM ,
						@source_key AS source_key
                FROM    AW_SRC.FGEN_SG.FICC_S_CHDR ch
						LEFT JOIN AW_SRC.FGEN_SG.FICC_M_CMOVT cmv ON ch.CLAIMNO = cmv.CLAIMNO  COLLATE DATABASE_DEFAULT  AND ch.LASTHEADERMOVEMENT = cmv.MVMTNO  COLLATE DATABASE_DEFAULT 
						LEFT JOIN AW_SRC.FGEN_SG.FICC_M_CHDR_SG ca ON ca.CLAIMNO = ch.CLAIMNO  COLLATE DATABASE_DEFAULT  AND ch.LASTHEADERMOVEMENT = ca.MVMTNO  COLLATE DATABASE_DEFAULT 
                   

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


