-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_post_build_edw_2


CREATE PROCEDURE dbo.usp_load_rs_direct_account_post_build_edw_2
  (
    @p_source_key TINYINT
  )
AS
	/*****************************************************************************
	**		Name:	usp_update_rs_direct_account_genius
	**		Desc:	Applies allocation updates to RSDA
	**	 			
	**
	**		Date:		    Author:			         Description:
	**		----------	------------	       ---------------------------------------
	**		2021-01-18	Robert Mc Gonigle		Initial version
	**		2025-05-02  Vl.Savchuk				DENG-59 Updating of records created by current build only
	******************************************************************************/

    SET NOCOUNT ON;
    -- SET ANSI_WARNINGS OFF    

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

		DECLARE @vdt_partition_date DATETIME
		SELECT  @vdt_partition_date = current_partition_date FROM EDW_PREPROD.dbo.partition_manager	WHERE table_name = 'ALL'
				
		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

		if isnull(@p_source_key,1) = 1
        BEGIN
            GOTO ENDPROC
        END



		IF (@p_source_key = 2)  -- Genius
		BEGIN

--update tds allocation
-- We have to update all the allocation fields in the tds as the edw 2 build will not detect changes in those fields in edw_staging and update the tds, unlike kalido/edw1.
-- And as the source audit number doesn't change when an allocation change is made, we won't see a new transaction make its way into the tds.

--we would need to update both dbo tds and edw2 tds

--dbo
                UPDATE  rs
                SET     ALLOCATION_STATUS = ax1.BE_ID
                        , TOTALLOCAMTORIG = zse5.E5TARH
                        , TOTALLOCAMTUSD = zse5.E5TARE
                        , CLOSEDAMTORIG = zse5.E5TARC
                        , CLOSEDAMTUSD = zse5.E5TARA
                        , WRITEOFFAMTORIG = zse5.E5E5A7
                        , WRITEOFFAMTUSD = zse5.E5E5A8
                        , WRITEOFFAMTSETT = zse5.E5B347
                        , SETTLEEXCDIFFUSD = zse5.E5E5AA
                FROM    EDW_PREPROD.dbo.TDS_ACCOUNT rs
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            CONVERT(VARCHAR(10), E5TARI) COLLATE Latin1_General_CI_AI E5TARI
                                            , E5TARH
                                            , E5TARE
                                            , E5TARC
                                            , E5TARA
                                            , E5E5A7
                                            , E5E5A8
                                            , E5B347
                                            , E5E5AA
                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AuditNumber
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        --AND ax.ALLOC_CD <> zse5.E5TARI
                        --should we check TOTALLOCAMTORIG diff here also? yes, otherwise we will miss records e.g. 4494274 whose status didn't change from 'Partially Allocated'
                        AND (ax.ALLOC_CD <> zse5.E5TARI
                        OR rs.TOTALLOCAMTORIG <> zse5.E5TARH
                        OR rs.TOTALLOCAMTUSD <> zse5.E5TARE
                        OR rs.CLOSEDAMTORIG <> zse5.E5TARC
                        OR rs.CLOSEDAMTUSD <> zse5.E5TARA
                        OR rs.WRITEOFFAMTORIG <> zse5.E5E5A7
                        OR rs.WRITEOFFAMTUSD <> zse5.E5E5A8
                        OR rs.WRITEOFFAMTSETT <> zse5.E5B347
                        OR rs.SETTLEEXCDIFFUSD <> zse5.E5E5AA
                        )

--edw2
                UPDATE  rs
                SET     ALLOCATION_STATUS = ax1.old_be_id
                        , TOTALLOCAMTORIG = zse5.E5TARH
                        , TOTALLOCAMTUSD = zse5.E5TARE
                        , CLOSEDAMTORIG = zse5.E5TARC
                        , CLOSEDAMTUSD = zse5.E5TARA
                        , WRITEOFFAMTORIG = zse5.E5E5A7
                        , WRITEOFFAMTUSD = zse5.E5E5A8
                        , WRITEOFFAMTSETT = zse5.E5B347
                        , SETTLEEXCDIFFUSD = zse5.E5E5AA
                FROM    edw_preprod.edw2.tds_direct_account rs
                
                        INNER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ax ON ax.old_be_id = rs.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            CONVERT(VARCHAR(10), E5TARI) COLLATE Latin1_General_CI_AI E5TARI
                                            , E5TARH
                                            , E5TARE
                                            , E5TARC
                                            , E5TARA
                                            , E5E5A7
                                            , E5E5A8
                                            , E5B347
                                            , E5E5AA
                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AuditNumber
                        LEFT OUTER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                AND rs.source_key = 2
                        --AND ax.ALLOC_CD <> zse5.E5TARI
                        --should we check TOTALLOCAMTORIG diff here also? yes, otherwise we will miss records e.g. 4494274 whose status didn't change from 'Partially Allocated'
                        AND (ax.ALLOC_CD <> zse5.E5TARI
                        OR rs.TOTALLOCAMTORIG <> zse5.E5TARH
                        OR rs.TOTALLOCAMTUSD <> zse5.E5TARE
                        OR rs.CLOSEDAMTORIG <> zse5.E5TARC
                        OR rs.CLOSEDAMTUSD <> zse5.E5TARA
                        OR rs.WRITEOFFAMTORIG <> zse5.E5E5A7
                        OR rs.WRITEOFFAMTUSD <> zse5.E5E5A8
                        OR rs.WRITEOFFAMTSETT <> zse5.E5B347
                        OR rs.SETTLEEXCDIFFUSD <> zse5.E5E5AA
                        )

		--RSDA update from dbo tds
        UPDATE  rs
        SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
                TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
                TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
                CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
                CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
                WRITE_OFF_AMT_ORIG = WRITEOFFAMTORIG ,
                WRITEOFFAMTSETT = tds.WRITEOFFAMTSETT ,
                WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
                SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
                TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
                --SELECT *
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                INNER JOIN ( SELECT DISTINCT
                                    AuditNumber ,
                                    StatsHeaderSeq ,
                                    StatsPostingSeq ,
                                    StatsLedgerSeq ,
                                    ALLOCATION_STATUS ,
                                    TOTALLOCAMTORIG ,
                                    TOTALLOCAMTUSD ,
                                    CLOSEDAMTORIG ,
                                    CLOSEDAMTUSD ,
                                    WRITEOFFAMTORIG ,
                                    WRITEOFFAMTSETT ,
                                    WRITEOFFAMTUSD ,
                                    SETTLEEXCDIFFUSD ,
                                    ISNULL(CLOSEDAMTORIG, 0)
                                    - ISNULL(TOTALLOCAMTORIG, 0)
                                    - ISNULL(WRITEOFFAMTORIG, 0) AS TOT_UNALLOCATED_ORIG ,
                                    ISNULL(CLOSEDAMTUSD, 0)
                                    - ISNULL(TOTALLOCAMTUSD, 0)
                                    - ISNULL(WRITEOFFAMTUSD, 0)
                                    - ISNULL(SETTLEEXCDIFFUSD, 0) AS TOT_UNALLOCATED_USD
                             FROM   EDW_PREPROD.dbo.TDS_ACCOUNT tds
                           ) tds ON tds.AuditNumber = rs.AuditNumber
                                    AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
                                    AND tds.StatsPostingSeq = rs.StatsPostingSeq
                                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
        WHERE   1 = 1
			AND rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.source_key = 2
            --AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS  -- this field does not seem reliable - can match tds but the allocated amounts can be wrong
            AND (rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS
					    OR rs.TOT_UNALLOCATED_ORIG <> tds.TOT_UNALLOCATED_ORIG
            OR rs.TOT_ALLOC_AMT_USD <> tds.TOTALLOCAMTUSD)

--RSDA update from edw2 tds
        UPDATE  rs
        SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
                TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
                TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
                CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
                CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
                WRITE_OFF_AMT_ORIG = WRITEOFFAMTORIG ,
                WRITEOFFAMTSETT = tds.WRITEOFFAMTSETT ,
                WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
                SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
                TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                INNER JOIN ( SELECT DISTINCT
                                    AuditNumber ,
                                    StatsHeaderSeq ,
                                    StatsPostingSeq ,
                                    StatsLedgerSeq ,
                                    ALLOCATION_STATUS ,
                                    TOTALLOCAMTORIG ,
                                    TOTALLOCAMTUSD ,
                                    CLOSEDAMTORIG ,
                                    CLOSEDAMTUSD ,
                                    WRITEOFFAMTORIG ,
                                    WRITEOFFAMTSETT ,
                                    WRITEOFFAMTUSD ,
                                    SETTLEEXCDIFFUSD ,
                                    ISNULL(CLOSEDAMTORIG, 0)
                                    - ISNULL(TOTALLOCAMTORIG, 0)
                                    - ISNULL(WRITEOFFAMTORIG, 0) AS TOT_UNALLOCATED_ORIG ,
                                    ISNULL(CLOSEDAMTUSD, 0)
                                    - ISNULL(TOTALLOCAMTUSD, 0)
                                    - ISNULL(WRITEOFFAMTUSD, 0)
                                    - ISNULL(SETTLEEXCDIFFUSD, 0) AS TOT_UNALLOCATED_USD
                                    --, insert_datetime
                                    --,accounting_period_date, TRANSACTION_DATE
                             FROM   edw_preprod.edw2.tds_direct_account tds
                           ) tds ON tds.AuditNumber = rs.AuditNumber
                                    AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
                                    AND tds.StatsPostingSeq = rs.StatsPostingSeq
                                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
        WHERE   1 = 1
		AND rs.accounting_period_date = @vdt_partition_date
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        AND rs.source_key = 2
                --AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS  -- this field does not seem reliable - can match tds but the allocated amounts can be wrong
                AND (rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS
					      OR rs.TOT_UNALLOCATED_ORIG <> tds.TOT_UNALLOCATED_ORIG
                OR rs.TOT_ALLOC_AMT_USD <> tds.TOTALLOCAMTUSD)


--update dbo tds SettlementDue_DT
                UPDATE  rs
                SET     SettlementDue_DT = zse5.SettlementDueDate
                FROM    EDW_PREPROD.dbo.TDS_ACCOUNT rs
                
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            E5SIDT

                                            , CASE WHEN LEN(E5SIDT) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                END As SettlementDueDate 


                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AuditNumber
                WHERE   1 = 1
                        AND (rs.SettlementDue_DT <> zse5.SettlementDueDate)



--update edw2 tds SettlementDue_DT
                UPDATE  rs
                SET     SettlementDue_DT = zse5.SettlementDueDate
                FROM    edw_preprod.edw2.tds_direct_account rs
                
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            E5SIDT

                                            , CASE WHEN LEN(E5SIDT) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                END As SettlementDueDate 


                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AuditNumber
                WHERE   1 = 1
                AND rs.source_key = 2
                        AND (rs.SettlementDue_DT <> zse5.SettlementDueDate)


	-- RSDA - update settlementDue_DT from edw2 tds
			UPDATE  rs
			SET      SettlementDue_DT = tds.SettlementDue_DT
      --SELECT rs.AuditNumber, rs.SettlementDue_DT, tds.SettlementDue_DT
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
					INNER JOIN ( SELECT DISTINCT
										AuditNumber ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
									     tds.SettlementDue_DT
								 FROM   edw_preprod.edw2.tds_direct_account  tds
							   ) tds ON tds.AuditNumber = rs.AuditNumber
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
										AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
			WHERE   1 = 1
				AND rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.SettlementDue_DT <> tds.SettlementDue_DT

	-- RSDA - update settlementDue_DT from dbo tds
			UPDATE  rs
			SET      SettlementDue_DT = tds.SettlementDue_DT
      --SELECT rs.AuditNumber, rs.SettlementDue_DT, tds.SettlementDue_DT
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
					INNER JOIN ( SELECT DISTINCT
										AuditNumber ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
									     tds.SettlementDue_DT
								 FROM   EDW_PREPROD.dbo.TDS_ACCOUNT  tds
							   ) tds ON tds.AuditNumber = rs.AuditNumber
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
										AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
			WHERE   1 = 1
				AND rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.SettlementDue_DT <> tds.SettlementDue_DT

          END -- Genius
ENDPROC:

		if (@p_source_key = 1)
        BEGIN
			UPDATE RSDA
				SET 
					RSDA.BANK_ACCT_DESC = TDS.BankAccountDesc,
					RSDA.WRITE_OFF_AMT_USD = TDS.WriteOffAmountUSD,
					RSDA.CLSD_AMT_ORIG = TDS.ClosedAmountOrig,
					RSDA.CLSD_AMT_USD = TDS.ClosedAmountUSD,
					RSDA.SETTLE_EXC_DIFF_USD = TDS.SettlementExchangeDifferenceUSD,
					RSDA.TOT_ALLOC_AMT_ORIG = TDS.TotAllocAmtOrig,
					RSDA.TOT_ALLOC_AMT_USD = TDS.TotAllocAmtUSD,
					RSDA.TOT_UNALLOCATED_ORIG = 0,
					RSDA.TOT_UNALLOCATED_USD = 0,
					RSDA.WRITE_OFF_AMT_ORIG = 0,
					RSDA.WRITEOFFAMTSETT = TDS.WriteOffAmountSettlement,
					RSDA.CLSD_AMT_SETT = TDS.ClosedAmountSettlement,
					RSDA.SETTLE_EXC_DIFF_SETT = ISNULL(TDS.SettlementExchangeDifferenceSettlement, 0)
			FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RSDA
				INNER JOIN EDW_Staging.openbox.TDS_Account TDS ON RSDA.AuditNumber = TDS.AuditNumber COLLATE DATABASE_DEFAULT
			WHERE
				RSDA.accounting_period_date = @vdt_partition_date AND
				(RSDA.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDA.accounting_period_date, RSDA.insert_datetime, @builds_count) = 1 ) AND
				RSDA.POLICY_SOURCE = 'OPENBOX' AND
                CAST(tds.Time_TransactionDate AS DATETIME) > GETDATE() - 15
				AND (
					ISNULL(RSDA.BANK_ACCT_DESC,'') COLLATE DATABASE_DEFAULT <> ISNULL(TDS.BankAccountDesc,'') OR
					RSDA.WRITE_OFF_AMT_USD <> TDS.WriteOffAmountUSD OR
					RSDA.CLSD_AMT_ORIG <> TDS.ClosedAmountOrig OR
					RSDA.CLSD_AMT_USD <> TDS.ClosedAmountUSD OR
					RSDA.SETTLE_EXC_DIFF_USD <> TDS.SettlementExchangeDifferenceUSD OR
					RSDA.TOT_ALLOC_AMT_ORIG <> TDS.TotAllocAmtOrig OR
					RSDA.TOT_ALLOC_AMT_USD <> TDS.TotAllocAmtUSD OR
					RSDA.TOT_UNALLOCATED_ORIG <> 0 OR
					RSDA.TOT_UNALLOCATED_USD <> 0 OR
					RSDA.WRITE_OFF_AMT_ORIG <> 0 OR
					RSDA.WRITEOFFAMTSETT <> TDS.WriteOffAmountSettlement OR
					RSDA.CLSD_AMT_SETT <> TDS.ClosedAmountSettlement OR
					RSDA.SETTLE_EXC_DIFF_SETT <> ISNULL(TDS.SettlementExchangeDifferenceSettlement, 0)
				)
        END


        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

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
            = 'Error: Running usp_load_rs_direct_account_post_build_edw_2 between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

