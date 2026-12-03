-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_post_build_edw_2


--exec EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_post_build_edw_2 2

CREATE PROCEDURE dbo.usp_load_rs_direct_underwriting_post_build_edw_2
  (
    @p_source_key TINYINT
  )
AS
	/*****************************************************************************
	**		Name:	usp_update_rs_direct_account_genius
	**		Desc:	Applies allocation updates to RSDU
	**	 			
	**
	**		Date:		    Author:			         Description:
	**		----------	------------	       ---------------------------------------
	**		2021-01-18	Robert Mc Gonigle		Initial version
	**      2023-06-01 Masha Shtaveman			Claim Section update for Genius payments (-9999 claim section is result of the timing issue)
	**		2025-05-09	Vl.Savchuk				DENG-59 Updating of RS_DIRECT_* records created by current build only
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
			  SELECT  @vdt_partition_date = current_partition_date
			  FROM    EDW_PREPROD.dbo.partition_manager
			  WHERE   table_name = 'ALL'
        --SELECT @vdt_partition_date

		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

		if isnull(@p_source_key,1) = 1
        BEGIN
            GOTO ENDPROC
        END


-- THIS CODE IS NOT PERFORMING CORRECTLY. THE ALLOCATION VALUES GENERATED ARE INCORRECT
--   ALSO, IT IS BELIEVED THE ALLOCATION FIELDS ARE NOT IN USE ANYWAY.
		IF (@p_source_key = 2)  -- Genius
		BEGIN

-- update allocation statuses for Genius mismatches
-- Direct Underwriting
-- code taken from SRC_GENIUS_DB.dbo.usp_DataCleanup and EDW_PREPROD.dbo.usp_rs_post_switch_update as part of EDW2 Genius integration

-- We have to update all the allocation fields in the tds as the edw 2 build will not detect changes in those fields in edw_staging and update the tds, unlike kalido/edw1.
-- And as the source audit number doesn't change when an allocation change is made, we won't see a new transaction make its way into the tds.

--we would need to update both dbo tds and edw2 tds. why? no point updating dbo tds? it's not going anywhere.
--there is a point, if we don't update the dbo tds, we won't update any records before the Genius EDW 2 integration

--SELECT MIN(AUDIT_NBR) FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING WHERE AUDIT_NBR NOT IN ('1', '1000002')
--SELECT * FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING WHERE AUDIT_NBR IN ('1', '1000002')

--SELECT MIN(AUDIT_NBR) FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING WHERE source_key = 2 AND AUDIT_NBR NOT IN ('1')--, '1000002')

      IF EXISTS ( SELECT  *
                  FROM    tempdb.dbo.sysobjects
                  WHERE   id = OBJECT_ID('tempdb.dbo.#TDS_interTransactionBase') )
      DROP TABLE #TDS_interTransactionBase;

	CREATE TABLE #TDS_interTransactionBase (
		[AuditNumber] [decimal](9, 0) NULL,
    ALLOC_CD [char](1) NULL,
		[ClosedAmtOrig] [decimal](15, 2) NULL,
		[ClosedAmtAcct] [decimal](15, 2) NULL,
		[TotAllocAmtOrig] [decimal](15, 2) NULL,
		[TotAllocAmtUSD] [decimal](15, 2) NULL,
		[SettXDiffUSD] [decimal](15, 2) NULL,
		[WriteOffOrig] [decimal](15, 2) NULL,
		[WriteOffUSD] [decimal](15, 2) NULL,
		[WriteOffSett] [decimal](15, 2) NULL,
		[INCASAccumulationSequence] [decimal](5, 0) NULL,
    [INCASAmountCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
    --,[E5E5D2] [decimal](7, 0) NULL
    )
    
    --minute runtime
  Insert into #TDS_interTransactionBase
	(	[AuditNumber] 
    , ALLOC_CD
		, [ClosedAmtOrig] 
		, [ClosedAmtAcct] 
		, [TotAllocAmtOrig] 
		, [TotAllocAmtUSD] 
		, [SettXDiffUSD] 
		, [WriteOffOrig] 
		, [WriteOffUSD] 
		, [WriteOffSett] 
    , [INCASAccumulationSequence]
    , [INCASAmountCode]
    --, E5E5D2
 )

      SELECT DISTINCT
            --CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI AS AuditNumber,
            --CONVERT(VARCHAR(10), E5TARI) COLLATE Latin1_General_CI_AI AS ALLOC_CD
              E5TAQV AS AuditNumber
            , E5TARI AS ALLOC_CD
            , E5TARC AS ClosedAmtOrig
            , E5TARA AS ClosedAmtAcct
            , E5TARH AS TotAllocAmtOrig
            , E5TARE AS TotAllocAmtUSD
            , E5E5AA AS SettXDiffUSD
            , E5E5A7 AS WriteOffOrig
            , E5E5A8 AS WriteOffUSD
            , E5B347 AS WriteOffSett
            , ICRUREP.IADOSQ AS INCASAccumulationSequence
            , ZSE3.E3AMCD AS INCASAmountCode
            --, ZSE5.E5E5D2  -- allocation date
      --INTO #TDS_interTransactionBase
      FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5
      LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 
      ON ZSE5.E5E0CD = ZSE3.E3E0CD 
      AND ZSE5.E5E6CD = ZSE3.E3E6CD 
      JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
      ON ICRUREP.IAAMCD = ZSE3.E3AMCD -- INCAS Amount Code
      WHERE 1 = 1
      --AND (E5TAQV = 1 OR E5TAQV >= 1000002)  -- these are the earliest audit numbers in rsdu
      AND CAST((CASE WHEN LEN(ZSE5.E5E5D2) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2),
                                                              2, 6))), 2)
                                END) as datetime)
                                >= @vdt_partition_date
      --ZSE5.E5E5D2

      --2,218,100
      --1,717,444
       --SELECT TOp 10 * FROM #TDS_interTransactionBase WHERE AuditNumber < 1000002 ORDER BY AuditNumber
       --SELECT COUNT(*) FROM #TDS_interTransactionBase WHERE AuditNumber < 1000002
       /*
       SELECT TOp 10 [AuditNumber] 
    , ALLOC_CD
		, [ClosedAmtOrig] 
		, [ClosedAmtAcct] 
		, [TotAllocAmtOrig] 
		, [TotAllocAmtUSD] 
		, [SettXDiffUSD] 
		, [WriteOffOrig] 
		, [WriteOffUSD] 
		, [WriteOffSett] 
    , [INCASAccumulationSequence]
    , [INCASAmountCode]
    , E5E5D2
       , CASE WHEN LEN(E5E5D2) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 2)
                                END As AllocationDate 
       , CAST((CASE WHEN LEN(E5E5D2) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5E5D2),
                                                              2, 6))), 2)
                                END) as datetime) As AllocationDate 
     FROM #TDS_interTransactionBase WHERE E5E5D2 != 0 
     ORDER BY AuditNumber DESC
     */
    


      IF EXISTS ( SELECT  *
                  FROM    tempdb.dbo.sysobjects
                  WHERE   id = OBJECT_ID('tempdb.dbo.#TDS_interTransactionBaseAllocationAmounts') )
      DROP TABLE #TDS_interTransactionBaseAllocationAmounts;

	CREATE TABLE #TDS_interTransactionBaseAllocationAmounts (
		[AuditNumber] [int] NULL,
		[ClosedAmtOrig] [decimal](15, 2) NULL,
		[ClosedAmtAcct] [decimal](15, 2) NULL,
		[TotAllocAmtOrig] [decimal](15, 2) NULL,
		[TotAllocAmtUSD] [decimal](15, 2) NULL,
		[SettXDiffUSD] [decimal](15, 2) NULL,
		[WriteOffOrig] [decimal](15, 2) NULL,
		[WriteOffUSD] [decimal](15, 2) NULL,
		[WriteOffSett] [decimal](15, 2) NULL,
		[Count_AccumulationSequence] [int] NULL
	)

	Insert into #TDS_interTransactionBaseAllocationAmounts
	(	[AuditNumber] 
		, [ClosedAmtOrig] 
		, [ClosedAmtAcct] 
		, [TotAllocAmtOrig] 
		, [TotAllocAmtUSD] 
		, [SettXDiffUSD] 
		, [WriteOffOrig] 
		, [WriteOffUSD] 
		, [WriteOffSett] 
		, [Count_AccumulationSequence] )


    --				SELECT AuditNumber 
				--		, COUNT(INCASAccumulationSequence) AS Count_AccumulationSequence
				--		FROM         #TDS_interTransactionBase
				--GROUP BY AuditNumber
    --    HAVING COUNT(INCASAccumulationSequence) = 0

				SELECT AuditNumber 
						, round((SUM(ClosedAmtOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS ClosedAmtOrig 
						, round((SUM(ClosedAmtAcct) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS ClosedAmtAcct 
						, round((SUM(TotAllocAmtOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS TotAllocAmtOrig 
						, round((SUM(TotAllocAmtUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS TotAllocAmtUSD 
						, round((SUM(SettXDiffUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS SettXDiffUSD 
						, round((SUM(WriteOffOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS WriteOffOrig 
						, round((SUM(WriteOffUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS WriteOffUSD 
						, round((SUM(WriteOffSett) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) AS WriteOffSett 
						, COUNT(INCASAccumulationSequence) AS Count_AccumulationSequence
						FROM         #TDS_interTransactionBase
				GROUP BY AuditNumber
        HAVING COUNT(INCASAccumulationSequence) != 0

	-- updates account measures so no doubling occcurs
	UPDATE    #TDS_interTransactionBase
	SET              
		ClosedAmtOrig = amts.ClosedAmtOrig
		, ClosedAmtAcct = amts.ClosedAmtAcct
		, TotAllocAmtOrig = amts.TotAllocAmtOrig
		, TotAllocAmtUSD = amts.TotAllocAmtUSD
		, SettXDiffUSD = amts.SettXDiffUSD
		, WriteOffOrig = amts.WriteOffOrig
		, WriteOffUSD = amts.WriteOffUSD
		, WriteOffSett = amts.WriteOffSett
	FROM         #TDS_interTransactionBase trxbase 
					INNER JOIN  #TDS_interTransactionBaseAllocationAmounts amts 
						ON  trxbase.AuditNumber = amts.AuditNumber

       --SELECT TOp 10
       --AuditNumber, ClosedAmtOrig, ClosedAmtAcct, TotAllocAmtOrig, TotAllocAmtUSD, SettXDiffUSD, WriteOffOrig, WriteOffUSD, WriteOffSett
       --, INCASAmountCode, ALLOC_CD, INCASAccumulationSequence
       --FROM #TDS_interTransactionBase WHERE AuditNumber = 4602502 ORDER BY INCASAmountCode

--dbo tds update

                UPDATE  rs
                SET     ALLOCATION_STATUS = ax1.BE_ID
                        , TOT_ALLOC_AMT_ORIG = zse5.TotAllocAmtOrig
                        , TOT_ALLOC_AMT_USD = zse5.TotAllocAmtUSD
                        , CLOSED_AMT_ORIG = zse5.ClosedAmtOrig
                        , CLOSED_AMT_USD = zse5.ClosedAmtAcct
                        , WRITEOFF_AMT_ORIG = zse5.WriteOffOrig
                        , WRITEOFF_AMT_USD = zse5.WriteOffUSD
                        , WRITEOFF_AMT_SETT = zse5.WriteOffSett
                        , SETTLE_EXC_DIFF_USD = zse5.SettXDiffUSD
                --SELECT TOP 10 rs.*
                 FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING rs
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MASTER_POLICY
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND attp.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT DISTINCT
                                        CONVERT(VARCHAR(10), AuditNumber) COLLATE Latin1_General_CI_AI AS AuditNumber,
                                        CONVERT(VARCHAR(10), ALLOC_CD) COLLATE Latin1_General_CI_AI AS ALLOC_CD
		                                  , ClosedAmtOrig
		                                  , ClosedAmtAcct
		                                  , TotAllocAmtOrig
		                                  , TotAllocAmtUSD
		                                  , SettXDiffUSD
		                                  , WriteOffOrig
		                                  , WriteOffUSD
		                                  , WriteOffSett
                                     FROM #TDS_interTransactionBase
                                   ) zse5 ON zse5.AuditNumber = rs.AUDIT_NBR
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.ALLOC_CD
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        --AND ax.ALLOC_CD <> zse5.E5TARI
			                  AND attp.POLICY_SOURCE = 'Genius'
                        --should we check TOTALLOCAMTORIG diff here also? yes, otherwise we will miss records e.g. 4494274 whose status didn't change from 'Partially Allocated'
                        AND (ax.ALLOC_CD <> zse5.ALLOC_CD
                        OR rs.TOT_ALLOC_AMT_ORIG <> zse5.TotAllocAmtOrig
                        OR rs.TOT_ALLOC_AMT_USD <> zse5.TotAllocAmtUSD
                        OR rs.CLOSED_AMT_ORIG <> zse5.ClosedAmtOrig
                        OR rs.CLOSED_AMT_USD <> zse5.ClosedAmtAcct
                        OR rs.WRITEOFF_AMT_ORIG <> zse5.WriteOffOrig
                        OR rs.WRITEOFF_AMT_USD <> zse5.WriteOffUSD
                        OR rs.WRITEOFF_AMT_SETT <> zse5.WriteOffSett
                        OR rs.SETTLE_EXC_DIFF_USD <> zse5.SettXDiffUSD
                        )

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
 
 --edw2 tds update
 UPDATE  rs
                SET     ALLOCATION_STATUS = ax1.old_be_id
                        , TOT_ALLOC_AMT_ORIG = zse5.TotAllocAmtOrig
                        --, TOTALLOCAMTUSD = zse5.TotAllocAmtUSD
                        , CLOSED_AMT_ORIG = zse5.ClosedAmtOrig
                        --, CLOSEDAMTUSD = zse5.ClosedAmtAcct
                        , WRITEOFF_AMT_ORIG = zse5.WriteOffOrig
                        , WRITEOFF_AMT_USD = zse5.WriteOffUSD
                        , WRITEOFF_AMT_SETT = zse5.WriteOffSett
                        , SETTLE_EXC_DIFF_USD = zse5.SettXDiffUSD
                        --SELECT TOP 10 rs.*
                FROM    EDW_PREPROD.edw2.TDS_DIRECT_UNDERWRITING rs
--                SELECT * FROM EDW_PREPROD.cognos.ATT_ALLOC_STATUS
                --WHERE source_key = 2 AND ALLOCATION_STATUS IS NOT NULL
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MASTER_POLICY
                        INNER JOIN EDW_PREPROD.cognos.ATT_PLCY attp ON attp.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT = mpd.MSTR_PLCY_CD AND attp.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ax ON ax.old_be_id = rs.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN (SELECT DISTINCT
                                        CONVERT(VARCHAR(10), AuditNumber) COLLATE Latin1_General_CI_AI AS AuditNumber,
                                        CONVERT(VARCHAR(10), ALLOC_CD) COLLATE Latin1_General_CI_AI AS ALLOC_CD
		                                  , ClosedAmtOrig
		                                  , ClosedAmtAcct
		                                  , TotAllocAmtOrig
		                                  , TotAllocAmtUSD
		                                  , SettXDiffUSD
		                                  , WriteOffOrig
		                                  , WriteOffUSD
		                                  , WriteOffSett
                                     FROM #TDS_interTransactionBase
                                   ) zse5 ON zse5.AuditNumber = rs.AUDIT_NBR
                        LEFT OUTER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD COLLATE DATABASE_DEFAULT = zse5.ALLOC_CD
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        --AND ax.ALLOC_CD <> zse5.E5TARI
			AND rs.source_key = 2
			AND attp.POLICY_SOURCE = 'Genius'
      --AND rs.AUDIT_NBR = '4602502'
                        --should we check TOTALLOCAMTORIG diff here also? yes, otherwise we will miss records e.g. 4494274 whose status didn't change from 'Partially Allocated'
                        AND (ax.ALLOC_CD <> zse5.ALLOC_CD
                        OR rs.TOT_ALLOC_AMT_ORIG <> zse5.TotAllocAmtOrig
                        --OR rs.TOT_ALLOC_AMT_USD <> zse5.TotAllocAmtUSD
                        OR rs.CLOSED_AMT_ORIG <> zse5.ClosedAmtOrig
                        --OR rs.CLOSED_AMT_USD <> zse5.ClosedAmtAcct
                        OR rs.WRITEOFF_AMT_ORIG <> zse5.WriteOffOrig
                        OR rs.WRITEOFF_AMT_USD <> zse5.WriteOffUSD
                        OR rs.WRITEOFF_AMT_SETT <> zse5.WriteOffSett
                        OR rs.SETTLE_EXC_DIFF_USD <> zse5.SettXDiffUSD
                        )

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		--RSDU update from dbo tds
        UPDATE  rs
        SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
                TOT_ALLOC_AMT_ORIG = tds.TOT_ALLOC_AMT_ORIG ,
                TOT_ALLOC_AMT_USD = (tds.TOT_ALLOC_AMT_ORIG * rs.FINANCIALS_EXCHANGE_RATE),
                CLSD_AMT_ORIG = tds.CLOSED_AMT_ORIG ,
                CLSD_AMT_USD = (tds.CLOSED_AMT_ORIG * rs.FINANCIALS_EXCHANGE_RATE),
                WRITE_OFF_AMT_ORIG = WRITEOFF_AMT_ORIG ,
                WRITEOFFAMTSETT = tds.WRITEOFF_AMT_SETT ,
                WRITE_OFF_AMT_USD = tds.WRITEOFF_AMT_USD ,
                SETTLE_EXC_DIFF_USD = tds.SETTLE_EXC_DIFF_USD ,
                TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
	FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN ( SELECT DISTINCT
                                    AUDIT_NBR ,
                                    StatsHeaderSeq ,
                                    StatsPostingSeq ,
                                    StatsLedgerSeq ,
                                    StatsSecSeq ,
				                            StatsAmtSeq,
                                    ALLOCATION_STATUS ,
                                    TOT_ALLOC_AMT_ORIG ,
                                    --TOTALLOCAMTUSD ,
                                    CLOSED_AMT_ORIG ,
                                    --CLOSEDAMTUSD ,
                                    WRITEOFF_AMT_ORIG ,
                                    WRITEOFF_AMT_SETT ,
                                    WRITEOFF_AMT_USD ,
                                    SETTLE_EXC_DIFF_USD ,
                                    ISNULL(CLOSED_AMT_ORIG, 0)
                                    - ISNULL(TOT_ALLOC_AMT_ORIG, 0)
                                    - ISNULL(WRITEOFF_AMT_ORIG, 0) AS TOT_UNALLOCATED_ORIG ,
                                    ISNULL(CLOSED_AMT_ORIG, 0)
                                    - ISNULL(TOT_ALLOC_AMT_USD, 0)
                                    - ISNULL(WRITEOFF_AMT_USD, 0)
                                    - ISNULL(SETTLE_EXC_DIFF_USD, 0) AS TOT_UNALLOCATED_USD
                             FROM   EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING tds
                           ) tds ON tds.AUDIT_NBR = rs.AUDIT_NBR
                                    AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
                                    AND tds.StatsPostingSeq = rs.StatsPostingSeq
                                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
                                    AND tds.StatsSecSeq = rs.StatsSecSeq
                                    AND tds.StatsAmtSeq = rs.StatsAmtSeq
        WHERE   1 = 1
		AND rs.accounting_period_date = @vdt_partition_date
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        AND rs.source_key = 2
                --AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS  -- this field does not seem reliable - can match tds but the allocated amounts can be wrong
                AND (rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS
					      OR rs.TOT_UNALLOCATED_ORIG <> tds.TOT_UNALLOCATED_ORIG)

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()


		--RSDU update from edw2 tds
        UPDATE  rs
        SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
                TOT_ALLOC_AMT_ORIG = tds.TOT_ALLOC_AMT_ORIG ,
                TOT_ALLOC_AMT_USD = (tds.TOT_ALLOC_AMT_ORIG * rs.FINANCIALS_EXCHANGE_RATE),
                CLSD_AMT_ORIG = tds.CLOSED_AMT_ORIG ,
                CLSD_AMT_USD = (tds.CLOSED_AMT_ORIG * rs.FINANCIALS_EXCHANGE_RATE),
                --FINANCIALS_EXCHANGE_RATE ?
                WRITE_OFF_AMT_ORIG = WRITEOFF_AMT_ORIG ,
                WRITEOFFAMTSETT = tds.WRITEOFF_AMT_SETT ,
                WRITE_OFF_AMT_USD = tds.WRITEOFF_AMT_USD ,
                SETTLE_EXC_DIFF_USD = tds.SETTLE_EXC_DIFF_USD ,
                TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
                --SELECT TOP 10 rs.* 
	FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN ( SELECT DISTINCT
                                    AUDIT_NBR ,
                                    StatsHeaderSeq ,
                                    StatsPostingSeq ,
                                    StatsLedgerSeq ,
                                    StatsSecSeq ,
				                            StatsAmtSeq,
                                    ALLOCATION_STATUS ,
                                    TOT_ALLOC_AMT_ORIG ,
                                    --TOTALLOCAMTUSD ,
                                    CLOSED_AMT_ORIG ,
                                    --CLOSEDAMTUSD ,
                                    WRITEOFF_AMT_ORIG ,
                                    WRITEOFF_AMT_SETT ,
                                    WRITEOFF_AMT_USD ,
                                    SETTLE_EXC_DIFF_USD ,
                                    TOT_UNALLOCATED_ORIG ,
                                    TOT_UNALLOCATED_USD
                                    --SELECT *
                             FROM   EDW_PREPROD.edw2.TDS_DIRECT_UNDERWRITING tds
                             WHERE source_key = 2
                           ) tds ON tds.AUDIT_NBR = rs.AUDIT_NBR
                                    AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
                                    AND tds.StatsPostingSeq = rs.StatsPostingSeq
                                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
                                    AND tds.StatsSecSeq = rs.StatsSecSeq
                                    AND tds.StatsAmtSeq = rs.StatsAmtSeq
        WHERE   1 = 1
		AND rs.accounting_period_date = @vdt_partition_date
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        AND rs.source_key = 2
        --AND rs.AUDIT_NBR = '4602502'
                --AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS  -- this field does not seem reliable - can match tds but the allocated amounts can be wrong
                AND (rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS
					      OR rs.TOT_UNALLOCATED_ORIG <> tds.TOT_UNALLOCATED_ORIG)

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()


--update dbo tds SettlementDue_DT
                UPDATE  rs
                SET     SETTL_DUE_DT = zse5.SettlementDueDate
                --SELECT TOP 10 rs.AUDIT_NBR, rs.SETTL_DUE_DT, zse5.SettlementDueDate
                FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING rs
                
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
                                   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
                WHERE   1 = 1
                        AND (rs.SETTL_DUE_DT <> zse5.SettlementDueDate)

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()


--update edw2 tds SettlementDue_DT
                UPDATE  rs
                SET     SETTL_DUE_DT = zse5.SettlementDueDate
                --SELECT TOP 1000 rs.AUDIT_NBR, rs.SETTL_DUE_DT, zse5.SettlementDueDate
                FROM    edw_preprod.edw2.tds_direct_UNDERWRITING rs
                --where source_key = 2
                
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
                                   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
                WHERE   1 = 1
                AND rs.source_key = 2
                        AND (rs.SETTL_DUE_DT <> zse5.SettlementDueDate)

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()


	-- RSDU - update settlementDue_DT from edw2 tds
			UPDATE  rs
			SET      SETTL_DUE_DT = tds.SETTL_DUE_DT
      --SELECT Top 10 *
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN ( SELECT DISTINCT
										AUDIT_NBR ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
                    StatsSecSeq ,
                    StatsAmtSeq ,
									  tds.SETTL_DUE_DT
								 FROM   edw_preprod.edw2.tds_direct_UNDERWRITING  tds
                 WHERE source_key = 2
							   ) tds ON tds.AUDIT_NBR = rs.AUDIT_NBR
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
									  AND tds.StatsSecSeq = rs.StatsSecSeq
                    AND tds.StatsAmtSeq = rs.StatsAmtSeq
			WHERE   1 = 1
					AND rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					AND rs.SETTL_DUE_DT <> tds.SETTL_DUE_DT


--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()


	-- RSDU - update settlementDue_DT from dbo tds
			UPDATE  rs
			SET      SETTL_DUE_DT = tds.SETTL_DUE_DT
      --SELECT rs.AuditNumber, rs.SettlementDue_DT, tds.SettlementDue_DT
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN ( SELECT DISTINCT
										AUDIT_NBR ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
                    StatsSecSeq ,
                    StatsAmtSeq ,
									  tds.SETTL_DUE_DT
								 FROM   EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING  tds
							   ) tds ON tds.AUDIT_NBR = rs.AUDIT_NBR
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
									  AND tds.StatsSecSeq = rs.StatsSecSeq
                    AND tds.StatsAmtSeq = rs.StatsAmtSeq
			WHERE   1 = 1
					AND rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					AND rs.SETTL_DUE_DT <> tds.SETTL_DUE_DT

--keep track of number of rows processed
SELECT  @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
			
			
				--Update Claim Section from genius.TDS table
				UPDATE RSDU
				SET CLM_SECT_OID = old_be_id
				From [EDW_PREPROD].WHSUSR.RS_Direct_Underwriting RSDU
				JOIN EDW_STAGING.genius.TDS_Financials tds ON AuditNumber  = AUDIT_NBR
				JOIN EDW_PREPROD.cognos.[att_clm_sect] CLMSECT
				ON [ClaimsSectionCode] =clm_sect_cd
				JOIN  EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW REVENUE_CODE
				ON  REVENUE_CODE.BE_ID = REV_CD_OID
				where 
				--payments only
				  REVENUE_CODE.REV_CD_CD   IN ( 
       					'CLM', 
       					'GAE', 
       					'LAE' ) 
				and CLM_SECT_OID ='10783162'
				and CLMSECT.end_date = '9999-12-31'
				and RSDU.source_key=2 and is_procede=0
				AND RSDU.accounting_period_date = @vdt_partition_date
				AND (RSDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDU.accounting_period_date, RSDU.insert_datetime, @builds_count) = 1 )
					  

          END -- Genius


ENDPROC:

        /*Gather info for etl_controller*/

        --SET @vn_rows_processed = ROWCOUNT_BIG();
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
            = 'Error: Loading RS_DIRECT_CLAIM_IN between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

