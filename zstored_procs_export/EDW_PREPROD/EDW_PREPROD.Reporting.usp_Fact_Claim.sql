-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Fact_Claim


CREATE   PROCEDURE Reporting.usp_Fact_Claim (
    @refreshType                AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,    -- default to current (will incl previous closed depending on prev load date)
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- =============================================
    -- Description: 
    --               Fact_Claim
    --               Incremental parameterised build
    -- =============================================

    SET NOCOUNT ON;
    DECLARE 
        @cutOffDate AS DATE = '2999-01-01',
        @prevLoadDate AS DATE;

    ---------------------------------------------------------------
    -- STEP 1) Check and set run variables, DELETE/TRUNCATE
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            SET @prevLoadDate = (SELECT MAX(CREATED_DATE) FROM Reporting.Fact_Claim WITH (NOLOCK));
            SET @cutOffDate = (                                     --relative to prevLoadDate
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END WITH (NOLOCK)) x
                WHERE @prevLoadDate <= DATEADD(DAY, 2, CloseDate)   -- (+2 day buffer to clear monthend)
            );
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy') + ', previous load date: ' + FORMAT(@prevLoadDate, 'dd/MM/yyyy');
        END
            
    ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
        BEGIN
            SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
    
    ELSE
        BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
            RETURN
        END;
    ---------------------------------------------------------------


    BEGIN TRY
        BEGIN TRANSACTION;    

            ---------------------------------------------------------------
            -- STEP 2) DELETE / TRUNCATE records to be replaced
            ---------------------------------------------------------------
            IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
                BEGIN
                    DELETE FROM Reporting.Fact_Claim
                    WHERE 
                        Original_Currency_Code Is Not Null          -- proxy for valid fact entries
                        AND Accounting_Period_Date >= @cutOffDate;
                    PRINT 'Incremental delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
                END
                    
            ELSE -- full refresh
                TRUNCATE TABLE Reporting.Fact_Claim;
            ---------------------------------------------------------------
        

            ---------------------------------------------------------------
            -- STEP 3) Main transaction facts build
            ---------------------------------------------------------------
            WITH F_RS_Direct_Claims AS (
                        SELECT  
                            1 as CLAIM_FACT ,  
                            RS_Direct_Claim.CLM_SECT_OID CLM_BE_ID , 
                            RS_Direct_Claim.DIRECT_MSTR_PLCY_OID       AS MPD_JOIN_OID, 
                            RS_Direct_Claim.accounting_period_date     AS JOIN_AP_DATE ,
                            RS_Direct_Claim.REPORTING_DAY__OID JOIN_REPORTING_DAY__OID ,
                            RS_Direct_Claim.ENTRY_DATE_DAY__OID JOIN_ENTRY_DATE_DAY__OID ,
                            RS_Direct_Claim.POSTING_DAY__OID JOIN_POSTING_DAY__OID ,
                            RS_Direct_Claim.TRANSACTION_DATE_DAY__OID JOIN_TRANSACTION_DATE_DAY__OID ,
                            
                            RS_Direct_Claim.*
                                
                        FROM
                            EDW_PREPROD.WHSUSR.RS_Direct_Claim       RS_Direct_Claim WITH (NOLOCK)
                        
                        WHERE
                            (RS_Direct_Claim.is_procede IS NULL OR RS_Direct_Claim.is_procede = 0)
                            AND RS_Direct_Claim.accounting_period_date >= @cutOffDate
            )
                
            INSERT INTO Reporting.Fact_Claim
            (
                [CLM_BE_ID],
                [Claims___DIRECT_MSTR_PLCY_OID],
                [Inception_Date],
                [Accounting_Period_Date],
                [Transaction_Date],
                [Claims_Paid__USD_],
                [Claims_Reserve__USD_],
                [Original_Currency_Code], 
                [Claims_Paid__Original_],
                [Claims_Reserve__Original_],
                [RPTCURR1_CD],
                [RPTCURR1],
                [RPTCURR2_CD],
                [RPTCURR2],
                CREATED_DATE
            )

            SELECT
                F_RS_Direct_Claims.CLM_BE_ID,
                F_RS_Direct_Claims.MPD_JOIN_OID             AS Claims___DIRECT_MSTR_PLCY_OID, 
                CAST(ATT_PLCY_DIRECT.INCEPT__1 AS DATE)    AS Inception_Date, 

                CAST(MAP_TIME_ACCOUNTINGPERIOD.K1PERIOD_OF_TIME AS DATE)   AS Accounting_Period_Date, 
                CAST(MAP_TIME_TRANSACTION_DATE.K2PERIOD_OF_TIME AS DATE)   AS Transaction_Date, 
                
                SUM(F_RS_Direct_Claims.CLM_PD_USD)     AS Claims_Paid__USD_, 
                SUM(F_RS_Direct_Claims.CLM_RES_USD)    AS Claims_Reserve__USD_, 
                MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD     AS Original_Currency_Code,
                SUM(F_RS_Direct_Claims.CLM_PD_ORIG)    AS Claims_Paid__Original_,
                SUM(F_RS_Direct_Claims.CLM_RES_ORIG)   AS Claims_Reserve__Original_,
                
                F_RS_Direct_Claims.RPTCURR1_CD,
                F_RS_Direct_Claims.RPTCURR1,
                F_RS_Direct_Claims.RPTCURR2_CD,
                F_RS_Direct_Claims.RPTCURR2,
                
                GETDATE() AS CREATED_DATE
                
            FROM
                F_RS_Direct_Claims WITH (NOLOCK)

                    LEFT OUTER JOIN
                EDW_PREPROD.dbo.MAP_POLICY_DIRECT        POLICY_DIRECT5 WITH (NOLOCK)
                    ON F_RS_Direct_Claims.MPD_JOIN_OID = POLICY_DIRECT5.BE_ID

                      LEFT OUTER JOIN
                    EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY_DIRECT WITH (NOLOCK)
                      ON POLICY_DIRECT5.MSTR_PLCY_CD = ATT_PLCY_DIRECT.MSTR_PLCY_CD

                    LEFT OUTER JOIN
                EDW_PREPROD.dbo.lookup_time_period     MAP_TIME_ACCOUNTINGPERIOD WITH (NOLOCK)
                    ON F_RS_Direct_Claims.JOIN_AP_DATE = MAP_TIME_ACCOUNTINGPERIOD.JoinDate

                    LEFT OUTER JOIN
                EDW_PREPROD.dbo.lookup_time_period     MAP_TIME_TRANSACTION_DATE WITH (NOLOCK)
                    ON F_RS_Direct_Claims.JOIN_TRANSACTION_DATE_DAY__OID = MAP_TIME_TRANSACTION_DATE.BE_ID
                                                                        

                    LEFT OUTER JOIN
                EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY WITH (NOLOCK)
                    ON F_RS_Direct_Claims.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID
                    AND MAP_ORIGINAL_CURRENCY.END_DATE = '9999-12-31'

            GROUP BY 
                F_RS_Direct_Claims.CLM_BE_ID,
                F_RS_Direct_Claims.MPD_JOIN_OID,
                ATT_PLCY_DIRECT.INCEPT__1,
                MAP_TIME_ACCOUNTINGPERIOD.K1PERIOD_OF_TIME,
                MAP_TIME_TRANSACTION_DATE.K2PERIOD_OF_TIME,

                MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD,
                F_RS_Direct_Claims.RPTCURR1_CD,
                F_RS_Direct_Claims.RPTCURR1,
                F_RS_Direct_Claims.RPTCURR2_CD,
                F_RS_Direct_Claims.RPTCURR2

            ORDER BY
                MAP_TIME_ACCOUNTINGPERIOD.K1PERIOD_OF_TIME, 
                F_RS_Direct_Claims.MPD_JOIN_OID,
                F_RS_Direct_Claims.CLM_BE_ID
            ;
                

            --------------------------------------------------------------------------------------
            -- STEP 4) Coverage Facts 
            --------------------------------------------------------------------------------------
            /*
               4.1) Generate list of #latestCoverageFacts
                
               4.2) [Incremental only]
                 a) DELETE any old, invalid coverage facts (superceded by genuine tx facts)
                 b) Generate list of #changedCoverageFacts - any existing with changes to (MPD_JOIN_OID, ADVSD_DT)
                 c) DELETE any changed entries (updated entries to be written in final INSERT)
              
               4.3) Final Coverage INSERTS
            */
            --------------------------------------------------------------------------------------

            -- 4.1) Gather all #latestCoverageFacts from MAP_CLM_EDW: 578,521 in 1s (1,103,289 total entries incl those with valid facts already)
                DROP TABLE IF EXISTS #latestCoverageFacts;

                SELECT 
                    MAX(MAP_CLM_EDW.BE_ID)             AS CLM_BE_ID, 
                    MAX(MAP_CLM_EDW.MSTR_PLCY_PARENT)  AS MSTR_PLCY_PARENT,
                    MAX(MAP_CLM_EDW.ADVSD_DT)          AS ADVSD_DT,
                                            
                    CLM_MSTR_REF
                INTO
                    #latestCoverageFacts
                FROM    
                    EDW_PREPROD.dbo.MAP_CLM_EDW WITH (NOLOCK)
                WHERE
                    -- no genuine facts for these CLM_MSTR_REF
                    CLM_MSTR_REF Not In (     
                        SELECT CLM_MSTR_REF
                        FROM 
                            Reporting.Fact_Claim     f    WITH (NOLOCK)
                                INNER JOIN
                            MAP_CLM_EDW     mce    WITH (NOLOCK)
                                ON f.CLM_BE_ID = mce.BE_ID
                        WHERE
                            f.Original_Currency_Code Is Not Null    -- proxy for genuine facts
                    )        
                GROUP BY
                    CLM_MSTR_REF;

                CREATE NONCLUSTERED INDEX NCIDX_latestCoverageFacts on #latestCoverageFacts(CLM_BE_ID);


            -------------------------------------------------------------------------
            IF @refreshType = 'Incremental'
            BEGIN

                -- 4.2a) DELETE any old, invalid coverage facts (removed or superceded by genuine tx ie.no longer present in #latestCoverageFacts)
                DELETE f
                FROM 
                    Reporting.Fact_Claim     f
                WHERE
                    f.Original_Currency_Code Is Null -- *CRITICAL* - ONLY coverage entries to be removed
                    AND f.CLM_BE_ID Not In (SELECT CLM_BE_ID FROM #latestCoverageFacts)

                
                -- 4.2b) Generate list of any coverage entries to be deleted whos attributes have changed
                --     (testing 35 w diff policy ref; 4 diff ADVSD_DT)
                DROP TABLE IF EXISTS #changedCoverageFacts;

                SELECT f.CLM_BE_ID 
                INTO #changedCoverageFacts
                FROM 
                    Reporting.Fact_Claim     f

                        INNER JOIN 
                    #latestCoverageFacts   cov
                        ON f.CLM_BE_ID = cov.CLM_BE_ID

                            INNER JOIN
                        EDW_PREPROD.dbo.lookup_time_period     ltp      WITH (NOLOCK)
                            ON cov.ADVSD_DT = ltp.JoinDate    
                          
                            LEFT OUTER JOIN
                        EDW_PREPROD.dbo.MAP_POLICY_DIRECT        mpd      WITH (NOLOCK)
                            ON cov.MSTR_PLCY_PARENT = mpd.BE_ID

                                LEFT OUTER JOIN
                            EDW_PREPROD.dbo.ATT_PLCY_EDW      ape      WITH (NOLOCK)
                                ON mpd.MSTR_PLCY_CD = ape.MSTR_PLCY_CD
                                
                WHERE
                    f.Original_Currency_Code Is Null    -- coverage entries only
                    AND (
                        cov.MSTR_PLCY_PARENT                   <> f.Claims___DIRECT_MSTR_PLCY_OID
                        OR CAST(ape.INCEPT__1 AS DATE)        <> f.Inception_Date
                        OR CAST(ltp.K2PERIOD_OF_TIME AS DATE) <> f.Transaction_Date   -- AP check not necessary
                    )    
        
                CREATE NONCLUSTERED INDEX NCIDX_changedCoverageFacts ON #changedCoverageFacts(CLM_BE_ID);
                
                
                -- 4.2c) DELETE any facts matching #changedCoverageFacts (updated records will be re-written in final coverage INSERT)
                DELETE f
                FROM 
                    Reporting.Fact_Claim     f
                WHERE
                    f.Original_Currency_Code Is Null -- *CRITICAL* - ONLY coverage entries to be removed
                    AND f.CLM_BE_ID In (SELECT CLM_BE_ID FROM #changedCoverageFacts)

            END 
            -- End of Incremental only coverage logic ------------------------------
                

            -- 4.3) Final Coverage INSERTS (both Incremental and Full refresh) -------------------------------
            --     (128 CLM_MSTR_REF not yet in Fact) ... but some existing coverages may have newer CLM_BE_ID
            INSERT INTO Reporting.Fact_Claim 
            (
                [CLM_BE_ID],
                [Claims___DIRECT_MSTR_PLCY_OID],
                [Inception_Date],
                [Accounting_Period_Date],
                [Transaction_Date],
                CREATED_DATE
            )
            SELECT
                cov_new.CLM_BE_ID,
                cov_new.MSTR_PLCY_PARENT              AS Claims___DIRECT_MSTR_PLCY_OID, 
                CAST(ape.INCEPT__1 AS DATE)          AS Inception_Date, 
                CAST(ltp.K1PERIOD_OF_TIME AS DATE)   AS Accounting_Period_Date, 
                CAST(ltp.K2PERIOD_OF_TIME AS DATE)   AS Transaction_Date,
                
                GETDATE()                             AS CREATED_DATE
            FROM
                #latestCoverageFacts     cov_new

                    LEFT OUTER JOIN
                EDW_PREPROD.dbo.MAP_POLICY_DIRECT        mpd      WITH (NOLOCK)
                    ON cov_new.MSTR_PLCY_PARENT = mpd.BE_ID

                          LEFT OUTER JOIN
                      EDW_PREPROD.dbo.ATT_PLCY_EDW      ape      WITH (NOLOCK)
                          ON mpd.MSTR_PLCY_CD = ape.MSTR_PLCY_CD

                          LEFT JOIN
                      EDW_PREPROD.dbo.lookup_time_period     ltp      WITH (NOLOCK)
                          ON cov_new.ADVSD_DT = ltp.JoinDate    

            WHERE 
                -- no existing coverage entry for this specific CLM_BE_ID
                cov_new.CLM_BE_ID Not In (SELECT CLM_BE_ID FROM Reporting.Fact_Claim WITH (NOLOCK) WHERE Original_Currency_Code Is Null)

            ORDER BY
                ltp.K1PERIOD_OF_TIME,
                cov_new.MSTR_PLCY_PARENT,
                cov_new.CLM_BE_ID;


            ---------------------------------------------------------------


            -- =============================================
            -- End of custom code
            -- =============================================

        PRINT FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';
        COMMIT TRANSACTION; 
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        THROW;
    END CATCH;


    -- Final tidy up CCI
    IF @refreshType = 'Full refresh'
        ALTER INDEX IDX_Fact_Claim_CCI ON Reporting.Fact_Claim REBUILD;
    ELSE
        ALTER INDEX IDX_Fact_Claim_CCI ON Reporting.Fact_Claim REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD
    
