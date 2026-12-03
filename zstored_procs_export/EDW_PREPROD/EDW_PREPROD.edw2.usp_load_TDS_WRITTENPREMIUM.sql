-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_TDS_WRITTENPREMIUM


--exec EDW_PREPROD.edw2.usp_load_TDS_WRITTENPREMIUM 1  -- 1 minute
--SELECT count(*) FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM WHERE [DIRECT_MASTER_POLICY] LIKE 'L%' 

CREATE PROCEDURE edw2.usp_load_TDS_WRITTENPREMIUM (@source_key INT)
	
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
		
      --GENIUS
	  IF @source_key IN ( 2 )
	  BEGIN

		SELECT 
		DISTINCT sect_det.be_id COLLATE DATABASE_DEFAULT+'/'+cov.CoverageEndorsementNumber AS ExistingCovEnd
		INTO #ExistingCovEnd
		FROM edw_staging.genius.Coverage Cov
			LEFT JOIN [EDW_PREPROD].dbo.[ATT_PLCY_SECT_DET_EDW] sect_det 
				ON Cov.SectionDetailCode COLLATE DATABASE_DEFAULT = sect_det.PLCY_SECT_DET_CD 
			inner JOIN EDW_PREPROD.edw2.TDS_WRITTENPREMIUM TDS
				ON TDS.DIRECT_MASTER_POLICY COLLATE DATABASE_DEFAULT = sect_det.BE_ID 
					AND Cov.CoverageEndorsementNumber COLLATE DATABASE_DEFAULT= TDS.CovEndNum
		WHERE Coveragetype = 'Premium'

		--SELECT COUNT(*) 
		DELETE
		FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM 
		WHERE DIRECT_MASTER_POLICY COLLATE DATABASE_DEFAULT+'/'+CovEndNum IN (
				SELECT ExistingCovEnd FROM #ExistingCovEnd )
		
		INSERT INTO EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
		(       
		   [TRANSACTION_DATE]		   
		  ,[DIRECT_MASTER_POLICY]
		  ,[WRITTEN_PREMIUM_UPDATE_DA]
		  ,[ORIG_ORIGINAL_CURRENCY]
		  ,[TRANSACTION_REF]
		  ,[WRITTEN_PREMIUM__ORIGINAL]
		  ,[WRITTEN_PREMIUM__USD_]
		  ,[CovEndNum]
		  ,[FINANCIALS_EXCHANGE_RATE]
		  ,INSERT_DATETIME
		  ,source_key
		) 

			SELECT 
			cast(SUBSTRING(Kalido_TransactionDateTime,1,10) as DATETIME) as TRANSACTION_DATE,
			sect_det.BE_ID as DIRECT_MSTR_PLCY,
			 mtap.be_id as Written_Premium_Update_Day_,
			or_c.old_be_id as ORIG_CURR,
			CONVERT(varchar(255), newid()) as TRANSACTION_REF,
			Premium as WRITTEN_PREMIUM_ORIG,
			PremiumUSD as WRITTEN_PREMIUM_USD, 
			CoverageEndorsementNumber,
			ExchangeRate as FINANCIALS_EXCHANGE_RATE
			,GETDATE()
			,1 AS source_key
			FROM EDW_STAGING.genius.Coverage WP
			LEFT JOIN [EDW_PREPROD].dbo.[ATT_PLCY_SECT_DET_EDW] sect_det ON WP.SectionDetailCode COLLATE DATABASE_DEFAULT = sect_det.PLCY_SECT_DET_CD 
            LEFT JOIN EDW_PREPROD.cognos.[att_orig_curr] or_c ON WP.CoverageOrigCurrency = or_c.orig_curr_cd  
				AND or_c.end_date = '9999-12-31 00:00:00.000'
			LEFT JOIN EDW_PREPROD..MAP_TIME mtap ON substring(Kalido_TransactionDateTime,7,4) + 'M' + substring(Kalido_TransactionDateTime,1,2) + 'D' + substring(Kalido_TransactionDateTime,4,2) COLLATE DATABASE_DEFAULT = mtap.DAY_CODE
			Where CoverageType = 'Premium'
			--AND sect_det.be_id COLLATE DATABASE_DEFAULT+'/'+WP.CoverageEndorsementNumber NOT IN (
			--	SELECT ExistingCovEnd FROM #ExistingCovEnd )

		DROP TABLE #ExistingCovEnd;
		
		UPDATE EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
		SET hash_byte_audit_number = CAST(HASHBYTES(
													   'MD5',
													   CONCAT(                                                             
																 [DIRECT_MASTER_POLICY],
																 [TRANSACTION_DATE],
																 [WRITTEN_PREMIUM__ORIGINAL],
																 [CovEndNum]
															 )
												   ) AS VARCHAR(32)),
			concatenated_audit_string = CONCAT(
												  [DIRECT_MASTER_POLICY],
												  '_',
												  [TRANSACTION_DATE],
												  '_',
												  [WRITTEN_PREMIUM__ORIGINAL],
												  '_',
												  [CovEndNum]
											  )
		WHERE 1=1
		AND Audit_number IS NULL
		AND source_key = 2;

		EXEC EDW_PREPROD.cognos.usp_load_audit_numbers_writtenpremium 2;        
		
	  END  -- genius

      --OPENBOX
	  IF @source_key IN ( 1 )
	  BEGIN

	--  SELECT TOp 10  Written_Premium_Update_Day_, SectionStatus, * FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS WHERE SectionDetailCode = 'LSD2'
--	  SELECT TOp 10 Written_Premium_Update_Day_, SectionStatus, * FROM EDW_Staging.openbox.SectionDetail WHERE SectionDetailCode = 'LSD2'

		IF EXISTS (SELECT 1 FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM WHERE DIRECT_MASTER_POLICY LIKE 'L%')
		BEGIN

		  DELETE FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM WHERE DIRECT_MASTER_POLICY LIKE 'L%'
		  --SELECT TOp 10 * FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM WHERE DIRECT_MASTER_POLICY LIKE 'L%' ORDER BY TRANSACTION_DATE DESC
		  --SELECT COUNT(*) FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM WHERE DIRECT_MASTER_POLICY LIKE 'L%'

		END

    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#STG_CBE_Written_Premium_LLYDS'))  
     DROP TABLE #STG_CBE_Written_Premium_LLYDS  

;WITH CTE_Written_Premium
AS
(
SELECT
lPolicySectionKey                           = SD.lPolicySectionKey,
lOriginalPolicySectionKey                   = SD.lOriginalPolicySectionKey,
lPolicyActivityKey                          = PA.lPolicyActivityKey,
lPolicyLiabilityKey                         = PL.lPolicyLiabilityKey,
lPolicyLiabilityDeductionKey                = 0,
DIRECT_MSTR_PLCY                            = SD.SectionDetailCode,
---PLCY LEVEL
PLCY_ORIG_CURR_CD                           = pcurrency.OrigCurrencyCode,--SD.OriginalCurrency,
PLCY_EFF_EXCHANGE_RATE                      = CAST(0 AS DECIMAL(22,9)),
PLCY_WRITTEN_PREMIUM_ORIG                   = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG               = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT       = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT   = CAST(0 AS DECIMAL(22,2)),
---TRANSACTION LEVEL
ORIG_ORIG_CURR_CD                           = currency.OrigCurrencyCode,
WRITTEN_PREMIUM_UPDATE_DA_CD                = SD.Written_Premium_Update_Day_,
TRANSACTION_REFERENCE                       = CONVERT(VARCHAR,PL.lPolicyLiabilityKey),---this has to change
TRANSACTION_DATE                            = CAST(CONVERT(VARCHAR,SD.Kalido_TransactionDateTime,120) AS DATETIME),
CovEndNum                                   = SD.SectionDetailEndorsementNumber,
FINANCIALS_EXCHANGE_RATE                    = CAST(currency.DROE AS DECIMAL(22,9)),
FINANCIALS_BOOKED_EXCHANGE_RATE             = CAST(PL.dLiabilityPremiumROE AS DECIMAL(22,9)),
WRITTEN_PREMIUM_ORIG                        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0 ELSE CAST(((PS.dActualEstimatedLinePC/100)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_USD                         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((PS.dActualEstimatedLinePC/(PL.dLiabilityPremiumROE*100))  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_ORIG                    = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0 ELSE CAST(((PS.dActualEstimatedLinePC/100)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_USD                     = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((PS.dActualEstimatedLinePC/(PL.dLiabilityPremiumROE*100))  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_ORIG_CENTPERCENT            = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_USD_CENTPERCENT             = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((1/PL.dLiabilityPremiumROE)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_USD_CENTPERCENT         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((1/PL.dLiabilityPremiumROE)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
REV_CD_CD                                   ='PRM',---premium,
REV_CD_PCT                                  = CAST(dDeductionsPC AS DECIMAL(5,2)),
WRTN_LN_PCT                                 = CAST(ISNULL(PS.dWrittenLinePC,0) AS DECIMAL(18,8)),
EST_LN_PCT                                  = CAST(ISNULL(PS.dActualEstimatedLinePC,0) AS DECIMAL(18,8)),
EST_SNG_PCT                                 = CAST(ISNULL(PS.dEstimatedSigningDownPC,0) AS DECIMAL(18,8)),
SGN_LN_PCT                                  = CAST(ISNULL(PS.dActualSignedLinePC,0) AS DECIMAL(18,8)),
ACTL_SGN_LN_PCT                             = ISNULL(PS.dSignedLinePC,0),
ACTL_SGN_ORDER_PCT                          = ISNULL(PS.dSignedOrderPC,0),
COMBINED_RATIO                              = ISNULL(PS.dAWCombinedRatio,0)         
FROM EDW_Staging.openbox.SectionDetail SD
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON SD.lPolicySectionKey=PS.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL
ON PL.lPolicySectionKey = SD.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
LEFT JOIN EDW_Staging.openbox.OriginalCurrency currency
ON PL.lLiabilityPremiumCcyKey=currency.lCurrencyKey
LEFT JOIN EDW_Staging.openbox.OriginalCurrency pcurrency
ON PA.lPolicyActivityCurrencyKey=pcurrency.lcurrencykey
--LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS pcurr
--ORDER BY SD.SectionDetailCode
--select * from PolicySection where ssectionreference='P00083L10AA'
--select dTotalRatedPremium100,* from PolicyLiability where lPolicySectionKey in (112,148)
UNION ALL
/**************************
Deductions
**************************/
SELECT
lPolicySectionKey                           = SD.lPolicySectionKey,
lOriginalPolicySectionKey                   = SD.lOriginalPolicySectionKey,
lPolicyActivityKey                          = PA.lPolicyActivityKey,
lPolicyLiabilityKey                         = PL.lPolicyLiabilityKey,
lPolicyLiabilityDeductionKey                = PLD.lPolicyLiabilityDeductionKey,
DIRECT_MSTR_PLCY                            = SD.SectionDetailCode,
---PLCY LEVEL
PLCY_ORIG_CURR_CD                           = pcurrency.OrigCurrencyCode,--SD.OriginalCurrency,
PLCY_EFF_EXCHANGE_RATE                      = CAST(0 AS DECIMAL(22,9)),
PLCY_WRITTEN_PREMIUM_ORIG                   = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG               = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT       = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT   = CAST(0 AS DECIMAL(22,2)),
--TRANSACTION LEVEL
ORIG_ORIG_CURR_CD                           = currency.OrigCurrencyCode,
WRITTEN_PREMIUM_UPDATE_DA_CD                = SD.Written_Premium_Update_Day_,
TRANSACTION_REFERENCE                       = CONVERT(VARCHAR,PL.lPolicyLiabilityKey) + REPLICATE('0',10-LEN(CONVERT(VARCHAR,PLD.lPolicyDeductionKey))) + CONVERT(VARCHAR,PLD.lPolicyDeductionKey),---this has to change
TRANSACTION_DATE                            = CAST(CONVERT(VARCHAR,SD.Kalido_TransactionDateTime,120) AS DATETIME),
CovEndNum                                   = SD.SectionDetailEndorsementNumber,
FINANCIALS_EXCHANGE_RATE                    = CAST(currency.DROE AS DECIMAL(22,9)),
FINANCIALS_BOOKED_EXCHANGE_RATE             = CAST(PLD.dPolicyInterestDeductionROE AS DECIMAL(22,9)),
WRITTEN_PREMIUM_ORIG                        = 0,
WRITTEN_PREMIUM_USD                         = 0,
WRITTEN_NET_PREMIUM_ORIG                    = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END) * CAST(PLD.dDeductionAmountW AS DECIMAL(22,2))) END,
WRITTEN_NET_PREMIUM_USD                     = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PLD.dPolicyInterestDeductionROE = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END) * CAST((PLD.dDeductionAmountW/PLD.dPolicyInterestDeductionROE) AS DECIMAL(22,2))) END,
WRITTEN_PREMIUM_ORIG_CENTPERCENT            = 0,
WRITTEN_PREMIUM_USD_CENTPERCENT             = 0,
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PS.dActualEstimatedLinePC = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END)  * CAST((PLD.dDeductionAmountW*100)/PS.dActualEstimatedLinePC AS DECIMAL(22,2))) END,
WRITTEN_NET_PREMIUM_USD_CENTPERCENT         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PLD.dPolicyInterestDeductionROE = 0 OR PS.dActualEstimatedLinePC = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END)  * CAST(((PLD.dDeductionAmountW*100)/PS.dActualEstimatedLinePC/PLD.dPolicyInterestDeductionROE) AS DECIMAL(22,2))) END,
REV_CD_CD                                   = COALESCE(TOD.RevenueCode,'-9999'),
REV_CD_PCT                                  = CAST(ISNULL(PLD.DeductionPC,0) AS DECIMAL(5,2)),
WRTN_LN_PCT                                 = CAST(ISNULL(PS.dWrittenLinePC,0) AS DECIMAL(18,8)),
EST_LN_PCT                                  = CAST(ISNULL(PS.dActualEstimatedLinePC,0) AS DECIMAL(18,8)),
EST_SNG_PCT                                 = CAST(ISNULL(PS.dEstimatedSigningDownPC,0) AS DECIMAL(18,8)),
SGN_LN_PCT                                  = CAST(ISNULL(PS.dActualSignedLinePC,0) AS DECIMAL(18,8)),
ACTL_SGN_LN_PCT                             = ISNULL(PS.dSignedLinePC,0),
ACTL_SGN_ORDER_PCT                          = ISNULL(PS.dSignedOrderPC,0),
COMBINED_RATIO                              = ISNULL(PS.dAWCombinedRatio,0)
FROM EDW_Staging.openbox.SectionDetail SD
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON SD.lPolicySectionKey=PS.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL
ON PL.lPolicySectionKey = SD.lPolicySectionKey
JOIN SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction PLD
ON PL.lPolicyLiabilityKey=PLD.lPolicyLiabilityKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
LEFT JOIN EDW_Staging.openbox.OriginalCurrency currency
ON PLD.lPolicyInterestDeductionCcyKey=currency.lCurrencyKey
LEFT JOIN EDW_Staging.openbox.RevenueCode TOD
ON PLD.lTypeOfDeductionKey=TOD.lTypeOfDeductionKey
LEFT JOIN EDW_Staging.openbox.OriginalCurrency pcurrency
ON PA.lPolicyActivityCurrencyKey=pcurrency.lcurrencykey
)

/*
INSERT INTO #STG_CBE_Written_Premium_LLYDS 
(
	lPolicySectionKey
	,lOriginalPolicySectionKey
	,lPolicyActivityKey
	,lPolicyLiabilityKey
	,lPolicyLiabilityDeductionKey
	,DIRECT_MSTR_PLCY
	---PLCY LEVEL
	,PLCY_ORIG_CURR_CD
	,PLCY_EFF_EXCHANGE_RATE
	,PLCY_WRITTEN_PREMIUM_ORIG
	,PLCY_WRITTEN_NET_PREMIUM_ORIG
	,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,ORIG_ORIG_CURR_CD
	,WRITTEN_PREMIUM_UPDATE_DA_CD
	,TRANSACTION_REFERENCE
	,TRANSACTION_DATE
	,CovEndNum
	,FINANCIALS_EXCHANGE_RATE
	,FINANCIALS_BOOKED_EXCHANGE_RATE
	,WRITTEN_PREMIUM_ORIG
	,WRITTEN_PREMIUM_USD
	,WRITTEN_NET_PREMIUM_ORIG
	,WRITTEN_NET_PREMIUM_USD
	,WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_PREMIUM_USD_CENTPERCENT
	,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
	,REV_CD_CD
	,REV_CD_PCT
	,WRTN_LN_PCT
	,EST_LN_PCT
	,EST_SNG_PCT
	,SGN_LN_PCT
	,ACTL_SGN_LN_PCT
	,ACTL_SGN_ORDER_PCT	
	,COMBINED_RATIO
)
*/

SELECT
lPolicySectionKey
	,lOriginalPolicySectionKey
	,lPolicyActivityKey
	,lPolicyLiabilityKey
	,lPolicyLiabilityDeductionKey
	,DIRECT_MSTR_PLCY
	---PLCY LEVEL
	,PLCY_ORIG_CURR_CD
	,PLCY_EFF_EXCHANGE_RATE
	,PLCY_WRITTEN_PREMIUM_ORIG
	,PLCY_WRITTEN_NET_PREMIUM_ORIG
	,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,ORIG_ORIG_CURR_CD
	,WRITTEN_PREMIUM_UPDATE_DA_CD
	,TRANSACTION_REFERENCE
	,TRANSACTION_DATE
	,CovEndNum
	,FINANCIALS_EXCHANGE_RATE
	,FINANCIALS_BOOKED_EXCHANGE_RATE
	,WRITTEN_PREMIUM_ORIG
	,WRITTEN_PREMIUM_USD
	,WRITTEN_NET_PREMIUM_ORIG
	,WRITTEN_NET_PREMIUM_USD
	,WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_PREMIUM_USD_CENTPERCENT
	,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
	,REV_CD_CD
	,REV_CD_PCT
	,WRTN_LN_PCT
	,EST_LN_PCT
	,EST_SNG_PCT
	,SGN_LN_PCT
	,ACTL_SGN_LN_PCT
	,ACTL_SGN_ORDER_PCT	
	,COMBINED_RATIO
INTO #STG_CBE_Written_Premium_LLYDS 
FROM CTE_Written_Premium
--WHERE COMBINED_RATIO <> 0 


UPDATE TDS
SET WRITTEN_NET_PREMIUM_ORIG=WRITTEN_PREMIUM_ORIG + ISNULL(DED.DeductionOrig,0)
,WRITTEN_NET_PREMIUM_USD=WRITTEN_PREMIUM_USD + ISNULL(DED.DeductionUSD,0)
,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=WRITTEN_PREMIUM_ORIG_CENTPERCENT + ISNULL(DED.DeductionCentPercentOrig,0)
,WRITTEN_NET_PREMIUM_USD_CENTPERCENT=WRITTEN_PREMIUM_USD_CENTPERCENT + ISNULL(DED.DeductionCentPercentUSD,0)
FROM #STG_CBE_Written_Premium_LLYDS TDS
LEFT JOIN
(
	SELECT lPolicyLiabilityKey
	,SUM(WRITTEN_PREMIUM_ORIG) AS DeductionOrig
	,SUM(WRITTEN_PREMIUM_USD) AS DeductionUSD
	,SUM(WRITTEN_PREMIUM_ORIG_CENTPERCENT) AS DeductionCentPercentOrig
	,SUM(WRITTEN_PREMIUM_USD_CENTPERCENT) AS DeductionCentPercentUSD
	FROM #STG_CBE_Written_Premium_LLYDS TDS
	WHERE lPolicyLiabilityDeductionKey <> 0
	--and sectionreference='P00064H10AA'
	GROUP BY lPolicyLiabilityKey

)DED

ON TDS.lPolicyLiabilityKey=DED.lPolicyLiabilityKey
WHERE TDS.lPolicyLiabilityDeductionKey=0



UPDATE TDS
SET
PLCY_WRITTEN_PREMIUM_ORIG=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_PREMIUM_USD * PA.dROE) ELSE TDS.WRITTEN_PREMIUM_ORIG END,
PLCY_WRITTEN_NET_PREMIUM_ORIG=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_NET_PREMIUM_USD * PA.dROE) ELSE TDS.WRITTEN_NET_PREMIUM_ORIG END,
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_PREMIUM_USD_CENTPERCENT * PA.dROE) ELSE TDS.WRITTEN_PREMIUM_ORIG_CENTPERCENT END,
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_NET_PREMIUM_USD_CENTPERCENT/TDS.FINANCIALS_BOOKED_EXCHANGE_RATE) * PA.dROE ELSE TDS.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT END
FROM #STG_CBE_Written_Premium_LLYDS TDS
JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=TDS.lPolicyActivityKey
WHERE WRITTEN_NET_PREMIUM_ORIG <> 0

/***************************
UPDATE PLCY_EFF_EXCHANGE_RATE
***************************/

UPDATE TDS
SET PLCY_EFF_EXCHANGE_RATE=TOT_PLCY_WRITTEN_PREMIUM_ORIG/TOT_WRITTEN_PREMIUM_USD
FROM #STG_CBE_Written_Premium_LLYDS TDS
JOIN
	(	SELECT lOriginalPolicySectionKey,SUM(PLCY_WRITTEN_PREMIUM_ORIG) AS TOT_PLCY_WRITTEN_PREMIUM_ORIG,SUM(WRITTEN_PREMIUM_USD) AS TOT_WRITTEN_PREMIUM_USD
		FROM #STG_CBE_Written_Premium_LLYDS
		GROUP BY lOriginalPolicySectionKey
	)TDSPLCY
ON TDS.lOriginalPolicySectionKey=TDSPLCY.lOriginalPolicySectionKey
WHERE TDSPLCY.TOT_PLCY_WRITTEN_PREMIUM_ORIG <> 0	

--SELECT TOP 10 * FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
--SELECT TOP 10 * FROM EDW_PREPROD.whsusr.RS_Written_Premium

		INSERT INTO EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
		( 
		   [DIRECT_MASTER_POLICY]
		  ,[ORIG_ORIGINAL_CURRENCY]
		  ,[WRITTEN_PREMIUM_UPDATE_DA]
		  ,[TRANSACTION_REF]
		  ,AUDIT_NBR  -- new
		  ,[TRANSACTION_DATE]		   
	       ,CovEndNum
		  ,[FINANCIALS_EXCHANGE_RATE]
          ,FINANCIALS_BOOKED_EXCHANGE_RATE  --new
		  ,[WRITTEN_PREMIUM__ORIGINAL]
		  ,[WRITTEN_PREMIUM__USD_]
		  --new
	      ,WRITTEN_NET_PREMIUM_ORIG
	      ,WRITTEN_NET_PREMIUM_USD
		  ,WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_PREMIUM_USD_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
		  ,REV_CD_OID
		  ,REV_CD_PCT
		  ,WRTN_LN_PCT
		  ,EST_LN_PCT
		  ,EST_SNG_PCT
		  ,SGN_LN_PCT
		  ,ACTL_SGN_LN_PCT
		  ,ACTL_SGN_ORDER_PCT
	---PLCY LEVEL
		  ,PLCY_ORIG_CURR_CD
		  ,PLCY_EFF_EXCHANGE_RATE
		  ,PLCY_WRITTEN_PREMIUM_ORIG
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG
		  ,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,COMBINED_RATIO
		  --end new
		  ,INSERT_DATETIME
		  ,source_key

		) 
		SELECT 
		   TDS.DIRECT_MSTR_PLCY AS [DIRECT_MASTER_POLICY]
		   ,vmoc.BE_ID AS [ORIG_ORIGINAL_CURRENCY]
		  ,mt_ato.DAY_ AS [WRITTEN_PREMIUM_UPDATE_DA]
		  ,TDS.TRANSACTION_REFERENCE AS [TRANSACTION_REF]
		  ,AUDIT_NBR = CAST(TDS.TRANSACTION_REFERENCE AS NUMERIC(20,0))  -- new
		  ,[TRANSACTION_DATE]		    = TDS.TRANSACTION_DATE
		  ,TDS.CovEndNum AS [CovEndNum]
		  ,TDS.FINANCIALS_EXCHANGE_RATE AS [FINANCIALS_EXCHANGE_RATE],
			FINANCIALS_BOOKED_EXCHANGE_RATE				= TDS.FINANCIALS_BOOKED_EXCHANGE_RATE
		  ,TDS.WRITTEN_PREMIUM_ORIG AS [WRITTEN_PREMIUM__ORIGINAL]
		  ,TDS.WRITTEN_PREMIUM_USD AS [WRITTEN_PREMIUM__USD_],
			WRITTEN_NET_PREMIUM_ORIG					= TDS.WRITTEN_NET_PREMIUM_ORIG,
			WRITTEN_NET_PREMIUM_USD						= TDS.WRITTEN_NET_PREMIUM_USD,
			WRITTEN_PREMIUM_ORIG_CENTPERCENT			= TDS.WRITTEN_PREMIUM_ORIG_CENTPERCENT,
			WRITTEN_PREMIUM_USD_CENTPERCENT				= TDS.WRITTEN_PREMIUM_USD_CENTPERCENT,
			WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT		= TDS.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT,
			WRITTEN_NET_PREMIUM_USD_CENTPERCENT			= TDS.WRITTEN_NET_PREMIUM_USD_CENTPERCENT,
			REV_CD_OID									= rev_cd.BE_ID,
			REV_CD_PCT									= TDS.REV_CD_PCT,
			WRTN_LN_PCT									= TDS.WRTN_LN_PCT,
			EST_LN_PCT									= TDS.EST_LN_PCT,
			EST_SNG_PCT									= TDS.EST_SNG_PCT,
			SGN_LN_PCT									= TDS.SGN_LN_PCT,
			ACTL_SGN_LN_PCT								= TDS.ACTL_SGN_LN_PCT,
			ACTL_SGN_ORDER_PCT							= TDS.ACTL_SGN_ORDER_PCT,

			---PLCY LEVEL
			PLCY_ORIG_CURR_CD							= TDS.PLCY_ORIG_CURR_CD,
			PLCY_EFF_EXCHANGE_RATE						= TDS.PLCY_EFF_EXCHANGE_RATE,
			PLCY_WRITTEN_PREMIUM_ORIG					= TDS.PLCY_WRITTEN_PREMIUM_ORIG,
			PLCY_WRITTEN_NET_PREMIUM_ORIG				= TDS.PLCY_WRITTEN_NET_PREMIUM_ORIG,
			PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT		= TDS.PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT,
			PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT	= TDS.PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT			

			, COMBINED_RATIO							= TDS.COMBINED_RATIO
		  , GetDate() AS INSERT_DATETIME
		  ,1 AS source_key
		FROM #STG_CBE_Written_Premium_LLYDS TDS
		INNER JOIN EDW_PREPROD.dbo.vw_MAP_ORIGINAL_CURRENCY vmoc
		ON TDS.ORIG_ORIG_CURR_CD = vmoc.ISO_CODE COLLATE DATABASE_DEFAULT
		JOIN EDW_PREPROD.dbo.map_time mt_ato 
		ON TDS.WRITTEN_PREMIUM_UPDATE_DA_CD collate database_default = mt_ato.DAY_CODE
		JOIN EDW_PREPROD.dbo.ATT_REV_CD rev_cd 
		ON TDS.REV_CD_CD collate database_default=rev_cd.REV_CD_CD AND  rev_cd.END_DATE = '12/31/9999'

		UPDATE EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
		SET hash_byte_audit_number = CAST(HASHBYTES(
													   'MD5',
													   CONCAT(                                                             
																 [DIRECT_MASTER_POLICY],
																 [TRANSACTION_DATE],
																 [WRITTEN_PREMIUM__ORIGINAL],
																 [CovEndNum]
															 )
												   ) AS VARCHAR(32)),
			concatenated_audit_string = CONCAT(
												  [DIRECT_MASTER_POLICY],
												  '_',
												  [TRANSACTION_DATE],
												  '_',
												  [WRITTEN_PREMIUM__ORIGINAL],
												  '_',
												  [CovEndNum]
											  )
		WHERE 1=1
		AND Audit_number IS NULL
		AND source_key = 1;

		--EXEC EDW_PREPROD.cognos.usp_load_audit_numbers_writtenpremium 1;        
		
	  END  -- openbox

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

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

