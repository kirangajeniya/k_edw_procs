-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Fact_Earnings

CREATE PROCEDURE Reporting.usp_Fact_Earnings (
    @refreshType                AS VARCHAR(20) = 'Incremental',    -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- =============================================
    -- Description: 
    --                 Fact_Earnings
    --                 Incremental parameterised build
    -- =============================================

    SET NOCOUNT ON;
    DECLARE 
        @runDate AS DATETIME = GETDATE(),
        @prevCloseDate AS DATE,
        @LastLoadDate AS DATE,
        @cutOffDate AS DATE = '2999-01-01',
        @monthEndBuffer AS INT = 3; -- +3 day overlap to allow for month end Earnings run


    ---------------------------------------------------------------
    -- STEP 1) Check and set run variables
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            IF @incrementalRelativePeriods = 0 SET @incrementalRelativePeriods = -1;
            -- Periods relative to current -------- 
            SELECT
                @prevCloseDate = MIN(prevCloseDate),
                @cutOffDate = CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
            FROM (
                SELECT CloseDate AS currentCloseDate, 
                    LAG(CloseDate, 1)                                     OVER (ORDER BY ReportingMonth) AS prevCloseDate, 
                    LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod 
                FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
            ) x
            WHERE @runDate < DATEADD(DAY, @monthEndBuffer, currentCloseDate); -- (+3 day @monthEndBuffer to clear monthend)
            SET @LastLoadDate = (SELECT MAX(CREATED_DATE) FROM Reporting.Fact_Earnings);
            --------------------------------------
            IF (@refreshType = 'Incremental' AND @incrementalRelativePeriods = -1   -- if standard incremental refresh
            AND @LastLoadDate > DATEADD(DAY, @monthEndBuffer, @prevCloseDate))                    -- .. but already loaded since last monthend (+3 day @monthEndBuffer)
                BEGIN
                    PRINT 'No Earnings refresh at this time - only required monthly after we are ' + FORMAT(@monthEndBuffer, '#') + ' days clear of monthend.';
                    PRINT 'Latest closed period ' + FORMAT(@cutOffDate, 'yyyy/MM') + ' (' + FORMAT(@prevCloseDate, 'yyyy-MM-dd') + '), Last load: ' + FORMAT(@LastLoadDate, 'yyyy-MM-dd');
                    RETURN;
                END
            
            ELSE -- Proceed with incremental
                PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'yyyy-MM-dd');
            --------------------------------------
        END

    ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
        BEGIN
            SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'yyyy-MM-dd');
        END
    
    ELSE
        BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
            RETURN;
        END
    ---------------------------------------------------------------





    BEGIN TRY
        BEGIN TRANSACTION;    
            ---------------------------------------------------------------
            -- STEP 2) DELETE / TRUNCATE records to be replaced
            ---------------------------------------------------------------
            IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
                BEGIN
                    DELETE FROM Reporting.Fact_Earnings WHERE Earnings_Accounting_Period_Date >= @cutOffDate;
                    PRINT 'Incremental delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';            
                END
                    
            ELSE -- full refresh
                TRUNCATE TABLE Reporting.Fact_Earnings;
            ---------------------------------------------------------------
        

            ---------------------------------------------------------------
            -- STEP 3) Main build
            ---------------------------------------------------------------
                
                INSERT INTO Reporting.Fact_Earnings
                    (
                        Earnings_Policy_Number,
                        Earnings_PolicySectionDetailCode,
                        Earnings_Inception_Date,
                        Earnings_Accounting_Period_Date,

                        Earned_Premium__USD_,
                        Earned_Acquisition_Cost__USD_,
                        Earned_Net_Premium__USD_,
                        OriginalCurrencyCode,
                        Earned_Premium__Original_, 
                        Earned_Acquisition_Cost__Original_, 
                        RPTCURR1_CD,
                        RPTCURR1,
                        RPTCURR2_CD,
                        RPTCURR2,
                        
                        FSL_Flag,

                        CREATED_DATE
                    )
                SELECT
                    F_TBL_EP_GP.[Policy Number] AS Earnings_Policy_Number, 
                    F_TBL_EP_GP.PolicySectionDetailCode AS Earnings_PolicySectionDetailCode, 
                    F_TBL_EP_GP.[Inception Date] AS Earnings_Inception_Date, 
                    F_TBL_EP_GP.[Accounting Period Date] AS Earnings_Accounting_Period_Date, 

                    SUM(F_TBL_EP_GP.[Earned Premium (USD)]) AS Earned_Premium__USD_, 
                    SUM(F_TBL_EP_GP.[Earned Acquisition Cost (USD)]) AS Earned_Acquisition_Cost__USD_, 
                    SUM(F_TBL_EP_GP.[Net Earned Premium (USD)]) AS Earned_Net_Premium__USD_, 
                    
                    F_TBL_EP_GP.OriginalCurrencyCode,

                    SUM(F_TBL_EP_GP.[Earned Premium (Original)]) AS Earned_Premium__Original_, 
                    SUM(F_TBL_EP_GP.[Earned Acquisition Cost (Original)]) AS Earned_Acquisition_Cost__Original_, 
                        
                    F_TBL_EP_GP.RPTCURR1_CD,
                    F_TBL_EP_GP.RPTCURR1,
                    F_TBL_EP_GP.RPTCURR2_CD,
                    F_TBL_EP_GP.RPTCURR2,

                    CASE WHEN F_TBL_EP_GP.TransactionREVCD = 'FSL' THEN 'FSL' ELSE 'N/A' END  AS FSL_Flag,

                    @runDate AS CREATED_DATE
                    
                FROM
                    [EARNINGS].dbo.TBL_EP_GP       F_TBL_EP_GP
                        
                    --      LEFT OUTER JOIN 
                    --  EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW       REVENUE_CODE1
                    --      ON REVENUE_CODE1.REV_CD_CD = F_TBL_EP_GP.TransactionREVCD 
                    --      AND REVENUE_CODE1.Start_date <= @runDate 
                    --      AND REVENUE_CODE1.end_date > @runDate   
                        
                                
                WHERE 
                    (
                        F_TBL_EP_GP.[Earned Premium (USD)] <> 0 OR
                        F_TBL_EP_GP.[Earned Acquisition Cost (USD)] <> 0 OR
                        F_TBL_EP_GP.[Net Earned Premium (USD)] <> 0
                    ) 
                    
                    AND F_TBL_EP_GP.[Accounting Period Date] >= @cutOffDate 
                    
                GROUP BY 
                    F_TBL_EP_GP.[Policy Number], 
                    F_TBL_EP_GP.PolicySectionDetailCode, 
                    F_TBL_EP_GP.[Inception Date], 
                    F_TBL_EP_GP.[Accounting Period Date],

                    F_TBL_EP_GP.OriginalCurrencyCode,
                    F_TBL_EP_GP.RPTCURR1_CD,
                    F_TBL_EP_GP.RPTCURR1,
                    F_TBL_EP_GP.RPTCURR2_CD,
                    F_TBL_EP_GP.RPTCURR2,
                    
                    CASE WHEN F_TBL_EP_GP.TransactionREVCD = 'FSL' THEN 'FSL' ELSE 'N/A' END
                    
                ORDER BY
                    F_TBL_EP_GP.[Accounting Period Date],
                    F_TBL_EP_GP.[Policy Number], 
                    F_TBL_EP_GP.PolicySectionDetailCode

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
        ALTER INDEX IDX_Fact_Earnings_CCI ON Reporting.Fact_Earnings REBUILD;
    ELSE
        ALTER INDEX IDX_Fact_Earnings_CCI ON Reporting.Fact_Earnings REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD

