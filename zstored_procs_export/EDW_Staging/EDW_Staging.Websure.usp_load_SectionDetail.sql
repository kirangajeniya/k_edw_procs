-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_SectionDetail



--EXEC [EDW_Staging].[Websure].[usp_load_SectionDetail]

CREATE   PROCEDURE [Websure].[usp_load_SectionDetail]
AS

	/*****************************************************************************
	**		Name:	[Websure].[usp_load_SectionDetail]
	**		Desc:	prepares websure SectionDetail data for EDW2 build
	**		Tables:  
	**			[Websure].[SectionDetail]
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-07-23	Paul Cusack		Changed ,(pol.[ExtraNumeric7] / 100) AS WrittenLine which should be ,(ISNULL(pol.[ExtraNumeric7], 100) / 100) AS WrittenLine
	**		2019-09-11  Colin Daley		added Written Line to use as product with all LoB limits (Web-232) 
	**		2019-10-01  Colin Daley		WEB-247: map PUCCode and Industry_Class to columns from  [Websure].[PolicyLocation] 
	**		2020-01-23	Max Hill		Bounce data into SectionDetailFullHistory to create a delta. Ensure any new columns updated are included in this process
	**		2021-02-03  Colin Daley		WEB-316: Including inherited attributes from Policy to delta so that they are updated downstream 
	**		2021-08-10	Colin Daley		ECU-50: adding explicit field types / lengths
	**		2023-09-18  R Chamberlain	SD-186157 Scheme 672 PD & BI Limits 
	**		2024-02-01  Brent Dej		SD-270955 Include new Scheme 692 (GM Commericial UKC)
	**		2025-03-18  Brent Dej		SD-325161 Include mapping for DEN/Denmark LOSS_AREA_CD
	** 		2025-08-18  RMG				SD-319739, RPT-24: Including inherited policy attribute PolicyFormCode so changes are detected.
	**		2025-09-18	Vitaliy Gr.		DENG-218 Websure Section Detail Staging Load - Performance
	**
	******************************************************************************/

     SET NOCOUNT ON;
	SET ANSI_WARNINGS OFF;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY

        BEGIN TRANSACTION; 

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'Websure';

		DECLARE	@ExecutionDatetime DATETIME = GETDATE(),
				@StageFromDate DATETIME

		SELECT	@StageFromDate = DATEADD(day, -[control_value_int], @ExecutionDatetime)
		FROM	[EDW_PREPROD].[edw2].[build_control]
		WHERE	[control_name] = 'websure_days_to_stage'

		DROP TABLE IF EXISTS #SectionDetail;
    
		SELECT DISTINCT 

			source_key = @source_key -- 11			
			, PolicyCode = CONVERT(VARCHAR(100), ISNULL(NULLIF(TRIM(SUBSTRING(wpolicy.CertificateNumber,1,15)), ''), '-9999') + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10)))
			, SectionCode = CONVERT(VARCHAR(100), ISNULL(NULLIF(TRIM(SUBSTRING(wpolicy.CertificateNumber,1,15)), ''), '-9999') + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
							+ '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END))
			, SectionDetailCode = CONVERT(VARCHAR(200), ISNULL(NULLIF(TRIM(SUBSTRING(wpolicy.CertificateNumber,1,15)), ''), '-9999') + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
							+ '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
							+ '_' + CAST(ISNULL(qItem.LocationCode, 99999) AS VARCHAR(10)))
			, SectionDetailName = 'Uncoded'
			, SectionDetailEndorsementNumber = CONVERT(VARCHAR(20), ('00' + CAST(wpolicy.PolicyEndorsementNumber AS VARCHAR(1))))
			, SectionDetailEndorsementStartDate = CONVERT(VARCHAR(10), wpolicy.CoverFrom, 101)
			, SectionDetailEndorsementEndDate = CONVERT(VARCHAR(10), wpolicy.CoverTo, 101)
			, ProductCode = 'CC'
			, LOBCode = CONVERT(VARCHAR(50), ISNULL(LOB.SectionCode , 'Uncoded'))			
			, PUCCode = CONVERT(VARCHAR(50), 'WEB-' + ISNULL(poloc.TradeCategoryCode, '-9999'))
			, PLCY_SD_RECUR_FLG = 'Yes'
			, PLCY_SD_CONST_CD = '-9999'
			, PLCY_SD_RSK_LOC_CD = 'EUROP'
			, PLCY_SD_AREA_2_CD = CASE WHEN ent.TaxCountry = 'GB' THEN 'UK'
										WHEN ent.TaxCountry = 'GBCI' THEN 'CI'
										WHEN ent.TaxCountry = 'GBIM' THEN 'INM'
										WHEN ent.TaxCountry = 'IE' THEN 'IE'
										ELSE 'UK' END
			, PLCY_SD_AREA_3_CD = '-9999'
			, PLCY_SD_GEO_CLASS_CD = 'EUROP'
			, ProductGroup_SectionCode = CONVERT(VARCHAR(100), ISNULL(LOB.SectionCode , 'Uncoded'))
			, Kalido_TransactionDateTime = CONVERT(VARCHAR(10), wpolicy.CoverFrom, 101) + ' 00:00:00'
			, OriginalCurrency = CONVERT(VARCHAR(20), ISNULL(wpolicy.OriginalCurrency, 'Uncoded')) 
			, Industry_Class = CONVERT(VARCHAR(50), ISNULL(poloc.MainTrade, 'Uncoded'))
			, PolicyStatusCode = wpolicy.[PolicyStatus]
			, PolicyFormCode = p.PolicyFormCode
			, Occurrence_Limit = CAST(NULL AS VARCHAR(200))
			, Occurrence_PartOf = CAST(NULL AS VARCHAR(200))
			, Occurrence_Attachment = CAST(NULL AS VARCHAR(200))
			, Occurrence_ExchangeRate = CAST(NULL AS VARCHAR(20))
			, SelfInsuredRetention_Limit = CAST(NULL AS VARCHAR(20))
			, Aggregate_Liability_ExchangeRate = CAST(NULL AS VARCHAR(20))
            
		INTO #SectionDetail
		FROM aw_stg.websure.qryEDW_Policy wpolicy
		JOIN [EDW_Staging].[Websure].[Policy] p ON CAST(RIGHT(p.PolicyCode, CHARINDEX('/', REVERSE(p.PolicyCode)) - 1) AS INT) = wpolicy.PolicyCode 
		JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem ON qItem.PolicyCode = wpolicy.PolicyCode AND qItem.PremiumID IS NOT NULL
		LEFT JOIN DM_DataStandard.websure.PolicyLOB LOB ON LOB.websureSectioncode = SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
		LEFT JOIN [EDW_Staging].[Websure].[PolicyLocation] poloc ON wpolicy.policycode = poloc.PolicyID AND poloc.locationid = qItem.locationcode
		LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredEntity ent ON ent.PolicyCode = qItem.PolicyCode AND ent.LocationCode = qItem.LocationCode
		WHERE 1 = 1
			AND wpolicy.SchemeCode IN (612, 672, 692)  
			AND wpolicy.CoverFrom  >= '2017-12-16'
			AND qItem.PremiumID IS NOT NULL


		CREATE CLUSTERED INDEX IX_SectionDetail ON #SectionDetail (PolicyCode, SectionCode);	
		


 		--
		--  START CODE BLOCK TO GET RD CODES AND LIMITS
		--

		--First populate a temporary table with our policies and section codes
		DROP TABLE IF EXISTS #PoliciesAndSectionCodes;
        SELECT DISTINCT 
			  PolicyCode = wpolicy.PolicyCode
		    , CertificateNumber = TRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))
	        , SectionCode = SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
		    , LocationCode = qItem.LocationCode
			, ISNULL(wpolicy.ExtraNumeric7,100) / 100 AS WrittenLine /* CD - added Written Line to use as product with LoB limits in rest of proc (Web-232) */
			
			--, REINSDESIGNATIONCODE2 = CAST(NULL AS VARCHAR(100))
			, OCC_LIMIT = CAST(NULL AS VARCHAR(200))
			, OCC_PARTOF = CAST(NULL AS VARCHAR(200))
			, OCC_ATTACH = CAST(NULL AS VARCHAR(200))
			, Limit = CAST(NULL AS VARCHAR(100))
			, SIR_LIMIT = CAST(NULL AS VARCHAR(20))

		INTO #PoliciesAndSectionCodes
		FROM aw_stg.websure.qryEDW_Policy wpolicy
        JOIN [EDW_Staging].[Websure].[Policy] p ON CAST(RIGHT(p.PolicyCode, CHARINDEX('/', REVERSE(p.PolicyCode)) - 1) AS INT) = wpolicy.PolicyCode 
        JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem ON qItem.PolicyCode = wpolicy.PolicyCode AND qItem.PremiumID IS NOT NULL
        WHERE 1 = 1
			AND wpolicy.SchemeCode IN (612, 672, 692)  -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
			AND wpolicy.CoverFrom  >= '2017-12-16'
			AND qItem.PremiumID IS NOT NULL

		CREATE CLUSTERED INDEX IX_PoliciesAndSectionCodes ON #PoliciesAndSectionCodes (PolicyCode ASC);

		--
		-- Limits - different method for acquiring limit for each section...
		--
		UPDATE wpolicy
			SET Limit = CASE
			    WHEN SectionCode = 'BD' THEN ext.ExtraNumeric1  -- 'Book Debts' AKA Bad Debts -- handled differently
				--WHEN SectionCode = 'BI' THEN ext.ExtraNumeric1  -- 'BI Perils' - Business Interruption  -- handled differently
				WHEN SectionCode = 'CLE' THEN ext.ExtraNumeric2 -- 'CLE' - Commercial Legal Expenses
				--WHEN SectionCode = 'CLL' THEN ext.ExtraInfo10  -- 'D && O' - Corporate Legal Liability  -- text
				WHEN SectionCode = 'CP' THEN ISNULL(ext.ExtraNumeric10, 0) + ISNULL(ExtraNumeric8, 0)  -- 'CAR' - Contract Plant
				WHEN SectionCode = 'CW' THEN ext.ExtraNumeric2  -- 'CAR' - Contract Works
				--WHEN SectionCode = 'CY' THEN ext.ExtraInfo1  -- Cyber  -- text
				--WHEN SectionCode = 'DO' THEN ext.ExtraInfo2  -- 'D && O' - Directors and Officers  -- text
				--WHEN SectionCode = 'EL' THEN ext.ExtraInfo7  -- 'Liability' - Employers Liability  -- text
			--  WHEN SectionCode = 'EPL' THEN ext.ExtraInfo1  -- 'D && O' - Employment Practices Liability Section  -- text
				WHEN SectionCode = 'GIT' THEN ext.ExtraNumeric1  -- Goods In Transit
				WHEN SectionCode = 'HE' THEN ext.ExtraNumeric2  -- Healthcare
				WHEN SectionCode = 'MB' THEN ext.ExtraNumeric1  -- Machinery Breakdown/Engineering
				WHEN SectionCode = 'MY' THEN ext.ExtraNumeric4  -- Money
				WHEN SectionCode = 'PA' THEN ext.ExtraNumeric5  -- Personal Accident
				--WHEN SectionCode = 'PD' THEN ext.ExtraNumeric10  -- 'PD Perils' - Property Damage
				WHEN SectionCode = 'PI' THEN ext.ExtraNumeric1  -- 'PI Q' - Professional Indemnity
	--		  WHEN SectionCode = 'PL' THEN ext.ExtraInfo4  -- 'Liability' - Public Liability  -- text
--			  WHEN SectionCode = 'PR' THEN ext.ExtraInfo12  -- 'Liability' - Products Liability  -- text
--				  WHEN SectionCode = 'SIAR' THEN ext.ExtraInfo46  -- 'PD Perils' - Specified Items All Risks -- handled differently
				WHEN SectionCode = 'TR' THEN ext.ExtraNumeric10  -- 'TER' - Terrorism
				WHEN SectionCode = 'ZZ' THEN NULL  -- Policy Adjustments
				ELSE NULL
			END --AS Limit
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
		ON ext.RecordID = wpolicy.PolicyCode
		AND CASE
			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PA' THEN 'PA'
				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
		ELSE wpolicy.SectionCode END = ext.TabName
        WHERE ext.LineNumber = 1 --(PA has multiple lines, will use the first until further guidance)
		AND wpolicy.Limit IS NULL

		--different update for text fields
		UPDATE wpolicy
			SET Limit = CASE
				WHEN SectionCode = 'CLL' THEN REPLACE(ext.ExtraInfo10, 'K', '000')  -- 'D && O' - Corporate Legal Liability  -- text
				WHEN SectionCode = 'CY' THEN REPLACE(ext.ExtraInfo1, 'K', '000')  -- Cyber  -- text
				WHEN SectionCode = 'DO' THEN REPLACE(ext.ExtraInfo2, 'K', '000')  -- 'D && O' - Directors and Officers  -- text
				WHEN SectionCode = 'EL' THEN REPLACE(ext.ExtraInfo7, 'K', '000')  -- 'Liability' - Employers Liability  -- text
				WHEN SectionCode = 'EPL' THEN REPLACE(ext.ExtraInfo1, 'K', '000')  -- 'D && O' - Employment Practices Liability Section  -- text
				WHEN SectionCode = 'PL' THEN REPLACE(ext.ExtraInfo4, 'K', '000')  -- 'Liability' - Public Liability  -- text
				WHEN SectionCode = 'PR' THEN REPLACE(ext.ExtraInfo12, 'K', '000')  -- 'Liability' - Products Liability  -- text
				ELSE NULL
			END --AS Limit
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
		ON ext.RecordID = wpolicy.PolicyCode
		AND CASE
			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PA' THEN 'PA'
				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
				WHEN wpolicy.SectionCode = 'CLL' THEN 'DO'
				WHEN wpolicy.SectionCode = 'EPL' THEN 'DO'
				ELSE wpolicy.SectionCode END = ext.TabName
        WHERE 1 = 1
		AND wpolicy.Limit IS NULL  -- be careful not to overwrite limits we've already obtained


		--BI limits - Limit
		DROP TABLE IF EXISTS #BILimitsByPolicy;

		--different update for BI Perils, sum of ExtraNumeric20
		SELECT PolicyID AS PolicyCode
			, LocationID AS LocationCode
			, 'BI' AS SectionCode
			, SUM(ISNULL(ExtraNumeric20, 0)) AS Limit
		INTO #BILimitsByPolicy
		FROM aw_stg.websure.tblPolicyLocation
		GROUP BY PolicyID, LocationID


		UPDATE wpolicy
			SET Limit = ext.Limit
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN #BILimitsByPolicy ext
		ON ext.PolicyCode = wpolicy.PolicyCode
			AND wpolicy.SectionCode = ext.SectionCode
			AND wpolicy.LocationCode = ext.LocationCode
		WHERE 1 = 1
		AND wpolicy.SectionCode = 'BI'


    		--PD (Property) limits - Limit
		DROP TABLE IF EXISTS #PDLimitsByPolicy;

		--different update for PD, sum of ExtraNumeric19
		SELECT PolicyID AS PolicyCode
			, LocationID AS LocationCode
			, 'PD' AS SectionCode
			, SUM(ISNULL(ExtraNumeric19, 0)) AS Limit
		INTO #PDLimitsByPolicy
		FROM aw_stg.websure.tblPolicyLocation
		GROUP BY PolicyID, LocationID


		UPDATE wpolicy
			SET Limit = ext.Limit
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN #PDLimitsByPolicy ext
		ON ext.PolicyCode = wpolicy.PolicyCode
			AND wpolicy.SectionCode = ext.SectionCode
			AND wpolicy.LocationCode = ext.LocationCode
		WHERE 1 = 1
			--AND wpolicy.SectionCode IN ('PD', 'POBI', 'POLE', 'POPD', 'POPL')
		AND wpolicy.SectionCode IN ('PD')

		--Scheme 672 PD & BI Limits -- RoChamberlain SD-186157
		DROP TABLE IF EXISTS #Stage_Scheme672_Limits_PD_BI;

		SELECT qItem.PolicyCode
		,qItem.PremiumID
		,SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) AS SectionCode
		,CAST(CAST(CASE WHEN ISNUMERIC(ISNULL(REPLACE(ExtraInfo2,'%',''),100)) = 1  AND PremiumID = 'PD  BLD  BLD'
						THEN ISNULL(REPLACE(ExtraInfo2,'%',''),0)
						ELSE 0 END AS FLOAT) / 100 + 1 AS VARCHAR(20)) AS Multiplier
		,SUM(SumInsured) AS Limit
		INTO #Stage_Scheme672_Limits_PD_BI
		FROM aw_stg.websure.qryEDW_PolicyInsuredItem qItem
        JOIN [EDW_Staging].[Websure].[Policy] p ON CAST(RIGHT(p.PolicyCode, CHARINDEX('/', REVERSE(p.PolicyCode)) - 1) AS INT) = qItem.PolicyCode 
		LEFT JOIN aw_stg.websure.tblExtraInfo exInfo
		ON qItem.PolicyCode = exInfo.RecordID
		AND SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) = exInfo.TabName
		WHERE schemecode IN (672, 692) -- 2024-05-01 RMG  SD-270955 Include new Scheme 692 (GM Commericial UKC)
		AND SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) IN('PD','BI')
		GROUP BY qItem.PolicyCode
		,qItem.PremiumID
		,SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
		,ExtraInfo2

		
		DROP TABLE IF EXISTS #Scheme672_Limits_PD_BI;
		SELECT policycode
		,sectioncode
		,SUM(Limit) AS Limit
		INTO #Scheme672_Limits_PD_BI
		FROM #Stage_Scheme672_Limits_PD_BI
		GROUP BY policycode
		,sectioncode

		UPDATE wpolicy
			SET Limit = ext.Limit 
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN #Scheme672_Limits_PD_BI ext
		ON ext.PolicyCode = wpolicy.PolicyCode
			AND wpolicy.SectionCode = ext.SectionCode
		WHERE 1 = 1
		AND wpolicy.SectionCode IN ('PD','BI')

		--End of RoChamberlain SD-186157

		--SIAR limits ('Specified Items All Risks') - sum of SuminsuredChange in tblTrans
		DROP TABLE IF EXISTS #SIARLimitsByPolicy;

		SELECT PolicyID AS PolicyCode
			, 'SIAR' AS SectionCode
			, SUM(SumInsuredChange) AS Limit
		INTO #SIARLimitsByPolicy
		FROM AW_STG.Websure.tblTrans
		WHERE PremiumID LIKE '%SIAR%'--InsuredName = 'Specified Items All Risks'
		GROUP BY PolicyID

		UPDATE wpolicy
		SET Limit = ext.Limit
		FROM #PoliciesAndSectionCodes wpolicy
		JOIN #SIARLimitsByPolicy ext
		ON ext.PolicyCode = wpolicy.PolicyCode
		AND wpolicy.SectionCode = ext.SectionCode
        WHERE 1 = 1
		AND wpolicy.SectionCode = 'SIAR'

		--Standardise the format of the Limit string
		UPDATE #PoliciesAndSectionCodes
		SET Limit = SUBSTRING(Limit, 0, (CHARINDEX('.', Limit, 0)))
		WHERE CHARINDEX('.', Limit, 0) != 0

		--set to null if not a valid number
		UPDATE #PoliciesAndSectionCodes
		SET Limit = NULL
		WHERE ISNUMERIC(Limit) = 0

		UPDATE #PoliciesAndSectionCodes
	    SET OCC_LIMIT = Limit, OCC_PARTOF = Limit


		--we only want to update BI and PD entries at the location level, all other LOBs we want to update at the section level
		--update the main table occ limit
		UPDATE sd
		--SET Occurrence_PartOf = lim.Limit
		--SET Occurrence_PartOf = CASE WHEN ISNUMERIC(lim.limit) = 0 THEN NULL ELSE lim.Limit END
		/* CD - added Written Line to calculation of limit (Web-232) */
		SET Occurrence_Limit = CASE WHEN ISNUMERIC(lim.limit) = 0 THEN NULL ELSE lim.Limit * lim.WrittenLine END
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
		AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)
		WHERE sd.Occurrence_PartOf IS NULL
		AND lim.Limit IS NOT NULL
		AND lim.SectionCode NOT IN ('BI', 'PD')

		--update the main table occ limit
		UPDATE sd
		--SET Occurrence_PartOf = lim.Limit
		--SET Occurrence_PartOf = CASE WHEN ISNUMERIC(lim.limit) = 0 THEN NULL ELSE lim.Limit END
		/* CD - added Written Line to calculation of limit (Web-232) */
		SET Occurrence_Limit = CASE WHEN ISNUMERIC(lim.limit) = 0 THEN NULL ELSE lim.Limit * lim.WrittenLine END
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
			AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)
			AND sd.SectionDetailCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode + '_' + CAST(ISNULL(lim.LocationCode, 99999) AS VARCHAR(10)))
		WHERE sd.Occurrence_PartOf IS NULL
		AND lim.Limit IS NOT NULL        
		/* CD - commented next line as clause not required - the filter for BI, PD operates on the join */
		/* RC - Uncommented next line as the join logic has changed to capture BI,PD scheme 672(Location code 99999) */
		 AND lim.SectionCode IN ('BI', 'PD')

		 
		UPDATE sd
		SET sd.Occurrence_PartOf = lim.OCC_PARTOF
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
		AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)
		WHERE lim.OCC_PARTOF IS NOT NULL
		AND lim.SectionCode NOT IN ('BI', 'PD')
    
		UPDATE sd
		SET sd.Occurrence_PartOf = lim.OCC_PARTOF
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
		AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)
		AND sd.SectionDetailCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode + '_' + CAST(ISNULL(lim.LocationCode, 99999) AS VARCHAR(10)))
		WHERE lim.OCC_PARTOF IS NOT NULL
		AND lim.SectionCode IN ('BI', 'PD')


	--	OCC_ATTACH

		--------------------
		--- 1. SPECIAL CASE FOR PolicyCode IN (1079193, 1253833, 405523, 608013, 914593, 1116053, 988293, 1270883, 1327253, 446433, 711473, 982213)
		--------------------

		UPDATE lim
		SET [OCC_ATTACH] = Occ1.[OCC_ATTACH]
		FROM #PoliciesAndSectionCodes lim
		JOIN (
			SELECT DISTINCT pol.[PolicyCode]--, pol.[SchemeCode]
				  ,SUBSTRING(pol.CertificateNumber,1,15) CertificateNumber
				  ,SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) AS PremiumID
				  ,xs.[Amount] AS OCC_ATTACH
			FROM [AW_STG].[websure].[qryEDW_Policy] pol
			INNER JOIN [AW_STG].[websure].[tblPolicyXSLimit] xs ON pol.[PolicyCode] = xs.[PolicyID]
			INNER JOIN [AW_STG].[websure].[tblTrans] trans ON trans.[PolicyID] = pol.[PolicyCode]  AND trans.[ContractID] = pol.[ContractCode]
			INNER JOIN [AW_STG].[websure].[qryEDW_PolicyInsuredItem] ins ON ins.[PolicyCode] = pol.[PolicyCode] AND ins.[SchemeCode] = pol.[SchemeCode]		
			INNER JOIN [AW_STG].[websure].tblSection ts --we need a full join to ensure no EL, PR or PL duplicates, but that means we need to map all the PremiumID/SectionName values
				ON ts.SectionID = xs.ParentKey
				AND ts.[SchemeID] = pol.[SchemeCode]
				AND ts.SectionName = 
				(CASE
				WHEN SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END)
				= 'EL' THEN '1 - Employers Liability'
				WHEN SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END)
				= 'PL' THEN '2 - Public Liability'
				WHEN SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END)
				= 'PR' THEN '3 - Products Liability'
				END
				)
			WHERE 1=1
				AND xs.[XSLimitItem] = 'Attachment'
				AND xs.[TableName] = 'tblSection'
				AND pol.[CoverFrom] >= '2017-12-16'
				AND pol.[SchemeCode] IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
				--AND ins.[Premium] <> 0
				--we get a handful of extra rows when we use this
				AND (CASE WHEN ins.[SchemeCode] IN (612, 672) THEN ins.[Premium] WHEN ins.[SchemeCode] IN (692) THEN 1 ELSE 0 END) <> 0 -- 2024-05-01 RMG  SD-270955 Include new Scheme 692 (GM Commericial UKC)
				AND xs.[Amount] <> 0
				AND pol.PolicyCode IN (1079193, 1253833, 405523, 608013, 914593, 1116053, 988293, 1270883, 1327253, 446433, 711473, 982213)
			) Occ1
		ON lim.[PolicyCode] = Occ1.[PolicyCode]
		AND lim.[CertificateNumber] = Occ1.[CertificateNumber]
		AND lim.[SectionCode] = Occ1.[PremiumID]

		--------------------
		--- END SPECIAL CASE FOR PolicyCode NOT IN (1079193, 1253833, 405523, 608013, 914593, 1116053, 988293, 1270883, 1327253, 446433, 711473, 982213)
		--------------------

		--------------------
		--- 2. CASE FOR PolicyCode NOT IN (1079193, 1253833, 405523, 608013, 914593, 1116053, 988293, 1270883, 1327253, 446433, 711473, 982213)
		--------------------

		-- Update OCC_ATTACH using CROSS APPLY to get the latest XSLimit row per policy
		UPDATE lim
		SET lim.[OCC_ATTACH] = oa.[OCC_ATTACH]
		FROM #PoliciesAndSectionCodes AS lim
		JOIN (
			SELECT DISTINCT
				pol.[PolicyCode],
				SUBSTRING(pol.[CertificateNumber], 1, 15) AS [CertificateNumber],
				SUBSTRING(LEFT(ins.[PremiumID], 4),1,CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) AS [PremiumID],
				xs.[Amount] AS [OCC_ATTACH]
			FROM [AW_STG].[websure].[qryEDW_Policy] AS pol
			-- Latest XSLimit for this policy
			CROSS APPLY (
				SELECT TOP (1) xsl.[Amount]
				FROM [AW_STG].[websure].[tblPolicyXSLimit] AS xsl
				WHERE xsl.[PolicyID] = pol.[PolicyCode]
					AND xsl.[XSLimitItem] = 'Attachment'
					AND xsl.[TableName] = 'tblSection'
					AND xsl.[Amount] <> 0
				ORDER BY xsl.[XSLimitID] DESC
			) AS xs
			INNER JOIN [AW_STG].[websure].[tblTrans] AS trans ON trans.[PolicyID]   = pol.[PolicyCode] AND trans.[ContractID] = pol.[ContractCode]
			INNER JOIN [AW_STG].[websure].[qryEDW_PolicyInsuredItem] AS ins ON ins.[PolicyCode] = pol.[PolicyCode] AND ins.[SchemeCode] = pol.[SchemeCode]
			WHERE pol.[CoverFrom] >= '2017-12-16'
				AND pol.[SchemeCode] IN (612, 672, 692)
				AND (CASE WHEN ins.[SchemeCode] IN (612, 672) THEN ins.[Premium] WHEN ins.[SchemeCode] IN (692) THEN 1 ELSE 0 END) <> 0
				AND pol.[PolicyCode] NOT IN (1079193, 1253833, 405523, 608013, 914593, 1116053,988293, 1270883, 1327253, 446433, 711473, 982213)
		) AS oa ON lim.[PolicyCode]       = oa.[PolicyCode]
			 AND lim.[CertificateNumber] = oa.[CertificateNumber]
			 AND lim.[SectionCode]       = oa.[PremiumID];


		--------------------
		--- END CASE FOR PolicyCode NOT IN (1079193, 1253833, 405523, 608013, 914593, 1116053, 988293, 1270883, 1327253, 446433, 711473, 982213)
		--------------------
	
		UPDATE sd
		SET [Occurrence_Attachment] = lim.[OCC_ATTACH]
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
		AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)




	--	SIR

		UPDATE lim
		SET [SIR_LIMIT] = Occ2.[SIR_LIMIT]
		FROM #PoliciesAndSectionCodes lim
		JOIN (
			SELECT	pl.[PolicyID] AS PolicyCode, 
					SUBSTRING(pol.[CertificateNumber],1,15) [CertificateNumber],					
					SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) AS PremiumID,
					MAX(pl.[Amount]) AS SIR_LIMIT
			FROM [AW_STG].[websure].[tblPolicyXSLimit] pl
			LEFT JOIN [AW_STG].[websure].[tblSection] ts
				ON ts.[SectionID] = pl.[ParentKey]
			LEFT JOIN [AW_STG].[websure].[qryEDW_Policy] pol
				ON pol.[PolicyCode] = pl.[PolicyID]
			LEFT JOIN [AW_STG].[websure].[qryEDW_PolicyInsuredItem] ins
				ON ins.[PolicyCode] = pl.[PolicyID]
			WHERE pl.[XSLimitItem] = 'Excess to this section'
			AND pl.[TableName] = 'tblSection'
			AND ts.[SchemeID] IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
			AND pol.[CoverFrom] >= '2017-12-16'
			AND ins.[Premium] <> 0
			GROUP BY pl.[PolicyID], 
					SUBSTRING(pol.[CertificateNumber],1,15),
					SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) 
				) Occ2	ON lim.[PolicyCode] = Occ2.[PolicyCode]
						AND lim.[CertificateNumber] = Occ2.[CertificateNumber]
						AND lim.[SectionCode] = Occ2.[PremiumID]

		UPDATE sd
		SET [SelfInsuredRetention_Limit] = lim.[SIR_LIMIT]
		FROM #SectionDetail sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.PolicyCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)))
		AND sd.SectionCode = (lim.CertificateNumber + '/' + CAST(lim.PolicyCode AS VARCHAR(10)) + '_' + lim.SectionCode)







		--Final check to store a NULL instead of blanks, as blanks will break the edw 2 further down the chain
		UPDATE #SectionDetail
		SET Occurrence_PartOf = NULL WHERE TRIM(Occurrence_PartOf) = ''
		
		UPDATE #SectionDetail
		SET Occurrence_Attachment = NULL WHERE TRIM(Occurrence_Attachment) = ''
		
		UPDATE #SectionDetail
		SET Occurrence_Limit = NULL WHERE TRIM(Occurrence_Limit) = ''
		
		UPDATE #SectionDetail
		SET SelfInsuredRetention_Limit = NULL WHERE TRIM(SelfInsuredRetention_Limit) = ''

        --
		--  END CODE BLOCK TO GET RD CODES AND LIMITS
		--

        --
		--  START CODE BLOCK TO GET EXCHANGE RATES FOR LIMITS
		--

       --determine the correct accounting period, we'll use this to get the appropriate exchange rate     
		DROP TABLE IF EXISTS #AccountingPeriods;
		SELECT
			LAG(ap.accounting_period_close_date) OVER (ORDER BY ap.accounting_period_key) AS MonthStartDateTime,
			lme.ReportingMonth,
			ap.accounting_period_close_date AS MonthEndDateTime
		INTO #AccountingPeriods
		FROM EDW_PREPROD.dbo.accounting_periods AS ap
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END AS lme ON CAST(ap.accounting_period_close_date AS DATE) = lme.CloseDate;
		
		CREATE CLUSTERED INDEX IX_AccountingPeriods ON #AccountingPeriods (MonthEndDateTime, MonthStartDateTime);

		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)	FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

		UPDATE sd
		SET Occurrence_ExchangeRate = ex.ExchangeRate
		, Aggregate_Liability_ExchangeRate = ex.ExchangeRate
		FROM #SectionDetail sd
        LEFT JOIN #AccountingPeriods ap
        ON sd.Kalido_TransactionDateTime BETWEEN ap.MonthStartDateTime AND ap.MonthEndDateTime
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
        ON sd.OriginalCurrency = ex.CurrencyCode COLLATE DATABASE_DEFAULT
		AND ex.JoinMonth = (CASE WHEN ap.ReportingMonth > @max_available_rate_date THEN @max_available_rate_date ELSE ap.ReportingMonth END ) COLLATE DATABASE_DEFAULT
        WHERE sd.Occurrence_Limit IS NOT NULL


        --
		--  END CODE BLOCK TO GET EXCHANGE RATES FOR LIMITS
		--

		--Do the Hokey Cokey to record change history and leave only recent records in Websure.SectionDetail
		--NB - any inherited attributes from policy which change must be included in the SectionDetailFullHistory section (for example PolicyStatusCode)
		DECLARE @Inserts TABLE ([SectionDetailCode] VARCHAR(100))
		
		INSERT INTO [Websure].[SectionDetailFullHistory]
			(
				[InsertDatetime]
				,[PolicyCode]
				,[SectionCode]
				,[SectionDetailCode]
				,[SectionDetailName]
				,[SectionDetailEndorsementNumber]
				,[SectionDetailEndorsementStartDate]
				,[SectionDetailEndorsementEndDate]
				,[ProductCode]
				,[LOBCode]
				,[PUCCode]
				,[PLCY_SD_RECUR_FLG]
				,[PLCY_SD_CONST_CD]
				,[PLCY_SD_RSK_LOC_CD]
				,[PLCY_SD_AREA_2_CD]
				,[PLCY_SD_AREA_3_CD]
				,[PLCY_SD_GEO_CLASS_CD]
				,[ProductGroup_SectionCode]
				,[Kalido_TransactionDateTime]
				,[OriginalCurrency]
				,[Aggregate_Liability_ExchangeRate]
				,[Industry_Class]
				,[Occurrence_Limit]
				,[Occurrence_PartOf]
				,[Occurrence_Attachment]
				,[Occurrence_ExchangeRate]
				,[SelfInsuredRetention_Limit]
				,[source_key]				   
				,[PolicyStatusCode]
				,[PolicyFormCode]
			)
		OUTPUT INSERTED.[SectionDetailCode]  INTO @Inserts
		SELECT @ExecutionDatetime
			,[PolicyCode]
			,[SectionCode]
			,[SectionDetailCode]
			,[SectionDetailName]
			,[SectionDetailEndorsementNumber]
			,[SectionDetailEndorsementStartDate]
			,[SectionDetailEndorsementEndDate]
			,[ProductCode]
			,[LOBCode]
			,[PUCCode]
			,[PLCY_SD_RECUR_FLG]
			,[PLCY_SD_CONST_CD]
			,[PLCY_SD_RSK_LOC_CD]
			,[PLCY_SD_AREA_2_CD]
			,[PLCY_SD_AREA_3_CD]
			,[PLCY_SD_GEO_CLASS_CD]
			,[ProductGroup_SectionCode]
			,[Kalido_TransactionDateTime]
			,[OriginalCurrency]
			,[Aggregate_Liability_ExchangeRate]
			,[Industry_Class]
			,[Occurrence_Limit]
			,[Occurrence_PartOf]
			,[Occurrence_Attachment]
			,[Occurrence_ExchangeRate]
			,[SelfInsuredRetention_Limit]
			,[source_key]				   
			,[PolicyStatusCode] -- this will not be used downstream, but inherited from Policy table
			,[PolicyFormCode]
		FROM #SectionDetail
		EXCEPT
		SELECT @ExecutionDatetime
			,[PolicyCode]
			,[SectionCode]
			,[SectionDetailCode]
			,[SectionDetailName]
			,[SectionDetailEndorsementNumber]
			,[SectionDetailEndorsementStartDate]
			,[SectionDetailEndorsementEndDate]
			,[ProductCode]
			,[LOBCode]
			,[PUCCode]
			,[PLCY_SD_RECUR_FLG]
			,[PLCY_SD_CONST_CD]
			,[PLCY_SD_RSK_LOC_CD]
			,[PLCY_SD_AREA_2_CD]
			,[PLCY_SD_AREA_3_CD]
			,[PLCY_SD_GEO_CLASS_CD]
			,[ProductGroup_SectionCode]
			,[Kalido_TransactionDateTime]
			,[OriginalCurrency]
			,[Aggregate_Liability_ExchangeRate]
			,[Industry_Class]
			,[Occurrence_Limit]
			,[Occurrence_PartOf]
			,[Occurrence_Attachment]
			,[Occurrence_ExchangeRate]
			,[SelfInsuredRetention_Limit]
			,[source_key]		   
			,[PolicyStatusCode] -- this will not be used downstream, but inherited from Policy table
			,[PolicyFormCode]
		FROM [Websure].[SectionDetailFullHistory]
		WHERE	[IsCurrent] = 1
			
		SELECT @vn_rows_processed = @@ROWCOUNT

		UPDATE	fh
		SET		[IsCurrent] = 0,
				[UpdateDatetime] = GETDATE()		
		FROM	[Websure].[SectionDetailFullHistory] fh
		JOIN	@Inserts ins ON fh.[SectionDetailCode] = ins.[SectionDetailCode]
		WHERE	[InsertDatetime] != @ExecutionDatetime
		AND		[IsCurrent] = 1

		--quicker to truncate and reload than to selectively delete
		TRUNCATE TABLE [Websure].[SectionDetail]

		INSERT INTO [Websure].[SectionDetail]
			(
				[PolicyCode]
				,[SectionCode]
				,[SectionDetailCode]
				,[SectionDetailName]
				,[SectionDetailEndorsementNumber]
				,[SectionDetailEndorsementStartDate]
				,[SectionDetailEndorsementEndDate]
				,[ProductCode]
				,[LOBCode]
				,[PUCCode]
				,[PLCY_SD_RECUR_FLG]
				,[PLCY_SD_CONST_CD]
				,[PLCY_SD_RSK_LOC_CD]
				,[PLCY_SD_AREA_2_CD]
				,[PLCY_SD_AREA_3_CD]
				,[PLCY_SD_GEO_CLASS_CD]
				,[ProductGroup_SectionCode]
				,[Kalido_TransactionDateTime]
				,[OriginalCurrency]
				,[Aggregate_Liability_ExchangeRate]
				,[Industry_Class]
				,[Occurrence_Limit]
				,[Occurrence_PartOf]
				,[Occurrence_Attachment]
				,[Occurrence_ExchangeRate]
				,[SelfInsuredRetention_Limit]
				,[source_key]	  
				,[PolicyStatusCode] -- this will not be used downstream, but inherited from Policy table
				,[PolicyFormCode]
			)
		SELECT 
			[PolicyCode]
			,[SectionCode]
			,[SectionDetailCode]
			,[SectionDetailName]
			,[SectionDetailEndorsementNumber]
			,[SectionDetailEndorsementStartDate]
			,[SectionDetailEndorsementEndDate]
			,[ProductCode]
			,[LOBCode]
			,[PUCCode]
			,[PLCY_SD_RECUR_FLG]
			,[PLCY_SD_CONST_CD]
			,[PLCY_SD_RSK_LOC_CD]
			,[PLCY_SD_AREA_2_CD]
			,[PLCY_SD_AREA_3_CD]
			,[PLCY_SD_GEO_CLASS_CD]
			,[ProductGroup_SectionCode]
			,[Kalido_TransactionDateTime]
			,[OriginalCurrency]
			,[Aggregate_Liability_ExchangeRate]
			,[Industry_Class]
			,[Occurrence_Limit]
			,[Occurrence_PartOf]
			,[Occurrence_Attachment]
			,[Occurrence_ExchangeRate]
			,[SelfInsuredRetention_Limit]
			,[source_key]		   
			,[PolicyStatusCode]  -- this will not be used downstream, but inherited from Policy table
			,[PolicyFormCode]
		FROM [Websure].[SectionDetailFullHistory]
		WHERE	[InsertDatetime] >= @StageFromDate
		AND		[IsCurrent] = 1
		
		

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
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

    END CATCH;	
