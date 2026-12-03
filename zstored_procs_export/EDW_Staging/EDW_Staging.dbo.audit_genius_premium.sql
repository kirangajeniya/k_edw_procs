-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_genius_premium


/*
SELECT * FROM etl.dbo.etl_controller
WHERE process_name LIKE '%audit_genius_premium%'

SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1
AND measure_key IN (1, 26)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
AND is_premium = 1
ORDER BY measure_order

*/

--exec edw_staging.dbo.audit_genius_premium

CREATE PROCEDURE [dbo].[audit_genius_premium]
AS /*****************************************************************************
	**		Name:	dbo.audit_genius_premium
	**		Desc:	Writes the edw and genius premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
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
	******************************************************************************/

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vs_user_message2 VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);
        	  
	  --Audit values        
    DECLARE @EDW_Premium MONEY = 0;
    DECLARE @EDW_CededPremium MONEY = 0;
    DECLARE @EDW_Brokerage MONEY = 0;
    DECLARE @EDW_CededBrokerage MONEY = 0;
    DECLARE @EDW_Commission MONEY = 0;
    DECLARE @EDW_CededCommission MONEY = 0;
    DECLARE @EDW_CedingCommission MONEY = 0;
    DECLARE @GNS_Premium MONEY = 0;
    DECLARE @GNS_CededPremium MONEY = 0;
    DECLARE @GNS_Brokerage MONEY = 0;
    DECLARE @GNS_CededBrokerage MONEY = 0;
    DECLARE @GNS_Commission MONEY = 0;
    DECLARE @GNS_CededCommission MONEY = 0;
    DECLARE @PCD_CededPremium MONEY = 0;
    DECLARE @PCD_CededCommission MONEY = 0;
    
    DECLARE @EDW_GeniusTodayPremium MONEY = 0;
    DECLARE @EDW_GeniusYesterdayPremium MONEY = 0; 
		
    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
        DROP TABLE #MeasureResults;  
    
    CREATE TABLE #MeasureResults
        (
          measure_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          edw_value MONEY NULL ,
          src_value MONEY NULL ,
          diff_between_edw_and_src MONEY NULL
        );
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
        INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0 AS edw_value ,
                        0 AS src_value ,
                        0 AS diff_between_edw_and_src
                FROM    dbo.audit_measure am
                        LEFT JOIN dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime
                                                              AND
                                                              akv.end_datetime
                                                              AND akv.is_active = 1
                WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 'Genius Premium',
                                                 'Genius Ceded Premium',
                                                 'Genius Brokerage',
                                                 'Genius Ceded Brokerage',
                                                 'Genius Commission',
                                                 'Genius Ceded Commission',
                                                 'Genius Premium EDW yesterday / EDW today' );
    
	  -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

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
		-- End Procede Genius ceded 


		-- Direct Underwriting Amounts

        SELECT  @EDW_Premium = ISNULL(SUM(PREMIUMUSD), 0) ,
                @EDW_CededPremium = ISNULL(SUM(CEDEDPREMIUMUSD), 0) ,
                @EDW_Brokerage = ISNULL(SUM(BROKERAGEUSD), 0) ,
                @EDW_CededBrokerage = ISNULL(SUM(CEDED_BROKERAGE_USD), 0) ,
                @EDW_Commission = ISNULL(SUM(COMMISSIONUSD), 0) ,
		--	@EDW_CededCommission=SUM(CEDED_COMMISSION_USD),
                @EDW_CededCommission = ISNULL(SUM(CEDING_COMMISSION_USD), 0)
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RS.DIRECT_MSTR_PLCY_OID = MP.BE_ID
        WHERE   LEFT(DIRECT_MSTR_PLCY_OID, 1) NOT IN ( 'D', 'L' ,'P')
                AND RS.DIRECT_MSTR_PLCY_OID IS NOT NULL;	
		-- added 27oct-2008 tq to exclude drw amounts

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
                AND ZSE1.E1E0CD NOT IN ( SELECT DISTINCT
                                                header_sequence
                                         FROM   #HeaderSequenceMissing );
		
		--Add Procede Genius Numbers
        SELECT  @GNS_CededPremium = @GNS_CededPremium + @PCD_CededPremium;
        SELECT  @GNS_CededCommission = @GNS_CededCommission
                + @PCD_CededCommission;
		
	  --'Genius Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
        SET @EDW_GeniusTodayPremium = @EDW_Premium;
  	
        DECLARE @YesterdayMidnight DATETIME ,
            @MostRecentAuditKey INT;
          
        SELECT  @YesterdayMidnight = DATEADD(ss, -1,
                                             ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ));
    
    --Now get the audit result we want closest (earlier) to that time
        SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   mr.measure_name = 'Genius Premium'
                AND ar.audit_datetime <= @YesterdayMidnight;
       
        SELECT  @EDW_GeniusYesterdayPremium = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = @MostRecentAuditKey;
      
		-- End Underwriting section
		
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     edw_value = @EDW_Premium ,
                src_value = @GNS_Premium
        WHERE   measure_name = 'Genius Premium';

        UPDATE  #MeasureResults
        SET     edw_value = @EDW_GeniusTodayPremium ,
                src_value = @EDW_GeniusYesterdayPremium
        WHERE   measure_name = 'Genius Premium EDW yesterday / EDW today'; 
    
        UPDATE  #MeasureResults
        SET     edw_value = @EDW_CededPremium ,
                src_value = @GNS_CededPremium
        WHERE   measure_name = 'Genius Ceded Premium';

        UPDATE  #MeasureResults
        SET     edw_value = @EDW_Brokerage ,
                src_value = @GNS_Brokerage
        WHERE   measure_name = 'Genius Brokerage';

        UPDATE  #MeasureResults
        SET     edw_value = @EDW_CededBrokerage ,
                src_value = @GNS_CededBrokerage
        WHERE   measure_name = 'Genius Ceded Brokerage';

        UPDATE  #MeasureResults
        SET     edw_value = @EDW_Commission ,
                src_value = @GNS_Commission
        WHERE   measure_name = 'Genius Commission';
    
        UPDATE  #MeasureResults
        SET     edw_value = @EDW_CededCommission ,
                src_value = @GNS_CededCommission
        WHERE   measure_name = 'Genius Ceded Commission';

    -- Calculate the difference between the sources
        UPDATE  #MeasureResults
        SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );
    
    -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
        BEGIN TRANSACTION; 
	  
    	--SELECT * FROM #MeasureResults
    	
        UPDATE  ar
        SET     ar.is_current = 0
      --SELECT ar.is_current
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   ar.is_current = 1;

        INSERT  INTO dbo.audit_result
                ( measure_key ,
                  audit_datetime ,
                  edw_value ,
                  src_value ,
                  known_variance ,
                  diff_between_edw_and_src ,
                  is_current
                )
                SELECT DISTINCT
                        measure_key ,
                        @vdt_process_start_datetime AS audit_datetime ,
                        edw_value ,
                        src_value ,
                        known_variance ,
                        diff_between_edw_and_src ,
                        1 AS is_current
                FROM    #MeasureResults;

      /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

      /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message2,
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

    END CATCH
