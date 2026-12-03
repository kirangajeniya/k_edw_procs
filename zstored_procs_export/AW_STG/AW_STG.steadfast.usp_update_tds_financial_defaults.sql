-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_update_tds_financial_defaults


CREATE PROCEDURE [steadfast].[usp_update_tds_financial_defaults]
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

    UPDATE x
    SET RIPolicySectionDetailCode = ISNULL(RIPolicySectionDetailCode, '-9999'),
        x.TransactionBranchCode = 'AUS',
        x.TransactionInsurerCode = 'AWOZ',
        x.TransactionAssuredCode = '-9999',
        x.TransactionBrokerCode = '-9999',
        --x.concatenated_audit_string = CONCAT(PolicySectionDetailCode, '_', RevenueCode, '_0'),
        x.source_key = 13,
        x.AuditNumber = CONCAT(PolicySectionDetailCode, '_', RevenueCode, '_', concatenated_audit_string),
        x.transaction_product_dept_code = 'CMOT',
        x.ICPFlag = '-9999',
        x.LineOfBusinessCode = 'CM',
        x.TransactionASLOB = '-9999',
		x.TransactionRef1 = x.policy_code + '_' + x.concatenated_audit_string
    FROM steadfast.tds_financials x;

	UPDATE x
    SET x.concatenated_audit_string = AuditNumber
            FROM steadfast.tds_financials x;


    UPDATE TDS
    SET PolicyCoverageCode = x.PolicyCoverageCode,
        RIPolicyCoverageCode = x.RIPolicyCoverageCode,
        Participant_MajorParticipantCode = x.Participant_MajorParticipantCode,
        Participant_MinorParticipantCode = x.Participant_MinorParticipantCode,
        JournalTypeCode = x.JournalTypeCode,
        GrossRICode = x.GrossRICode,
        AccumulationSequence = CASE WHEN tds.revenuecode IN ('BRK','COM') THEN '2' ELSE '1' END,--x.AccumulationSequence,
        CededPremiumPercentage = x.CededPremiumPercentage,
        StatsLedgerSeq = x.StatsLedgerSeq,
        Participant_ShareOfWhole = x.Participant_ShareOfWhole,
        StatsHeaderSeq = x.StatsHeaderSeq,
        PayeeCode = x.PayeeCode,
        ClaimsSectionCode = x.ClaimsSectionCode,
        StatsSecSeq = x.StatsSecSeq,
        StatsAmtSeq = x.StatsAmtSeq,
        StatsPostingSeq = x.StatsPostingSeq,
        OrigBrkrCode = x.OrigBrkrCode,
        NarrativeGroupCode = x.NarrativeGroupCode,
        PreAllocationGroup = x.PreAllocationGroup
    FROM AW_STG.steadfast.tds_financials TDS
        CROSS APPLY
    (
        SELECT TOP 1
               PolicyCoverageCode,
               RIPolicyCoverageCode,
               Participant_MajorParticipantCode,
               Participant_MinorParticipantCode,
               JournalTypeCode,
               GrossRICode,
               PremiumFlag,
               --AccumulationSequence,
               CededPremiumPercentage,
               StatsLedgerSeq,
               Participant_ShareOfWhole,
               StatsHeaderSeq,
               PayeeCode,
               ClaimsSectionCode,
               StatsSecSeq,
               StatsAmtSeq,
               StatsPostingSeq,
               OrigBrkrCode,
               NarrativeGroupCode,
               TransactionRef1,
               --SettlementDueDate,
               PreAllocationGroup
        FROM EDW_Staging.dbo.STG_TDS_Financials_premium
        WHERE GrossRICode = 1
    ) AS x;


    UPDATE tds
    SET tds.Time_AdjustedAccountingPeriod = tds.Time_AccountingPeriod,
        tds.Time_ReportingDate = tds.Time_AccountingDate,
        tds.Time_EntryDate = d_act.kalido_join_date,
        tds.Time_GeniusTransactionDate = d_act.kalido_join_date,
        tds.Time_AccountedToDate = d_act_to.kalido_join_date,
        tds.Time_AccountedFromDate = d_act_from.kalido_join_date,
		tds.RevenueCode = CASE WHEN tds.RevenueCode = 'QLD' THEN
				   CASE
					   WHEN tds.PolicySectionDetailCode LIKE '%/%' THEN
						   CASE
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 18, 3) = 'SA' THEN
								   'SAU'
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 18, 3) = 'NT' THEN
								   'NTT'
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 18, 3) = 'WA' THEN
								   'WAU'
							   ELSE
								   SUBSTRING(tds.PolicySectionDetailCode, 18, 3)
						   END
					   ELSE
						   CASE
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 15, 3) = 'SA' THEN
								   'SAU'
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 15, 3) = 'NT' THEN
								   'NTT'
							   WHEN SUBSTRING(tds.PolicySectionDetailCode, 15, 3) = 'WA' THEN
								   'WAU'
							   ELSE
								   SUBSTRING(tds.PolicySectionDetailCode, 15, 3)
						   END
				   END
           ELSE--if not QLD
               tds.RevenueCode
       END
    FROM AW_STG.steadfast.tds_financials tds
        JOIN ETL.dbo.day d_act
            ON CAST(tds.Time_TransactionDate AS DATE) = d_act.sql_date
        JOIN ETL.dbo.day d_act_to
            ON CAST(tds.EarningsEnd AS DATE) = d_act_to.sql_date
        JOIN ETL.dbo.day d_act_from
            ON CAST(tds.EarningsStart AS DATE) = d_act_from.sql_date;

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

