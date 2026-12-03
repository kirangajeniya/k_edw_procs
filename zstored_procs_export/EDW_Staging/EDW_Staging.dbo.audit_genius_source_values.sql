-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_genius_source_values


CREATE PROCEDURE dbo.audit_genius_source_values
AS /*****************************************************************************
	**		Name:	dbo.audit_genius_source_values
	**		Desc:	Rewrite for edw 2 Genius integration.
	**          Writes the source genius premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
	**          Based on edw_staging.dbo.audit_genius_premium and edw_staging.dbo.audit_genius_claims
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/24/2015  Robert Mc Gonigle  Adding in yesterdays premium measure.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Changed order of today/yesterday values.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.
  **	  05/17/2016  Robert Mc Gonigle  Updated code to ignore missing transactions.
	**                                   AccuRev #2283. INC0285179, CCB #6880.
  **	  06/27/2016  Robert Mc Gonigle  Add source_key filter to ensure only Genius
  **                                   data is included.
	**                                   AccuRev #2470. INC0294322, CCB #7123.
  **	  07/26/2016  Robert Mc Gonigle  Updated code to ignore missing transactions.
	**                                   AccuRev #2607. INC0285179, CCB #6880.	
	**	2016-12-22	Gray Eastaugh		Update Genius premium logic to include FSL and TRR revenue codes
  **	  05/02/2017  Robert Mc Gonigle  Another attempt to ignore missing transactions.
	**                                   AccuRev #3505. INC0368875, CCB #8559.
  **	  06/17/2020  Robert Mc Gonigle  EDW 2 Genius integration rewrite.			
	******************************************************************************/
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
    --DECLARE @EDW_Premium MONEY = 0;
    --DECLARE @EDW_CededPremium MONEY = 0;
    --DECLARE @EDW_Brokerage MONEY = 0;
    --DECLARE @EDW_CededBrokerage MONEY = 0;
    --DECLARE @EDW_Commission MONEY = 0;
    --DECLARE @EDW_CededCommission MONEY = 0;
--    DECLARE @EDW_CedingCommission MONEY = 0;
    DECLARE @GNS_Premium MONEY = 0;
    DECLARE @GNS_CededPremium MONEY = 0;
    DECLARE @GNS_Brokerage MONEY = 0;
    DECLARE @GNS_CededBrokerage MONEY = 0;
    DECLARE @GNS_Commission MONEY = 0;
    DECLARE @GNS_CededCommission MONEY = 0;
    DECLARE @PCD_CededPremium MONEY = 0;
    DECLARE @PCD_CededCommission MONEY = 0;

--    DECLARE @EDW_GrossLossALAEPaid MONEY = 0
    DECLARE @GNS_GrossLossALAEPaid MONEY = 0
  --  DECLARE @EDW_CededLossALAEPaid MONEY = 0
    DECLARE @GNS_CededLossALAEPaid MONEY = 0
		
    --DECLARE @EDW_CededLossALAEReserves MONEY = 0
    DECLARE @GNS_CededLossALAEReserves MONEY = 0
--    DECLARE @EDW_GrossLossALAEReserves MONEY = 0
    DECLARE @GNS_GrossLossALAEReserves MONEY = 0
    DECLARE @PCD_CededLossPaid MONEY = 0
    DECLARE @PCD_CededLossReserve MONEY = 0

    DECLARE @EDW_GeniusYesterdayPremium MONEY = 0; 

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

