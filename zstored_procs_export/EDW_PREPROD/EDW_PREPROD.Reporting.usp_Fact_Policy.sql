-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Fact_Policy

CREATE PROCEDURE Reporting.usp_Fact_Policy(
    @refreshType                AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,    -- default to current (will incl previous closed depending on prev load date)
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- =============================================
    -- Description: 
    --                 Fact_Policy
    --                 Incremental parameterised build
    -- =============================================

    SET NOCOUNT ON;
    DECLARE 
        @cutOffDate AS DATE = '2999-01-01',
        @prevLoadDate AS DATE;

    ---------------------------------------------------------------
    -- STEP 1) Check and set run variables 
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            SET @prevLoadDate = (SELECT MAX(CREATED_DATE) FROM Reporting.Fact_Policy);
            SET @cutOffDate = (                                     --relative to prevLoadDate
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END) x
                WHERE IsNull(@prevLoadDate,DATEFROMPARTS( @fullRefreshMinYear, 1, 1 )) <= DATEADD(DAY, 2, CloseDate) -- (+2 day buffer to clear monthend)
            );
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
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




    ---------------------------------------------------------------
    -- STEP 2) DELETE / TRUNCATE records to be replaced
    ---------------------------------------------------------------
    IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
        BEGIN
            DELETE FROM Reporting.Fact_Policy WHERE Accounting_Period_Date >= @cutOffDate;
            PRINT 'Incremental delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';            
        END
            
    ELSE -- full refresh
        TRUNCATE TABLE Reporting.Fact_Policy;
    ---------------------------------------------------------------


        

    ---------------------------------------------------------------
    -- STEP 3) Main build
    ---------------------------------------------------------------
    BEGIN TRY
        BEGIN TRANSACTION;
        
            
            INSERT INTO Reporting.Fact_Policy
                (
                    Underwriting___DIRECT_MSTR_PLCY_OID,
                    Accounting_Period_Date,
                    Inception_Date,
                    Transaction_Date,   -- Added by Jitarth Soni on 5/6/2024
                    Entry_Date,         -- Added by Jitarth Soni on 5/6/2024
                    
                    Premium__USD_, 
                    Brokerage__USD_, 
                    Commission__USD_, 
                    Acquisition_Cost__USD_, 

                    Original_Currency_Code,
                    Premium__Original_, 
                    Brokerage__Original_, 
                    Commission__Original_, 
                    Acquisition_Cost__Original_, 

                    RPTCURR1_CD,
                    RPTCURR1,
                    RPTCURR2_CD,
                    RPTCURR2,
                    
                    FSL_Flag,

                    CREATED_DATE
                )
                
                SELECT
                    F_1_RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID                   AS Underwriting___DIRECT_MSTR_PLCY_OID, 
                    CAST(F_1_RS_Direct_Underwriting.accounting_period_date AS DATE)  AS Accounting_Period_Date, 
                    CAST(ATT_PLCY_DIRECT.INCEPT__1 AS DATE)                          AS Inception_Date,
                    CAST(MAP_TIME_TRANSACTION_DATE.K2PERIOD_OF_TIME AS DATE)                   AS Transaction_Date, -- Added by Jitarth Soni on 5/6/2024
                    CAST(MAP_TIME_ENTRY_DATE.K2PERIOD_OF_TIME AS DATE)                              AS Entry_Date, -- Added by Jitarth Soni on 5/6/2024
                    
                    SUM(F_1_RS_Direct_Underwriting.PREMIUMUSD)            AS Premium__USD_,
                    SUM(F_1_RS_Direct_Underwriting.BROKERAGEUSD)          AS Brokerage__USD_,
                    SUM(F_1_RS_Direct_Underwriting.COMMISSIONUSD)         AS Commission__USD_,
                    SUM(F_1_RS_Direct_Underwriting.ACQUISITION_COST_USD)  AS Acquisition_Cost__USD_,
                    
                    MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD                    AS Original_Currency_Code,
                    SUM(F_1_RS_Direct_Underwriting.PREMIUM)               AS Premium__Original_,                    
                    SUM(F_1_RS_Direct_Underwriting.BROKERAGE)             AS Brokerage__Original_,
                    SUM(F_1_RS_Direct_Underwriting.COMMISION)             AS Commission__Original_,
                    SUM(F_1_RS_Direct_Underwriting.ACQUISITIONCOST)       AS Acquisition_Cost__Original_,
                    
                    F_1_RS_Direct_Underwriting.RPTCURR1_CD,
                    F_1_RS_Direct_Underwriting.RPTCURR1,
                    F_1_RS_Direct_Underwriting.RPTCURR2_CD,
                    F_1_RS_Direct_Underwriting.RPTCURR2,
                    
                    CASE WHEN REVENUE_CODE.REV_CD_CD = 'FSL' THEN 'FSL' ELSE 'N/A' END  AS FSL_Flag,
                    
                    GETDATE() AS CREATED_DATE

                    
                FROM
                    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting      F_1_RS_Direct_Underwriting WITH (NOLOCK)

                        LEFT OUTER JOIN 
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT      POLICY_DIRECT1 WITH (NOLOCK)
                        ON F_1_RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID = POLICY_DIRECT1.BE_ID
                        
                            LEFT OUTER JOIN 
                        EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY_DIRECT WITH (NOLOCK)
                            ON POLICY_DIRECT1.MSTR_PLCY_CD = ATT_PLCY_DIRECT.MSTR_PLCY_CD
                    
                        LEFT OUTER JOIN 
                    EDW_PREPROD.dbo.MAP_GROSS_RI GROSS_RI WITH (NOLOCK)
                        ON F_1_RS_Direct_Underwriting.GROSS_RI_OID = GROSS_RI.BE_ID
                            
                        LEFT OUTER JOIN 
                    EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW        REVENUE_CODE WITH (NOLOCK)
                        ON F_1_RS_Direct_Underwriting.REV_CD_OID = REVENUE_CODE.BE_ID
                        AND REVENUE_CODE.Start_date <= getdate() 
                        AND REVENUE_CODE.end_date > getdate()
                            
                        LEFT JOIN
                    EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY WITH (NOLOCK)
                        ON F_1_RS_Direct_Underwriting.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID
                        AND MAP_ORIGINAL_CURRENCY.END_DATE = '9999-12-31'

                        LEFT OUTER JOIN -- Added by Jitarth Soni on 5/6/2024
                    EDW_PREPROD.dbo.lookup_time_period    MAP_TIME_TRANSACTION_DATE WITH (NOLOCK)
                        ON MAP_TIME_TRANSACTION_DATE.BE_ID = F_1_RS_Direct_Underwriting.TRANSACTION_DATE_DAY__OID

                        LEFT OUTER JOIN -- Added by Jitarth Soni on 5/6/2024
                    EDW_PREPROD.dbo.lookup_time_period    MAP_TIME_ENTRY_DATE WITH (NOLOCK)
                        ON MAP_TIME_ENTRY_DATE.BE_ID = F_1_RS_Direct_Underwriting.ENTRY_DATE_DAY__OID

                WHERE 
                    -- REVENUE_CODE.REV_CD_CD <> 'FSL' AND -- Bring through all FSL for consistency. Add FSL_flag.
                    (F_1_RS_Direct_Underwriting.is_procede IS NULL OR F_1_RS_Direct_Underwriting.is_procede = 0) AND
                    GROSS_RI.GROSS_RI_NAME = 'Gross' 
                    AND F_1_RS_Direct_Underwriting.accounting_period_date >= @cutOffDate

            GROUP BY 
                F_1_RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID,
                CAST(F_1_RS_Direct_Underwriting.accounting_period_date AS DATE),
                CAST(ATT_PLCY_DIRECT.INCEPT__1 AS DATE),
                CAST(MAP_TIME_TRANSACTION_DATE.K2PERIOD_OF_TIME AS DATE),
                CAST(MAP_TIME_ENTRY_DATE.K2PERIOD_OF_TIME AS DATE),
                
                MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD,
                
                F_1_RS_Direct_Underwriting.RPTCURR1_CD,
                F_1_RS_Direct_Underwriting.RPTCURR1,
                F_1_RS_Direct_Underwriting.RPTCURR2_CD,
                F_1_RS_Direct_Underwriting.RPTCURR2,

                CASE WHEN REVENUE_CODE.REV_CD_CD = 'FSL' THEN 'FSL' ELSE 'N/A' END

            ORDER BY
                CAST(F_1_RS_Direct_Underwriting.accounting_period_date AS DATE)
            ;
                    
                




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
        ALTER INDEX IDX_Fact_Policy_CCI ON Reporting.Fact_Policy REBUILD;
    ELSE
        ALTER INDEX IDX_Fact_Policy_CCI ON Reporting.Fact_Policy REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD

