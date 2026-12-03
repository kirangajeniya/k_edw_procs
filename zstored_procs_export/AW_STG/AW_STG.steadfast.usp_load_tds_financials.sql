-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_tds_financials


CREATE PROCEDURE [steadfast].[usp_load_tds_financials]
AS
SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

	SELECT	c.policyDisplayId ,
			c.SectionDetailCode ,
			( ISNULL(c.grossPremium,0 ) - ISNULL(p.grossPremium,0 )) AS grossPremium,
			( ISNULL(c.grossCommission,0 ) - ISNULL(p.grossCommission,0 )) AS grossCommission,
			( ISNULL(c.gst_rate,0 ) - ISNULL(p.gst_rate,0 )) AS gst_rate,
			( ISNULL(c.fsl_amount,0 ) - ISNULL(p.fsl_amount,0 )) AS fsl_amount,
			( ISNULL(c.gst_amount,0 ) - ISNULL(p.gst_amount,0 )) AS gst_amount,
			( ISNULL(c.gst_on_commission,0 ) - ISNULL(p.gst_on_commission,0 )) AS gst_on_commission,
			( ISNULL(c.stamp_amount,0 ) - ISNULL(p.stamp_amount,0 )) AS stamp_amount,
			( ISNULL(c.commission,0 ) - ISNULL(p.commission,0 )) AS commission,
			c.modificationNumber,
			c.edw_effectiveTimestamp AS effectiveTimestamp
	INTO	#premium_by_state_mvmt
	FROM	AW_SRC.socotra.premium_by_state_mvmt c
			LEFT JOIN AW_SRC.socotra.premium_by_state_mvmt p ON p.policyDisplayId = c.policyDisplayId
																AND p.SectionDetailCode = c.SectionDetailCode
																AND p.is_current = 0
			--INNER JOIN AW_SRC.socotra.policies pl ON pl.policyDisplayId = c.policyDisplayId
			--INNER JOIN AW_STG.steadfast.current_modifications cm ON cm.policyLocator = pl.policyLocator --AND cm.modification_number = c.modificationNumber
	WHERE	c.is_current = 1;

	/****Get current accounting period for handling future txns FX rates****/
	DECLARE @current_accountingperiod AS VARCHAR(8);
	SELECT @current_accountingperiod = REPLACE(CONVERT(VARCHAR(7), MAX(current_partition_date), 102), '.', '/')	FROM EDW_PREPROD.dbo.partition_manager;

    TRUNCATE TABLE steadfast.tds_financials;

    INSERT INTO steadfast.tds_financials
    (
        PolicySectionDetailCode,
        Time_TransactionDate,
        TransactionTypeCode,
        RevenueCode,
        PremiumFlag,
        OrigCurrencyCode,
        JournalTypeCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        EarningsStart,
        EarningsEnd,
        TotalEarningDays,
        policy_code,
        Time_AccountingPeriod,
        Time_AccountingDate,
		concatenated_audit_string,
		TransactionRef2
    )
    SELECT psdcode AS sectiondetailcode,
           d.new_transaction_date AS time_transactiondate,
           'PRM' AS transactionTypeCode,
           s.transactiontype AS revenueCode,
           CASE
               WHEN s.transactiontype = 'PRM' THEN
                   'Y'
               ELSE
                   '-9999'
           END AS premiumFlag,
           'AUD' AS origCurrencyCode,
           CASE
               WHEN s.transactiontype = 'PRM' THEN
                   '1'
               ELSE
                   '2'
           END AS JournalTypeCode,
           s.transactionAmount,
           s.transactionAmount * cur.ExchangeRate AS transactionAmountUSD,
           (cur.ExchangeRate) AS exchangeRate,
           p.PolicyInceptionDate AS earningsStart,
           p.MasterEndorsementEndDate AS earningsEnd,
           DATEDIFF(DAY, p.PolicyInceptionDate , p.MasterEndorsementEndDate) AS TotalEarningDays,
           p.PolicyCode AS policy_code,
           ap.kalido_join_date AS accounting_period,
           CONCAT(ap.kalido_join_date COLLATE DATABASE_DEFAULT, 'D01') AS accounting_date,
           modificationNumber,
		   s.modificationNumber AS TransactionRef2
    FROM
    (
        SELECT s.policyDisplayId,
               d.psdCode,
               SUM(d.transactionAmount) AS transactionAmount,
               d.transactionType,
               d.endorsementEffectiveTimestamp,
			   d.modificationNumber
        FROM   #premium_by_state_mvmt s
				CROSS APPLY
				(
					SELECT sectionDetailCode,
						   gst_amount,
						   'GAU',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   -grossCommission,
						   'BRK',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   grossPremium,
						   'PRM',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   fsl_amount,
						   'FSL',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   stamp_amount,
						   'QLD',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   -gst_on_commission,
						   'GBA',
						   effectiveTimestamp,
						   modificationNumber
					UNION ALL
					SELECT sectionDetailCode,
						   -commission,
						   'COM',
						   effectiveTimestamp,
						   modificationNumber

				) d (psdCode, transactionAmount, transactionType, endorsementEffectiveTimestamp, modificationNumber)
        GROUP BY policyDisplayId,
                 psdCode,
                 transactionType,
                 endorsementEffectiveTimestamp,
                 d.modificationNumber
    ) AS s
			JOIN AW_STG.steadfast.policy p ON p.PolicyCode = s.policyDisplayId
			CROSS APPLY AW_STG..get_transaction_date( CONVERT(DATE,endorsementEffectiveTimestamp), CONVERT(DATE,p.MasterEndorsementStartDate)  ) AS d
			JOIN Insight..accounting_periods ap ON d.accounting_period_key = ap.accounting_period_key
			JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cur ON cur.JoinMonth = iif(ap.accounting_period_code > @current_accountingperiod,@current_accountingperiod,ap.accounting_period_code) AND cur.ISOCode = 'AUD'
    WHERE	s.transactionAmount != 0.00
			AND s.transactionAmount * cur.ExchangeRate != 0.00;



    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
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
