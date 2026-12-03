-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Dim_Claim


CREATE   PROCEDURE [Reporting].[usp_Dim_Claim] (
    @refreshType                 AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,    -- default to current (will incl previous closed depending on prev load date)
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- ===================================================
    -- Description: 
    --                 Dim_Claim
    -- ===================================================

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
            SET @prevLoadDate = (SELECT MAX(CREATED_DATE) FROM Reporting.Dim_Claim);
            SET @cutOffDate = (                                     --relative to prevLoadDate
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END) x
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




    -------------------------------------------
    -- STEP 2) Extract lists of UPDATES/INSERTS
    -------------------------------------------

    -- i) *UPDATES* (DELETE, INSERT) Existing Claim_Attribute entries with any ca_hash changes
    --     *ONLY* applicable to incremental refresh
    DROP TABLE IF EXISTS #UWO_Dim_Claim_UPDATES;
    CREATE TABLE #UWO_Dim_Claim_UPDATES (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
    
    IF @refreshType = 'Incremental'
    BEGIN
        INSERT INTO #UWO_Dim_Claim_UPDATES
        SELECT mce.BE_ID
        FROM EDW_PREPROD.dbo.MAP_CLM_EDW        mce WITH (NOLOCK)
		
		-- Added code for UCR, UMR and Subrogation Handler Name
		Left Join 
				( 
					SELECT c.sClaimReference,c.lClaimKey,cs.lClaimSectionKey, 
					'LCLS'+CAST(cs.lClaimSectionKey AS VARCHAR(21)) calc_Be_ID,c.sUCR,c.sUMR
					From AW_SRC.[openbox_insight].[Claim] c WITH (NOLOCK)
					INNER JOIN aw_src.[openbox_insight].[ClaimSection] cs WITH (NOLOCK) ON cs.lClaimKey=c.lClaimKey 
				) UCR on mce.BE_ID = UCR.calc_Be_ID
				Left Join [EDW_PREPROD].[dbo].[LOOKUP_SUBROGATION_HANDLER] SUBR WITH (NOLOCK)
					on mce.CLM_MSTR_REF = SUBR.ClaimNumber

        WHERE EXISTS ( -- ca_hash changes (existing)
           SELECT 1
           FROM Reporting.Dim_Claim    ca WITH (NOLOCK)
           WHERE ca.BE_ID = mce.BE_ID
            AND ca.ca_hash <> HASHBYTES('SHA2_256', CONCAT(
                mce.BE_ID,
                mce.CLM_MSTR_REF,
                CAST(mce.ACCIDENT_DATE AS DATE),
                CAST(mce.ADVSD_DT      AS DATE),
                mce.CLM_NAME,
                mce.LOSS_CAUSE_CD,
                mce.LOSS_CAUSE_NAME,
                mce.CLMT_LGL_NAME,
                mce.CLM_STATUS_CD,
                mce.CLM_STAT_NAME,
                CASE WHEN mce.ACTN_CD LIKE 'CS%' THEN SUBSTRING(mce.ACTN_CD, 3, 1) ELSE '-9999' END,
                mce.ACTN_NAME,
                CASE 
                    WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_CD
                    WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_CD
                    WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_CD
                    ELSE 'N/A'
                END,
                CASE 
                    WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_NAME
                    WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_NAME
                    WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_NAME
                    ELSE 'Uncoded'
                END,
                CLM_HNDLR_NAME,
                
                CAST(mce.EVNT_DT           AS DATE),
                CAST(mce.DT_LOSS_FROM      AS DATE),
                CAST(mce.DT_LOSS_TO        AS DATE),
                CAST(mce.ATTCH_DT          AS DATE),
                CAST(mce.CLAIM_CLOSED_DATE AS DATE),
                CAST(mce.NEXT_RVW_DT       AS DATE),
                
                mce.HNDL_BRNCH_NAME,
                mce.CLAIM_SOURCE,
                mce.LOSS_AREA_NAME,
                mce.AUTH_BY_NAME,
				UCR.sUCR,
				UCR.sUMR,
				SUBR.HandlerName
            ))
        )
        
        -- OPTION (RECOMPILE);
        
        PRINT '  Claims updates: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';
    END


    -----------


    -- ii) *INSERTS*     new Claims BE_ID entries not already present in Claim_Attributes *NEW entries, no delete*
    DROP TABLE IF EXISTS #UWO_Dim_Claim_INSERTS;
    CREATE TABLE #UWO_Dim_Claim_INSERTS (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
    
    INSERT INTO #UWO_Dim_Claim_INSERTS 
    SELECT CLM_BE_ID AS BE_ID     
    FROM Reporting.Fact_Claim    fc WITH (NOLOCK)
    WHERE 
        @refreshType = 'Full refresh' 
        OR (
            fc.Accounting_Period_Date >= @cutOffDate
            AND fc.CLM_BE_ID Not In (SELECT BE_ID FROM Reporting.Dim_Claim WITH (NOLOCK))
        )
    GROUP BY CLM_BE_ID
    OPTION (RECOMPILE) 
    PRINT '  Claims new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';


    -----------
        
        
    BEGIN TRY
        BEGIN TRANSACTION;    

        ---------------------------------------------------------------
        -- STEP 3) DELETE / TRUNCATE records to be replaced
        ---------------------------------------------------------------
        IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
            BEGIN
                DELETE FROM Reporting.Dim_Claim
                WHERE BE_ID IN ( SELECT BE_ID FROM #UWO_Dim_Claim_UPDATES )
                PRINT 'Incremental claims delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
            END
                
        ELSE IF @refreshType = 'Full refresh'
            BEGIN
                TRUNCATE TABLE Reporting.Dim_Claim;
                PRINT 'Full refresh. Truncate. Load all claims BE_IDs';
            END;
        ---------------------------------------------------------------





        ---------------------------------------------------------------
        -- STEP 4) Main Build
        ---------------------------------------------------------------
        INSERT INTO Reporting.Dim_Claim (
                BE_ID,
                Claim_Master_Reference,
                Accident_Date,
                Advised_Date,
                Claim_Name,
                Cause_of_Loss_Code,
                Cause_of_Loss_Name,
                Claimant_Legal_Name,
                Claim_Status_Code,
                Claim_Status_Name,
                Action_Code,
                Action_Name,
                Cat_Event_Code,
                Cat_Event,
                Claim_Handler,

                Event_Date,
                Date_Of_Loss_From,
                Date_Of_Loss_To,
                Attachment_Date,
                Claim_Closed_Date,
                Next_Review_Date,
                Handling_Branch_Name,
                Claim_Source,
                Loss_Area_Name,
                Authorized_By,

				UCR,
				UMR,
				SBRGTN_Handler_Name,

                ca_hash,
                CREATED_DATE
            )

            SELECT
                mce.BE_ID,
                mce.CLM_MSTR_REF                   AS Claim_Master_Reference, 
                CAST(mce.ACCIDENT_DATE AS DATE)   AS Accident_Date, 
                CAST(mce.ADVSD_DT      AS DATE)   AS Advised_Date, 
                mce.CLM_NAME                       AS Claim_Name, 
                mce.LOSS_CAUSE_CD                  AS Cause_of_Loss_Code, 
                mce.LOSS_CAUSE_NAME                AS Cause_of_Loss_Name, 
                
                mce.CLMT_LGL_NAME                  AS Claimant_Legal_Name, 

                mce.CLM_STATUS_CD                   AS Claim_Status_Code, 
                mce.CLM_STAT_NAME                   AS Claim_Status_Name, 
                CASE WHEN mce.ACTN_CD LIKE 'CS%' THEN SUBSTRING(mce.ACTN_CD, 3, 1) ELSE '-9999' END AS Action_Code, 
                mce.ACTN_NAME                       AS Action_Name, 
                CASE 
                    WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_CD
                    WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_CD
                    WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_CD
                    ELSE 'N/A'
                END AS Cat_Event_Code, 
                CASE 
                    WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_NAME
                    WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_NAME
                    WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_NAME
                    ELSE 'Uncoded'
                END AS Cat_Event,
                 
                CLM_HNDLR_NAME AS Claim_Handler,

                CAST(mce.EVNT_DT           AS DATE) AS Event_Date, 
                CAST(mce.DT_LOSS_FROM      AS DATE) AS Date_Of_Loss_From, 
                CAST(mce.DT_LOSS_TO        AS DATE) AS Date_Of_Loss_To, 
                CAST(mce.ATTCH_DT          AS DATE) AS Attachment_Date, 
                CAST(mce.CLAIM_CLOSED_DATE AS DATE) AS Claim_Closed_Date, 
                CAST(mce.NEXT_RVW_DT       AS DATE) AS Next_Review_Date, 
                
                mce.HNDL_BRNCH_NAME    AS Handling_Branch_Name,
                mce.CLAIM_SOURCE       AS Claim_Source,
                mce.LOSS_AREA_NAME     AS Loss_Area_Name,
                mce.AUTH_BY_NAME       AS Authorized_By,
                
				UCR.sUCR               AS UCR,
				UCR.sUMR               AS UMR,
				SUBR.HandlerName,

                HASHBYTES('SHA2_256', CONCAT(
                    mce.BE_ID,
                    mce.CLM_MSTR_REF,
                    CAST(mce.ACCIDENT_DATE AS DATE),
                    CAST(mce.ADVSD_DT      AS DATE),
                    mce.CLM_NAME,
                    mce.LOSS_CAUSE_CD,
                    mce.LOSS_CAUSE_NAME,
                    mce.CLMT_LGL_NAME,
                    mce.CLM_STATUS_CD,
                    mce.CLM_STAT_NAME,
                    CASE WHEN mce.ACTN_CD LIKE 'CS%' THEN SUBSTRING(mce.ACTN_CD, 3, 1) ELSE '-9999' END,
                    mce.ACTN_NAME,
                    CASE 
                        WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_CD
                        WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_CD
                        WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_CD
                        ELSE 'N/A'
                    END,
                    CASE 
                        WHEN mce.LVL1_CAT_CD <> '-9999' THEN mce.LVL1_CAT_NAME
                        WHEN mce.LVL2_CAT_CD <> '-9999' THEN mce.LVL2_CAT_NAME
                        WHEN mce.LVL3_CAT_CD <> '-9999' THEN mce.LVL3_CAT_NAME
                        ELSE 'Uncoded'
                    END,
                    CLM_HNDLR_NAME,
                    
                    CAST(mce.EVNT_DT           AS DATE),
                    CAST(mce.DT_LOSS_FROM      AS DATE),
                    CAST(mce.DT_LOSS_TO        AS DATE),
                    CAST(mce.ATTCH_DT          AS DATE),
                    CAST(mce.CLAIM_CLOSED_DATE AS DATE),
                    CAST(mce.NEXT_RVW_DT       AS DATE),
                    
                    mce.HNDL_BRNCH_NAME,
                    mce.CLAIM_SOURCE,
                    mce.LOSS_AREA_NAME,
                    mce.AUTH_BY_NAME,
					UCR.sUCR,
					UCR.sUMR,
					SUBR.HandlerName
                ))
                  AS ca_hash,
                GETDATE() AS CREATED_DATE
                
            FROM
                EDW_PREPROD.dbo.MAP_CLM_EDW        mce WITH (NOLOCK)
				-- Added code for UCR, UMR and Subrogation Handler Name
				Left Join 
				( 
					SELECT c.sClaimReference,c.lClaimKey,cs.lClaimSectionKey, 
					'LCLS'+CAST(cs.lClaimSectionKey AS VARCHAR(21)) calc_Be_ID,c.sUCR,c.sUMR
					From AW_SRC.[openbox_insight].[Claim] c WITH (NOLOCK)
					INNER JOIN aw_src.[openbox_insight].[ClaimSection] cs WITH (NOLOCK) ON cs.lClaimKey=c.lClaimKey 
				) UCR on mce.BE_ID = UCR.calc_Be_ID
				Left Join [EDW_PREPROD].[dbo].[LOOKUP_SUBROGATION_HANDLER] SUBR WITH (NOLOCK)
					on mce.CLM_MSTR_REF = SUBR.ClaimNumber

            WHERE 
                mce.BE_ID In (
                    SELECT BE_ID FROM #UWO_Dim_Claim_UPDATES
                        UNION
                    SELECT BE_ID FROM #UWO_Dim_Claim_INSERTS
                )

            ORDER BY
                mce.BE_ID
            ;
            
			PRINT FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';

			---------------------------------------------------------------
			-- STEP 5) Delete Orphaned Dim_Claim records that no longer have Fact_Claim reference
			---------------------------------------------------------------
			IF @refreshType = 'Incremental'   -- list of BE_IDs to be DELETED
            BEGIN
                DELETE FROM Reporting.Dim_Claim
                WHERE BE_ID NOT IN ( SELECT CLM_BE_ID FROM Reporting.Fact_Claim WITH (NOLOCK))
                PRINT 'Incremental claims delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
            END


            -- =============================================
            -- End of custom code
            -- =============================================
		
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
        ALTER INDEX IDX_Dim_Claim_CCI ON Reporting.Dim_Claim REBUILD;
    ELSE
        ALTER INDEX IDX_Dim_Claim_CCI ON Reporting.Dim_Claim REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD
    
