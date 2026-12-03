-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_fgen_source_values


CREATE PROCEDURE [dbo].[audit_fgen_source_values]
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME = GETDATE(),
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vs_user_message VARCHAR(8000),
        @vs_user_message2 VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    --Audit values        

    -- Prem SG
    DECLARE @FGen_Premium_SG MONEY = 0;
    DECLARE @FGen_CededPremium_SG MONEY = 0;
    DECLARE @FGen_Brokerage_SG MONEY = 0;
    DECLARE @FGen_CededBrokerage_SG MONEY = 0;
    DECLARE @FGen_Commission_SG MONEY = 0;
    DECLARE @FGen_CededCommission_SG MONEY = 0;

    DECLARE @FGen_Premium_HK MONEY = 0;
    DECLARE @FGen_CededPremium_HK MONEY = 0;
    DECLARE @FGen_Brokerage_HK MONEY = 0;
    DECLARE @FGen_CededBrokerage_HK MONEY = 0;
    DECLARE @FGen_Commission_HK MONEY = 0;
    DECLARE @FGen_CededCommission_HK MONEY = 0;

    -- Claims Measures

    -- SG
    DECLARE @FGen_GrossPaidClaim_SG MONEY = 0;
    DECLARE @FGen_GrossReserve_SG MONEY = 0;
    DECLARE @FGen_CededPaidClaim_SG MONEY = 0;
    DECLARE @FGen_CededReserve_SG MONEY = 0;

    -- HK
    DECLARE @FGen_GrossPaidClaim_HK MONEY = 0;
    DECLARE @FGen_GrossReserve_HK MONEY = 0;
    DECLARE @FGen_CededPaidClaim_HK MONEY = 0;
    DECLARE @FGen_CededReserve_HK MONEY = 0;


    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults')
    )
        DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
    (
        measure_key INT NOT NULL,
        measure_name NVARCHAR(100) NOT NULL,
        known_variance MONEY NULL,
        edw_value MONEY NULL,
        src_value MONEY NULL,
        diff_between_edw_and_src MONEY NULL
    );

    BEGIN TRY

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

        -- Look up the measure key.
        -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
        --test this for duplicate measures
        INSERT INTO #MeasureResults
        SELECT DISTINCT
            am.measure_key AS measure_key,
            am.measure_name AS measure_name,
            ISNULL(akv.known_variance, 0) AS known_variance,
            0.00 AS edw_value,
            0.00 AS src_value,
            0.00 AS diff_between_edw_and_src
        FROM dbo.audit_measure am
            LEFT JOIN dbo.audit_known_variance akv
                ON am.measure_key = akv.measure_key
                   AND GETDATE()
                   BETWEEN akv.start_datetime AND akv.end_datetime
                   AND akv.is_active = 1
        WHERE GETDATE()
              BETWEEN am.start_datetime AND am.end_datetime
              AND am.is_active = 1
              AND am.measure_name IN ( 'FGen Premium SG', 'FGen Premium HK', 'FGen Brokerage SG', 'FGen Brokerage HK',
                                         'FGen Commission SG', 'FGen Commission HK', 'FGen Ceded Premium SG',
                                         'FGen Ceded Premium HK', 'FGen Ceded Brokerage SG', 'FGen Ceded Brokerage HK',
                                         'FGen Ceded Commission SG', 'FGen Ceded Commission HK',
                                         'FGen Premium SG EDW yesterday / EDW today',
                                         'FGen Premium HK EDW yesterday / EDW today', 'FGen Gross Loss ALAE Paid SG',
                                         'FGen Gross Loss ALAE Reserves SG', 'FGen Ceded Loss ALAE Paid SG',
                                         'FGen Ceded Loss ALAE Reserves SG', 'FGen Gross Loss ALAE Paid HK',
                                         'FGen Gross Loss ALAE Reserves HK', 'FGen Ceded Loss ALAE Paid HK',
                                         'FGen Ceded Loss ALAE Reserves HK'
                                     );

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';

        --
        --  Audit values
        -- Direct Underwriting Amounts

        -- SG Gross
        SELECT  @FGen_Premium_SG = SUM(premium),
				@FGen_Commission_SG = SUM(commission),
                @FGen_Brokerage_SG = SUM(brokerage)
		FROM (
		SELECT	SUM(IUWPI_GPREM + IUWPI_DISC) AS premium,
				SUM(0.00) AS commission,
                SUM(IUWPI_COMM) AS brokerage
        FROM	AW_SRC.FGEN_SG.IUMPLIT t
		
		UNION ALL
        
		SELECT  SUM(c.ILTOT_COVG_BASE_AMT) AS premium,
				SUM(0.00) AS commission,
				SUM(0.00) AS brokerage
        FROM    
				AW_SRC.FGEN_SG.IUMPLIC c
                LEFT JOIN AW_SRC.FGEN_SG.IAXMCVCD cv ON cv.IAXCV_CD = c.IACOD_COVG_CD
        WHERE   cv.IAXCV_CAT = 'PR'
                AND c.IAFLG_LEVEL = 'P'								
			) s

        -- SG Ceded
        SELECT @FGen_CededPremium_SG = 0.00,
            @FGen_CededCommission_SG = 0.00;

        -- HK Gross
        SELECT @FGen_Premium_HK = SUM(premium),
            @FGen_Commission_HK = SUM(commission),
            @FGen_Brokerage_HK = SUM(brokerage)
        FROM (
		SELECT	SUM(IUWPI_GPREM + IUWPI_DISC) AS premium,
				SUM(0.00) AS commission,
                SUM(IUWPI_COMM) AS brokerage
        FROM	AW_SRC.FGEN_HK.IUMPLIT t
		
		UNION ALL
        
		SELECT  SUM(c.ILTOT_COVG_BASE_AMT) AS premium,
				SUM(0.00) AS commission,
				SUM(0.00) AS brokerage
        FROM    
				AW_SRC.FGEN_HK.IUMPLIC c
                LEFT JOIN AW_SRC.FGEN_HK.IAXMCVCD cv ON cv.IAXCV_CD = c.IACOD_COVG_CD
        WHERE   cv.IAXCV_CAT = 'PR'
                AND c.IAFLG_LEVEL = 'P' 
			) h

        -- HK Ceded
        SELECT @FGen_CededPremium_HK = 0.00,
            @FGen_CededCommission_HK = 0.00;

        -- Claims source views

        -- SG
        SELECT @FGen_GrossPaidClaim_SG = SUM(ISNULL(GrossPaidClaim_Orig, 0.00))
        FROM EDW_Staging.dbo.vw_Audit_Premium_Source_Gross_Claim_Payments_SG;

        SELECT @FGen_GrossReserve_SG = SUM(ISNULL(GrossReserve_Orig, 0.00))
        FROM EDW_Staging.dbo.vw_Audit_Premium_Source_Gross_Claim_Reserves_SG;


        --singapore claims
        SELECT @FGen_GrossPaidClaim_SG = SUM(source_GrossPayment),
            @FGen_GrossReserve_SG = SUM(source_GrossReserve)
        FROM
        (
            SELECT SUM(   CASE
                              WHEN cm.MVMTTYPE = 'PY' THEN
                                  -1 * cm.MV_TR_LOSS_ORG
                              ELSE
                                  0
                          END
                      ) AS source_GrossPayment,
                SUM(cm.MV_TR_LOSS_ORG) AS source_GrossReserve
            FROM AW_SRC.FGEN_SG.FICC_M_CMOVT cm
            UNION ALL
            SELECT SUM(   CASE
                              WHEN mv.MVMTTYPE = 'PY' THEN
                                  -1 * cc.CLAIM_TRANS_AMT_ORG
                              ELSE
                                  0
                          END
                      ),
                SUM(   CASE
                           WHEN mv.MVMTTYPE = 'PY' THEN
                               0
                           ELSE
                               cc.CLAIM_TRANS_AMT_ORG
                       END
                   )
            FROM AW_SRC.FGEN_SG.FICC_M_CLAIMCODE cc
                INNER JOIN AW_SRC.FGEN_SG.FICC_M_CMOVT mv
                    ON mv.CLAIMNO = cc.CLAIMNO
                       AND mv.MVMTNO = cc.MVMTNO
            WHERE cc.CLAIM_CD_TYPE in ('E','T')
        ) sg;


        SELECT @FGen_GrossPaidClaim_HK = SUM(source_GrossPayment),
            @FGen_GrossReserve_HK = SUM(source_GrossReserve)
        FROM
        (
            SELECT SUM(   CASE
                              WHEN cm.MVMTTYPE = 'PY' THEN
                                  -1 * cm.MV_TR_LOSS_ORG
                              ELSE
                                  0
                          END
                      ) AS source_GrossPayment,
                SUM(cm.MV_TR_LOSS_ORG) AS source_GrossReserve
            FROM AW_SRC.FGEN_HK.FICC_M_CMOVT cm
            UNION ALL
            SELECT SUM(   CASE
                              WHEN mv.MVMTTYPE = 'PY' THEN
                                  -1 * cc.CLAIM_TRANS_AMT_ORG
                              ELSE
                                  0
                          END
                      ) AS source_GrossPayment,
                SUM(   CASE
                           WHEN mv.MVMTTYPE = 'PY' THEN
                               0
                           ELSE
                               cc.CLAIM_TRANS_AMT_ORG
                       END
                   ) AS source_GrossReserve
            FROM AW_SRC.FGEN_HK.FICC_M_CLAIMCODE cc
                INNER JOIN AW_SRC.FGEN_HK.FICC_M_CMOVT mv
                    ON mv.CLAIMNO = cc.CLAIMNO
                       AND mv.MVMTNO = cc.MVMTNO
            WHERE cc.CLAIM_CD_TYPE in ('E','T')
        ) hk;


        SELECT @FGen_CededPaidClaim_SG = 0.00;

        SELECT @FGen_CededReserve_SG = 0.00;

        -- Write the values stored in variables to our temporary table in preparation to write to the audit results table

        UPDATE #MeasureResults
        SET src_value = @FGen_Premium_SG
        WHERE measure_name = 'FGen Premium SG';

        --UPDATE  #MeasureResults
        --SET     src_value = @FGen_PremiumTodayPremium_SG ,
        --        src_value = @FGen_PremiumYesterdayPremium_SG
        --WHERE   measure_name = 'FGen Premium SG EDW yesterday / EDW today'; 

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededPremium_SG, 0.00)
        WHERE measure_name = 'FGen Ceded Premium SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_Brokerage_SG, 0.00)
        WHERE measure_name = 'FGen Brokerage SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededBrokerage_SG, 0.00)
        WHERE measure_name = 'FGen Ceded Brokerage SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_Commission_SG, 0.00)
        WHERE measure_name = 'FGen Commission SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededCommission_SG, 0.00)
        WHERE measure_name = 'FGen Ceded Commission SG';

        -- HK
        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_Premium_HK, 0.00)
        WHERE measure_name = 'FGen Premium HK';

        --UPDATE  #MeasureResults
        --SET     src_value = @FGen_PremiumTodayPremium_HK ,
        --        src_value = @FGen_PremiumYesterdayPremium_HK
        --WHERE   measure_name = 'FGen Premium HK EDW yesterday / EDW today'; 

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededPremium_HK, 0.00)
        WHERE measure_name = 'FGen Ceded Premium HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_Brokerage_HK, 0.00)
        WHERE measure_name = 'FGen Brokerage HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededBrokerage_HK, 0.00)
        WHERE measure_name = 'FGen Ceded Brokerage HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_Commission_HK, 0.00)
        WHERE measure_name = 'FGen Commission HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededCommission_HK, 0.00)
        WHERE measure_name = 'FGen Ceded Commission HK';

        -- Claims
        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_GrossPaidClaim_SG, 0.00)
        WHERE measure_name = 'FGen Gross Loss ALAE Paid SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_GrossReserve_SG, 0.00)
        WHERE measure_name = 'FGen Gross Loss ALAE Reserves SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededPaidClaim_SG, 0.00)
        WHERE measure_name = 'FGen Ceded Loss ALAE Paid SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededReserve_SG, 0.00)
        WHERE measure_name = 'FGen Ceded Loss ALAE Reserves SG';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_GrossPaidClaim_HK, 0.00)
        WHERE measure_name = 'FGen Gross Loss ALAE Paid HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_GrossReserve_HK, 0.00)
        WHERE measure_name = 'FGen Gross Loss ALAE Reserves HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededPaidClaim_HK, 0.00)
      WHERE measure_name = 'FGen Ceded Loss ALAE Paid HK';

        UPDATE #MeasureResults
        SET src_value = ISNULL(@FGen_CededReserve_HK, 0.00)
        WHERE measure_name = 'FGen Ceded Loss ALAE Reserves HK';


        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';

        --Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
        -- and the new values inserted as part of the same task.
        BEGIN TRANSACTION;

        --SELECT * FROM #MeasureResults

        UPDATE ar
        SET ar.is_current = 0
        --SELECT ar.is_current
        FROM dbo.audit_result ar
            JOIN #MeasureResults mr
                ON ar.measure_key = mr.measure_key
        WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
        (
            measure_key,
            audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            is_current
        )
        SELECT DISTINCT
            measure_key,
            GETDATE() AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;

        /*	UPDATE 
		EDW_PREPROD.edw2.build_control 
	SET 
		control_value_date=GETDATE() 
	WHERE 
		control_name='premium_last_source_extract_date' */

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message2,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;