--SELECT * FROM EDW_Staging.dbo.audit_measure ORDER BY measure_order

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
              AND am.measure_name IN ( 
          'Genius Premium', 'Genius Brokerage', 'Genius Commission'
	      , 'Genius Ceded Premium', 'Genius Ceded Brokerage', 'Genius Ceded Commission'
	      , 'Genius Gross Loss ALAE Paid', 'Genius Gross Loss ALAE Reserves'
	      , 'Genius Ceded Loss ALAE Paid', 'Genius Ceded Loss ALAE Reserves'
		  , 'Genius Premium EDW yesterday / EDW today' );


        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';

        --
        --  Audit values

		--Begin Procede Genius ceded - 01/24/13 mas

		;
		--Procede Genius Premium
        WITH    CTE
                  AS ( SELECT   CAST(ROUND(CASE CurrencyCode
                                             WHEN 'USD' THEN TransactionAmount
                                             ELSE TransactionAmount
                                                  / ForeignExchangeRate
                                           END, 2) AS MONEY) AS TransactionAmountUSD
                       FROM     src_procede_db.dbo.V_Procede_RI_Premium_TRX
                       WHERE    CededTransactionCode IN ( 'WP', 'EPR' )
                                AND InRiskOriginCode = 'GENIUS'
                     )
            SELECT  @PCD_CededPremium = ISNULL(SUM(ISNULL(TransactionAmountUSD,
                                                          0)), 0) * -1
            FROM    CTE;
        WITH    CTE
                  AS ( SELECT   CAST(ROUND(CASE CurrencyCode
                                             WHEN 'USD' THEN TransactionAmount
                                             ELSE TransactionAmount
                                                  / ForeignExchangeRate
                                           END, 2) AS MONEY) AS TransactionAmountUSD
                       FROM     src_procede_db.dbo.V_Procede_RI_Premium_TRX
                       WHERE    CededTransactionCode = 'COM'
                                AND InRiskOriginCode = 'GENIUS'
                     )
            SELECT  @PCD_CededCommission = ISNULL(SUM(ISNULL(TransactionAmountUSD,
                                                             0)), 0)
            FROM    CTE;
	    
		--Procede Genius Losses
		WITH CTE as (SELECT  
			cast(round(
				CASE CurrencyCode 
					WHEN 'USD' THEN TransactionAmount
					ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  1 WHEN 'LAE' THEN 1 ELSE -1 END )
				, 2)   as MONEY) 
			
			as TransactionAmountUSD
		from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX Where PaidReserveFlag='P' and InRiskOriginCode = 'GENIUS')
		SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)  FROM CTE
		;
		--Procede Genius Reserves
		WITH CTE as (SELECT  
			cast(round(
				CASE CurrencyCode 
					WHEN 'USD' THEN TransactionAmount
					ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  1 WHEN 'LAE' THEN 1 ELSE -1 END )
				, 2)   as MONEY) as TransactionAmountUSD
		from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX Where PaidReserveFlag='R' and InRiskOriginCode = 'GENIUS')
		SELECT  @PCD_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) FROM CTE
		
		-- End Procede Genius ceded 
        -- Direct Underwriting Amounts

        -- Genius header sequences
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#GeniusHeaderSequences') )
            DROP TABLE #GeniusHeaderSequences;
      
        CREATE TABLE #GeniusHeaderSequences
            (
              GNS_Premium decimal NOT NULL,
              EntryDate decimal NOT NULL,
              PolicyCode VARCHAR(10) NULL,
              HeaderSeq decimal NULL,
              SectionSeq decimal NULL,
              AmtSeq decimal NULL,
              PolicyNumber VARCHAR(15) NULL,
            );
        
        INSERT INTO #GeniusHeaderSequences
        SELECT  GNS_Premium = SUM(CASE WHEN E3E4CD = 0
                                            AND ( ICRUREP.IAPRFG = 'Y'
                                                  OR ICRUREP.IAAMCD IN ( 'FSL', 'TRR' )
                                                ) THEN E3E3A2
                                       ELSE 0
                                  END)
        ,       E0DJD1 AS EntryDate
        ,       E0MANU + E0MASE COLLATE Latin1_General_CI_AI AS PolicyCode
        ,       CONVERT(VARCHAR(10), COALESCE(ZSE3.E3E0CD, ZSE2.E2E0CD, ZSE1.E1E0CD,
                                              ZSE0.E0E0CD)) AS HeaderSeq
        ,       CONVERT(VARCHAR(10), ZSE3.E3E2CD) AS SectionSeq
        ,       CONVERT(VARCHAR(10), ZSE3.E3E3CD) AS AmtSeq
        ,       zuma.MAPORF AS PolicyNumber
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
                ON ZSE0.E0MANU = zuma.MAMANU
                AND ZSE0.E0MASE = zuma.MAMASE                                              
                LEFT JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                ON ZSE1.E1E0CD = ZSE0.E0E0CD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2
                ON ZSE0.E0E0CD = ZSE2.E2E0CD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3
                 ON ZSE2.E2E2CD = ZSE3.E3E2CD
                 AND ZSE2.E2E0CD = ZSE3.E3E0CD
                LEFT JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                 ON ICRUREP.IAAMCD = ZSE3.E3AMCD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4
                 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                 AND ZSE3.E3E2CD = ZSE4.E4E2CD
                 AND ZSE3.E3E0CD = ZSE4.E4E0CD
        WHERE   ISNULL(ZSE3.E3E3F1, '') <> N'2'
        AND ZSE0.E0E0F3 = 1  -- Stats Update Status Flag - Added by RMG 18/02/2022 to avoid including unauthorised contras
        --only get header sequences for Genius policies with a transaction date in the last 5 days
        AND CAST(EDW_Staging.dbo.udfOconv(ZSE0.E0DJD1) AS DATE) > DATEADD(dd, -5, @vdt_process_start_datetime)
        GROUP BY E0MANU + E0MASE COLLATE Latin1_General_CI_AI
        ,       E0DJD1
        ,       CONVERT(VARCHAR(10), COALESCE(ZSE3.E3E0CD, ZSE2.E2E0CD, ZSE1.E1E0CD,
                                              ZSE0.E0E0CD))
        ,       CONVERT(VARCHAR(10), ZSE3.E3E2CD)
        ,       CONVERT(VARCHAR(10), ZSE3.E3E3CD)
        ,       zuma.MAPORF
  --populate a temporary table to hold any missing header sequences
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#HeaderSequenceMissing') )
            DROP TABLE #HeaderSequenceMissing;
      
        CREATE TABLE #HeaderSequenceMissing
            (
              header_sequence BIGINT NOT NULL
            );

INSERT  INTO #HeaderSequenceMissing (header_sequence)
                SELECT  seq.HeaderSeq  AS header_sequence
FROM (
SELECT DISTINCT seq.PolicyNumber
       , seq.PolicyCode
       , seq.HeaderSeq      
       , COALESCE(CONVERT(VARCHAR(30),E3E0CD), '*** MISSING ***') AS ZSE3DF00_StatisticsAmount 
       , COALESCE(CONVERT(VARCHAR(30),E2E0CD), '*** MISSING ***') AS ZSE2DF00_StatisticsSection
       , COALESCE(CONVERT(VARCHAR(30),E5E0CD), '*** MISSING ***') AS ZSE5DF00_StatisticsPosting
       , COALESCE(CONVERT(VARCHAR(30),E0E0CD), '*** MISSING ***') AS ZSE0DF00_StatisticsHeader
FROM #GeniusHeaderSequences seq
       LEFT JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount
              ON seq.HeaderSeq = E3E0CD
       LEFT JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
              ON seq.HeaderSeq = E2E0CD
       LEFT JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
              ON seq.HeaderSeq = E5E0CD
       LEFT JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
              ON seq.HeaderSeq = E0E0CD
WHERE 1 = 1
AND PolicyNumber != 'P007620/001'  -- ignore this policy
 )seq
WHERE (ZSE3DF00_StatisticsAmount LIKE '%MISSING%'
 OR ZSE2DF00_StatisticsSection LIKE '%MISSING%'
 OR	ZSE5DF00_StatisticsPosting LIKE '%MISSING%'
 OR	ZSE0DF00_StatisticsHeader LIKE '%MISSING%')

    
        IF EXISTS ( SELECT TOP 1
                            *
                    FROM    #HeaderSequenceMissing )
            BEGIN
                SET @vs_user_message2 = 'Warning! Missing transactions found:';
     
                SELECT  @vs_user_message2 = @vs_user_message2
                        + SUBSTRING(( STUFF(( SELECT    ','
                                                        + CAST(header_sequence AS VARCHAR)
                                              FROM      #HeaderSequenceMissing
                                            FOR
                                              XML PATH('')
                                            ), 1, 1, '') ), 1, 200);
            END;
    
        SELECT  @GNS_Premium = ISNULL(SUM(CASE WHEN E3E4CD = 0
                                                    AND (ICRUREP.IAPRFG = 'Y' OR ICRUREP.IAAMCD IN ('FSL','TRR'))
                                               THEN E3E3A2
                                               ELSE 0
                                          END), 0) ,
                @GNS_CededPremium = ISNULL(SUM(CASE WHEN E3E4CD <> 0
                                                         AND ICRUREP.IAPRFG = 'Y'
                                                    THEN E3E3A2
                                                    ELSE 0
                                               END), 0) ,
                @GNS_Brokerage = ISNULL(SUM(CASE WHEN E3E4CD = 0
                                                      AND IAAMCD IN ( 'BRK',
                                                              'NCB', 'PRG',
                                                              'MGT' )
                                                 THEN E3E3A2
                                                 ELSE 0
                                            END), 0) ,
                @GNS_CededBrokerage = ISNULL(SUM(CASE WHEN E3E4CD <> 0
                                                           AND IAAMCD IN (
                                                           'BRK', 'NCB', 'PRG',
                                                           'MGT' ) THEN E3E3A2
                                                      ELSE 0
                                                 END), 0) ,
                @GNS_Commission = ISNULL(SUM(CASE WHEN E3E4CD = 0
                                                       AND IAAMCD IN ( 'COM',
                                                              'LIO', 'LIN' )
                                                  THEN E3E3A2
                                                  ELSE 0
                                             END), 0) ,
		--	@GNS_CededCommission=SUM(CASE WHEN E3E4CD<>0 AND IAAMCD='COM' THEN E3E3A2 ELSE 0 END),
                @GNS_CededCommission = ISNULL(SUM(CASE WHEN E3E4CD <> 0
                                                            AND IAAMCD = 'CED'
                                                       THEN E3E3A2
                                                       ELSE 0
                                                  END), 0)
        FROM    SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
                INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
                                                              AND ZSE2.E2E0CD = ZSE3.E3E0CD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                                              AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                                              AND ZSE3.E3E0CD = ZSE4.E4E0CD
        WHERE   ZSE3.E3E3F1 <> N'2'
                AND ZSE0.E0E0F3 = 1  -- Stats Update Status Flag - Added by RMG 18/02/2022 to avoid including unauthorised contras
                AND ZSE1.E1E0CD NOT IN ( SELECT DISTINCT
                                                header_sequence
                                         FROM   #HeaderSequenceMissing );


	  --'Genius Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
        DECLARE @YesterdayMidnight DATETIME ,
            @MostRecentAuditKey INT;
          
        SELECT  @YesterdayMidnight = DATEADD(ss, -1, ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ))-.125;;
    
    --Now get the audit result we want closest (earlier) to that time
        SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   mr.measure_name = 'Genius Premium'
                AND ar.audit_datetime <= @YesterdayMidnight;
       
        SELECT  @EDW_GeniusYesterdayPremium = src_value
        FROM    dbo.audit_result
        WHERE   audit_key = @MostRecentAuditKey;
        -- Claims source
		SELECT
			@GNS_GrossLossALAEPaid=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='1' AND ZKG0.G0CTHA='1' THEN ZKG3.G3F8TB ELSE 0 END), 0),
			@GNS_CededLossALAEPaid=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='1' AND ZKG0.G0CTHA='1' THEN ZKG3.G3F8TB ELSE 0 END), 0),
		/*CLM_RES_USD*/	
			@GNS_GrossLossALAEReserves=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 ='1' AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' THEN ZKG3.G3F8MB ELSE 0 END), 0),
			@GNS_CededLossALAEReserves=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 ='1' AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' AND G3E3F1<>'2' THEN ZKG3.G3F8MB ELSE 0 END), 0)
		FROM
			SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries ZKT7 INNER JOIN
			SRC_GENIUS_DB.dbo.ZKT8DF00_User ZKT8 ON ZKT7.T7T8ID = ZKT8.T8T8ID RIGHT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 ON ZKT7.T7FANO = ZKG3.G3FANO AND ZKT7.T7FBCD = ZKG3.G3FBCD AND ZKT7.T7F3CD = ZKG3.G3F3CD RIGHT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 ON ZKG3.G3FANO = ZKG0.G0FANO AND ZKG3.G3FBCD = ZKG0.G0FBCD AND ZKG3.G3F3CD = ZKG0.G0F3CD LEFT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKG0.G0FANO = ZKFB.FBFANO AND ZKG0.G0FBCD = ZKFB.FBFBCD
		inner join SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa on FAFANO = FBFANO
WHERE
-- TQ 05-May-2012 NordEuropa
(fafamr not like '200%' and LEN(fafamr) <> 7)

		--Add Procede Genius numbers
		SELECT @GNS_CededLossALAEPaid = @GNS_CededLossALAEPaid+ @PCD_CededLossPaid
		SELECT @GNS_CededLossALAEReserves = @GNS_CededLossALAEReserves+ @PCD_CededLossReserve

        SELECT  @GNS_CededPremium = @GNS_CededPremium + @PCD_CededPremium;
        SELECT  @GNS_CededCommission = @GNS_CededCommission
                + @PCD_CededCommission;

				-- End Claims Section
        -- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     --edw_value = @EDW_Premium ,
                src_value = @GNS_Premium
        WHERE   measure_name = 'Genius Premium';

        UPDATE #MeasureResults
        SET     --edw_value = @EDW_GeniusTodayPremium ,
                src_value = @EDW_GeniusYesterdayPremium
        WHERE   measure_name = 'Genius Premium EDW yesterday / EDW today'; 

        UPDATE  #MeasureResults
        SET     --edw_value = @EDW_CededPremium ,
                src_value = @GNS_CededPremium
        WHERE   measure_name = 'Genius Ceded Premium';

        UPDATE #MeasureResults
        SET     --edw_value = @EDW_Brokerage ,
                src_value = @GNS_Brokerage
        WHERE   measure_name = 'Genius Brokerage';

        UPDATE #MeasureResults
        SET     --edw_value = @EDW_CededBrokerage ,
                src_value = @GNS_CededBrokerage
        WHERE   measure_name = 'Genius Ceded Brokerage';
        UPDATE  #MeasureResults
        SET     --edw_value = @EDW_Commission ,
                src_value = @GNS_Commission
        WHERE   measure_name = 'Genius Commission';

        -- Claims
        UPDATE #MeasureResults
        SET     --edw_value = @EDW_CededCommission ,
                src_value = @GNS_CededCommission
        WHERE   measure_name = 'Genius Ceded Commission';

    UPDATE #MeasureResults
    SET --edw_value = @EDW_GrossLossALAEPaid
       src_value = (@GNS_GrossLossALAEPaid * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Paid'

    UPDATE #MeasureResults
    SET --edw_value = @EDW_CededLossALAEPaid
       src_value = (@GNS_CededLossALAEPaid * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Paid'

    UPDATE #MeasureResults
    SET --edw_value = @EDW_GrossLossALAEReserves
       src_value = (@GNS_GrossLossALAEReserves * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Reserves'

    UPDATE #MeasureResults
    SET --edw_value = @EDW_CededLossALAEReserves ,
       src_value = (@GNS_CededLossALAEReserves * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Reserves'
    
        --UPDATE #MeasureResults
        --SET     diff_between_edw_and_src = ( ( edw_value - src_value )
        --                                     - known_variance );

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';

        --Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
        -- and the new values inserted as part of the same task.
        BEGIN TRANSACTION;

        --SELECT * FROM #MeasureResults

        --mark any old results for these measures as expired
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

