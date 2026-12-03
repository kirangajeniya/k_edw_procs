-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Coverage


CREATE PROCEDURE SSIS.usp_DRW_Coverage
AS 

	/*****************************************************************************
	**		Name:	SRC_DRW_DB.SSIS.usp_DRW_Coverage
	**		Desc:	add description here



			07/24/2009		rmotiani
			10/12/2012		Tom Pickrell	remove join to branch table
			11/27/2012		Tom Pickrell	Update proc for subid >= 1000000
			1/2/13			rmm				template
			1/30/13			tap				performance tune
			2/18/14			tap				get original currency and exchange rate FROM   submission cdc table
			11/03/2015		Edwin I.		Removed Merge function and Modified Script with Delete & Insert


	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100), 
        @vn_last_processed_event_id BIGINT, 
        @vn_max_event_id BIGINT, 
        @vdt_process_start_datetime DATETIME, 
        @vdt_process_END_datetime DATETIME, 
        @vn_rows_processed BIGINT, 
        @vdt_data_datetime DATETIME, 
        @vs_user_message VARCHAR(8000), 
        @vn_error INT, 
        @vn_error_severity INT, 
        @vn_error_state INT, 
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

					DELETE EDW_Staging.dbo.MAP_DRW_COVERAGE WHERE PolicyCode LIKE 'CLM%'
				
					DELETE FROM    EDW_Staging.dbo.MAP_DRW_COVERAGE											   
					WHERE  PolicyCode IN (SELECT  DISTINCT CASE    WHEN  LEN(subid) < 6 THEN  REPLICATE('0', 6 - LEN(subid)) + subid ELSE  subid END AS subid FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta);


					INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					( 
						PolicyCode, 
						SectionCode, 
						SectionDetailCode, 
						CoverageCode, 
						CoverageEndorsementNumber, 
						CoverageName, 
						CoverageCategory, 
						CoverageType, 
						CoverageEndorsementStartDate, 
						CoverageEndorsementEndDate, 
						Kalido_TransactionDateTime, 
						CoverageOrigCurrency, 
						Deductible1Currency, 
						Deductible2Currency, 
						PremiumRate, 
						Premium, 
						PremiumUSD, 
						ExchangeRate, 
						RatingBasisAmount, 
						LimitAmount, 
						LimitAmountUSD, 
						Deductible1, 
						Deductible1USD, 
						Deductible2, 
						Deductible2USD, 
						COV_FLG_1, 
						COV_FLG_2, 
						COV_FLG_3, 
						COV_NBR_1, 
						COV_EXT_CD_1, 
						COV_EXT_CD_2, 
						COV_EXT_DT_1, 
						COV_EXT_DT_2, 
						COV_EXT_DT_3, 
						COV_EXT_DT_4, 
						COV_EXT_NBR_1, 
						COV_EXT_NBR_2, 
						COV_EXT_NBR_3, 
						COV_EXT_NBR_4, 
						COV_EXT_NBR_5, 
						COV_EXT_NBR_6, 
						COV_NARTVE, 
						COV_EXT_REF_1, 
						COV_EXT_REF_2, 
						COV_ProductCode, 
						COV_POLL_CD, 
						COV_IND_CLASS, 
						NJ_SURPLUS, 
						AUDITABLE, 
						ADMITTED, 
						EXEMPT, 
						SUB_PROD_COMM_PCT
				)
			SELECT 
						[PolicyCode]						= CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
						[SectionCode]						= CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
						[SectionDetailCode]					= CASE  WHEN rl.policy_account_state is null THEN 
																   CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
															  ELSE CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
						[CoverageCode]						= CASE  WHEN rl.policy_account_state is null THEN 
																   CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001001'
															  ELSE CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '001' END, 
						[CoverageEndorsementNumber]			= '000', 
						[CoverageName]						= CASE  WHEN rl.policy_account_state is null THEN 
																   CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001001PREM' 
															  ELSE CASE  WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '001PREM' END,  -- AGL or OCC or PREM -- work here
						[CoverageCategory]					= 'INT', 
						[CoverageType]						= 'Premium',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
						[CoverageEndorsementStartDate]		= subeffdate, 
						[CoverageEndorsementEndDate]		= subexpdate, 
						[Kalido_TransactionDateTime]		= subeffdate, 
						[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
						[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
						[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
						[PremiumRate]						= '.0000000', 
						[Premium]							= CASE  WHEN EXCHANGE_RATE = '1' THEN subpremium ELSE CAST(CAST(subpremium as DECIMAL(38, 15))/CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
						[PremiumUSD]						= subpremium, 
						[ExchangeRate]						= EXCHANGE_RATE, 
						[RatingBasisAmount]					= '0', 
						[LimitAmount]						= CONVERT(VARCHAR(20), '0'),  -- if occ or agg THEN limit ELSE 0
						[LimitAmountUSD]					= CONVERT(VARCHAR(20), '0'),  
						[Deductible1]						= CASE  WHEN EXCHANGE_RATE = '1' THEN subpremium ELSE CAST(CAST(subpremium as DECIMAL(38, 15))/CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END,  -- if occ or agg THEN PartOf ELSE subpremium
						[Deductible1USD]					= subpremium, 
						[Deductible2]						= CONVERT(VARCHAR(20), '0'),  -- if occ or agg THEN Attachment ELSE 0
						[Deductible2USD]					= CONVERT(VARCHAR(20), '0'), 
						[COV_FLG_1]							= CASE  WHEN rl.policy_account_state is null THEN ins.DomicileState ELSE rl.policy_account_state END, 
						[COV_FLG_2]							= NULL, 
						[COV_FLG_3]							= NULL, 
						[COV_NBR_1]							= NULL, 
						[COV_EXT_CD_1]						= 'Uncoded', 
						[COV_EXT_CD_2]						= 'Uncoded', 
						[COV_EXT_DT_1]						= '01/01/1900', 
						[COV_EXT_DT_2]						= '01/01/1900', 
						[COV_EXT_DT_3]						= '01/01/1900', 
						[COV_EXT_DT_4]						= '01/01/1900', 
						[COV_EXT_NBR_1]						= NULL, 
						[COV_EXT_NBR_2]						= NULL, 
						[COV_EXT_NBR_3]						= NULL, 
						[COV_EXT_NBR_4]						= NULL, 
						[COV_EXT_NBR_5]						= NULL, 
						[COV_EXT_NBR_6]						= NULL, 
						[COV_NARTVE]						= NULL, 
						[COV_EXT_REF_1]						= NULL, 
						[COV_EXT_REF_2]						= NULL, 	
						[COV_ProductCode]					= upper(left(replace(replace(replace(replace(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
						[COV_POLL_CD]						= NULL, 
						[COV_IND_CLASS]						= NULL, 
						[NJ_SURPLUS]						= NULL,  
						[AUDITABLE]							= NULL, 
						[ADMITTED]							= CASE  subadmitted WHEN 'Yes' THEN 'Y' WHEN 'No' THEN 'N' ELSE 'Uncoded' END, 
						[EXEMPT]							= NULL,  
						[SUB_PROD_COMM_PCT]					= NULL
						
			FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid end
				
			WHERE pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
			
		

			-- occ
			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
				(
					   [PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
					[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
					[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
					[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
					[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001002' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '002' END, 
					[CoverageENDorsementNumber]			= '000', 
					[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001002OCC' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '002OCC' END,  -- AGL or OCC or PREM -- work here
					[CoverageCategory]					= 'INT', 
					[CoverageType]						= 'Occurrence',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
					[CoverageENDorsementStartDate]		= subeffdate, 
					[CoverageENDorsementENDDate]		= subexpdate, 
					[Kalido_TransactionDateTime]		= GETDATE(), 
					[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
					[PremiumRate]						= '.0000000', 
					[Premium]							= '0', 
					[PremiumUSD]						= '0', 
					[ExchangeRate]						= EXCHANGE_RATE, 
					[RatingBasisAmount]					= '0', 
					[LimitAmount]						= subindlimit,  -- if occ or agg THEN limit ELSE 0
					[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subindlimit ELSE CAST(CAST(subindlimit as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible1]						= subpartoflimit,  -- if occ or agg THEN PartOf ELSE subpremium
					[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(subpartoflimit as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible2]						= subattachpoint,  -- if occ or agg THEN Attachment ELSE 0
					[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subattachpoint ELSE CAST(CAST(subattachpoint as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
					[COV_FLG_2]							= NULL, 
					[COV_FLG_3]							= NULL, 
					[COV_NBR_1]							= NULL, 
					[COV_EXT_CD_1]						= 'Uncoded', 
					[COV_EXT_CD_2]						= 'Uncoded', 
					[COV_EXT_DT_1]						= '01/01/1900', 
					[COV_EXT_DT_2]						= '01/01/1900', 
					[COV_EXT_DT_3]						= '01/01/1900', 
					[COV_EXT_DT_4]						= '01/01/1900', 
					[COV_EXT_NBR_1]						= NULL, 
					[COV_EXT_NBR_2]						= NULL, 
					[COV_EXT_NBR_3]						= NULL, 
					[COV_EXT_NBR_4]						= NULL, 
					[COV_EXT_NBR_5]						= NULL, 
					[COV_EXT_NBR_6]						= NULL, 
					[COV_NARTVE]						= NULL, 
					[COV_EXT_REF_1]						= NULL, 
					[COV_EXT_REF_2]						= NULL, 	
					[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
					[COV_POLL_CD]						= NULL, 
					[COV_IND_CLASS]						= NULL, 
					[NJ_SURPLUS]						= NULL,  
					[AUDITABLE]							= NULL, 
					[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
					[EXEMPT]							= NULL,  
					[SUB_PROD_COMM_PCT]				    = NULL
					
			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
			
			WHERE pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
			
		
			-- agg

			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					   ([PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
					[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
					[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
					[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
					[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001003'
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '003' END, 
					[CoverageENDorsementNumber]			= '000', 
					[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001003AGL' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '003AGL' END,  -- AGL or OCC or PREM -- work here
					[CoverageCategory]					= 'INT', 
					[CoverageType]						= 'Aggregate Liability',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
					[CoverageENDorsementStartDate]		= subeffdate, 
					[CoverageENDorsementENDDate]		= subexpdate, 
					[Kalido_TransactionDateTime]		= GETDATE(), 
					[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
					[PremiumRate]						= '.0000000', 
					[Premium]							= '0', 
					[PremiumUSD]						= '0', 
					[ExchangeRate]						= EXCHANGE_RATE, 
					[RatingBasisAmount]					= '0', 
					[LimitAmount]						= subagglimit,  -- if occ or agg THEN limit ELSE 0
					[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subagglimit ELSE CAST(CAST(subagglimit as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible1]						= subpartoflimit,  -- if occ or agg THEN PartOf ELSE subpremium
					[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(subpartoflimit as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible2]						= subattachpoint,  -- if occ or agg THEN Attachment ELSE 0
					[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subattachpoint ELSE CAST(CAST(subattachpoint as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
					[COV_FLG_2]							= NULL, 
					[COV_FLG_3]							= NULL, 
					[COV_NBR_1]							= NULL, 
					[COV_EXT_CD_1]						= 'Uncoded', 
					[COV_EXT_CD_2]						= 'Uncoded', 
					[COV_EXT_DT_1]						= '01/01/1900', 
					[COV_EXT_DT_2]						= '01/01/1900', 
					[COV_EXT_DT_3]						= '01/01/1900', 
					[COV_EXT_DT_4]						= '01/01/1900', 
					[COV_EXT_NBR_1]						= NULL, 
					[COV_EXT_NBR_2]						= NULL, 
					[COV_EXT_NBR_3]						= NULL, 
					[COV_EXT_NBR_4]						= NULL, 
					[COV_EXT_NBR_5]						= NULL, 
					[COV_EXT_NBR_6]						= NULL, 
					[COV_NARTVE]						= NULL, 
					[COV_EXT_REF_1]						= NULL, 
					[COV_EXT_REF_2]						= NULL, 	
					[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
					[COV_POLL_CD]						= NULL, 
					[COV_IND_CLASS]						= NULL, 
					[NJ_SURPLUS]						= NULL,  
					[AUDITABLE]							= NULL, 
					[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
					[EXEMPT]							= NULL,  
					[SUB_PROD_COMM_PCT]					= NULL
			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
			
			WHERE pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
			

			-- New coverages added Sept 23. Gray Eastaugh

			-- Auto

			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					   ([PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
			[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
			[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
			[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
			[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001004' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '004' END, 
			[CoverageENDorsementNumber]			= '000', 
			[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001004AUTO' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '004AUTO' END,  -- AGL or OCC or PREM -- work here
			[CoverageCategory]					= 'INT', 
			[CoverageType]						= 'Auto',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
			[CoverageENDorsementStartDate]		= subeffdate, 
			[CoverageENDorsementENDDate]		= subexpdate, 
			[Kalido_TransactionDateTime]		= GETDATE(), 
			[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
			[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
			[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
			[PremiumRate]						= '.0000000', 
			[Premium]							= '0', 
			[PremiumUSD]						= '0', 
			[ExchangeRate]						= EXCHANGE_RATE, 
			[RatingBasisAmount]					= '0', 
			[LimitAmount]						= SUBAUTOPRIMARYLIMIT,  -- if occ or agg THEN limit ELSE 0
			[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBAUTOPRIMARYLIMIT ELSE CAST(CAST(SUBAUTOPRIMARYLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[Deductible1]						= SUBPARTOFLIMIT,  -- if occ or agg THEN PartOf ELSE subpremium
			[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(subpartoflimit as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[Deductible2]						= SUBAUTOATTACH,  -- if occ or agg THEN Attachment ELSE 0
			[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBAUTOATTACH ELSE CAST(CAST(SUBAUTOATTACH as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
			[COV_FLG_2]							= NULL, 
			[COV_FLG_3]							= NULL, 
			[COV_NBR_1]							= NULL, 
			[COV_EXT_CD_1]						= 'Uncoded', 
			[COV_EXT_CD_2]						= 'Uncoded', 
			[COV_EXT_DT_1]						= '01/01/1900', 
			[COV_EXT_DT_2]						= '01/01/1900', 
			[COV_EXT_DT_3]						= '01/01/1900', 
			[COV_EXT_DT_4]						= '01/01/1900', 
			[COV_EXT_NBR_1]						= NULL, 
			[COV_EXT_NBR_2]						= NULL, 
			[COV_EXT_NBR_3]						= NULL, 
			[COV_EXT_NBR_4]						= NULL, 
			[COV_EXT_NBR_5]						= NULL, 
			[COV_EXT_NBR_6]						= NULL, 
			[COV_NARTVE]						= NULL, 
			[COV_EXT_REF_1]						= NULL, 
			[COV_EXT_REF_2]						= NULL, 	
			[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
			[COV_POLL_CD]						= NULL, 
			[COV_IND_CLASS]						= NULL, 
			[NJ_SURPLUS]						= NULL,  
			[AUDITABLE]							= NULL, 
			[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
			[EXEMPT]							= NULL,  
			[SUB_PROD_COMM_PCT]					= NULL
			
			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
				
			WHERE 	pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
				AND (pol.SUBAUTOATTACH IS NOT NULL OR pol.SUBAUTOPRIMARYLIMIT IS NOT NULL)
				
			

			-- Prem/Ops

			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					   ([PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
			[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
			[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
			[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
			[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001005' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '005' END, 
			[CoverageENDorsementNumber]			= '000', 
			[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
													   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001005PREMOPS' 
												  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '005PREMOPS' END,  -- AGL or OCC or PREM -- work here
			[CoverageCategory]					= 'INT', 
			[CoverageType]						= 'Prem/Ops',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
			[CoverageENDorsementStartDate]		= subeffdate, 
			[CoverageENDorsementENDDate]		= subexpdate, 
			[Kalido_TransactionDateTime]		= GETDATE(), 
			[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
			[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
			[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
			[PremiumRate]						= '.0000000', 
			[Premium]							= '0', 
			[PremiumUSD]						= '0', 
			[ExchangeRate]						= EXCHANGE_RATE, 
			[RatingBasisAmount]					= '0', 
			[LimitAmount]						= SUBPREMOPSPRIMARYLIMIT,  -- if occ or agg THEN limit ELSE 0
			[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPREMOPSPRIMARYLIMIT ELSE CAST(CAST(SUBPREMOPSPRIMARYLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[Deductible1]						= SUBPARTOFLIMIT,  -- if occ or agg THEN PartOf ELSE subpremium
			[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(SUBPARTOFLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[Deductible2]						= SUBPREMOPSATTACH,  -- if occ or agg THEN Attachment ELSE 0
			[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPREMOPSATTACH ELSE CAST(CAST(SUBPREMOPSATTACH as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
			[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
			[COV_FLG_2]							= NULL, 
			[COV_FLG_3]							= NULL, 
			[COV_NBR_1]							= NULL, 
			[COV_EXT_CD_1]						= 'Uncoded', 
			[COV_EXT_CD_2]						= 'Uncoded', 
			[COV_EXT_DT_1]						= '01/01/1900', 
			[COV_EXT_DT_2]						= '01/01/1900', 
			[COV_EXT_DT_3]						= '01/01/1900', 
			[COV_EXT_DT_4]						= '01/01/1900', 
			[COV_EXT_NBR_1]						= NULL, 
			[COV_EXT_NBR_2]						= NULL, 
			[COV_EXT_NBR_3]						= NULL, 
			[COV_EXT_NBR_4]						= NULL, 
			[COV_EXT_NBR_5]						= NULL, 
			[COV_EXT_NBR_6]						= NULL, 
			[COV_NARTVE]						= NULL, 
			[COV_EXT_REF_1]						= NULL, 
			[COV_EXT_REF_2]						= NULL, 	
			[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
			[COV_POLL_CD]						= NULL, 
			[COV_IND_CLASS]						= NULL, 
			[NJ_SURPLUS]						= NULL,  
			[AUDITABLE]							= NULL, 
			[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
			[EXEMPT]							= NULL,  
			[SUB_PROD_COMM_PCT]					= NULL
			
			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
			
			WHERE 	pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
				AND (pol.SUBPREMOPSATTACH IS NOT NULL OR pol.SUBPREMOPSPRIMARYLIMIT IS NOT NULL)
			

			-- Products

			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					   ([PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
					[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
					[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
					[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
					[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001006' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '006' END, 
					[CoverageENDorsementNumber]			= '000', 
					[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
															   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001006PRODUCTS' 
														  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '006PRODUCTS' END,  -- AGL or OCC or PREM -- work here
					[CoverageCategory]					= 'INT', 
					[CoverageType]						= 'Products',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
					[CoverageENDorsementStartDate]		= subeffdate, 
					[CoverageENDorsementENDDate]		= subexpdate, 
					[Kalido_TransactionDateTime]		= GETDATE(), 
					[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
					[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
					[PremiumRate]						= '.0000000', 
					[Premium]							= '0', 
					[PremiumUSD]						= '0', 
					[ExchangeRate]						= EXCHANGE_RATE, 
					[RatingBasisAmount]					= '0', 
					[LimitAmount]						= SUBPRODUCTSPRIMARYLIMIT,  -- if occ or agg THEN limit ELSE 0
					[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPRODUCTSPRIMARYLIMIT ELSE CAST(CAST(SUBPRODUCTSPRIMARYLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible1]						= SUBPARTOFLIMIT,  -- if occ or agg THEN PartOf ELSE subpremium
					[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(SUBPARTOFLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[Deductible2]						= SUBPRODUCTSATTACH,  -- if occ or agg THEN Attachment ELSE 0
					[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPRODUCTSATTACH ELSE CAST(CAST(SUBPRODUCTSATTACH as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
					[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
					[COV_FLG_2]							= NULL, 
					[COV_FLG_3]							= NULL, 
					[COV_NBR_1]							= NULL, 
					[COV_EXT_CD_1]						= 'Uncoded', 
					[COV_EXT_CD_2]						= 'Uncoded', 
					[COV_EXT_DT_1]						= '01/01/1900', 
					[COV_EXT_DT_2]						= '01/01/1900', 
					[COV_EXT_DT_3]						= '01/01/1900', 
					[COV_EXT_DT_4]						= '01/01/1900', 
					[COV_EXT_NBR_1]						= NULL, 
					[COV_EXT_NBR_2]						= NULL, 
					[COV_EXT_NBR_3]						= NULL, 
					[COV_EXT_NBR_4]						= NULL, 
					[COV_EXT_NBR_5]						= NULL, 
					[COV_EXT_NBR_6]						= NULL, 
					[COV_NARTVE]						= NULL, 
					[COV_EXT_REF_1]						= NULL, 
					[COV_EXT_REF_2]						= NULL, 	
					[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
					[COV_POLL_CD]						= NULL, 
					[COV_IND_CLASS]						= NULL, 
					[NJ_SURPLUS]						= NULL,  
					[AUDITABLE]							= NULL, 
					[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
					[EXEMPT]							= NULL,  
					[SUB_PROD_COMM_PCT]					= NULL

			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
			
			WHERE (pol.SUBPRODUCTSATTACH IS NOT NULL OR pol.SUBPRODUCTSPRIMARYLIMIT IS NOT NULL)
				AND pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
				
			
			-- Pollution
			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
					   ([PolicyCode]
					, [SectionCode]
					, [SectionDetailCode]
					, [CoverageCode]
					, [CoverageENDorsementNumber]
					, [CoverageName]
					, [CoverageCategory]
					, [CoverageType]
					, [CoverageENDorsementStartDate]
					, [CoverageENDorsementENDDate]
					, [Kalido_TransactionDateTime]
					, [CoverageOrigCurrency]
					, [Deductible1Currency]
					, [Deductible2Currency]
					, [PremiumRate]
					, [Premium]
					, [PremiumUSD]
					, [ExchangeRate]
					, [RatingBasisAmount]
					, [LimitAmount]
					, [LimitAmountUSD]
					, [Deductible1]
					, [Deductible1USD]
					, [Deductible2]
					, [Deductible2USD]
					, [COV_FLG_1]
					, [COV_FLG_2]
					, [COV_FLG_3]
					, [COV_NBR_1]
					, [COV_EXT_CD_1]
					, [COV_EXT_CD_2]
					, [COV_EXT_DT_1]
					, [COV_EXT_DT_2]
					, [COV_EXT_DT_3]
					, [COV_EXT_DT_4]
					, [COV_EXT_NBR_1]
					, [COV_EXT_NBR_2]
					, [COV_EXT_NBR_3]
					, [COV_EXT_NBR_4]
					, [COV_EXT_NBR_5]
					, [COV_EXT_NBR_6]
					, [COV_NARTVE]
					, [COV_EXT_REF_1]
					, [COV_EXT_REF_2]
					, [COV_ProductCode]
					, [COV_POLL_CD]
					, [COV_IND_CLASS]
					, [NJ_SURPLUS]
					, [AUDITABLE]
					, [ADMITTED]
					, [EXEMPT]
					, [SUB_PROD_COMM_PCT])

			SELECT  
				[PolicyCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END, 
				[SectionCode]						= CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01', 
				[SectionDetailCode]					= CASE  WHEN  rl.policy_account_state IS NULL THEN 
														   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' 
													  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state END, 
				[CoverageCode]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
														   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001007' 
													  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '007' END, 
				[CoverageENDorsementNumber]			= '000', 
				[CoverageName]						= CASE  WHEN  rl.policy_account_state IS NULL THEN 
														   CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001007POLLUTE' 
													  ELSE CASE  WHEN  LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state + '007POLLUTE' END,  -- AGL or OCC or PREM -- work here
				[CoverageCategory]					= 'INT', 
				[CoverageType]						= 'Pollution',  -- work to be done here Aggregate Liability,  Occurrence,  Premium                                                      
				[CoverageENDorsementStartDate]		= subeffdate, 
				[CoverageENDorsementENDDate]		= subexpdate, 
				[Kalido_TransactionDateTime]		= GETDATE(), 
				[CoverageOrigCurrency]				= ORIGINAL_CURRENCY_CODE, 
				[Deductible1Currency]				= ORIGINAL_CURRENCY_CODE, 
				[Deductible2Currency]				= ORIGINAL_CURRENCY_CODE, 
				[PremiumRate]						= '.0000000', 
				[Premium]							= '0', 
				[PremiumUSD]						= '0', 
				[ExchangeRate]						= EXCHANGE_RATE, 
				[RatingBasisAmount]					= '0', 
				[LimitAmount]						= SUBPOLLUTIONPRIMARYLIMIT,  -- if occ or agg THEN limit ELSE 0
				[LimitAmountUSD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPOLLUTIONPRIMARYLIMIT ELSE CAST(CAST(SUBPOLLUTIONPRIMARYLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
				[Deductible1]						= SUBPARTOFLIMIT,  -- if occ or agg THEN PartOf ELSE subpremium
				[Deductible1USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN subpartoflimit ELSE CAST(CAST(SUBPARTOFLIMIT as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
				[Deductible2]						= SUBPOLLUTIONATTACH,  -- if occ or agg THEN Attachment ELSE 0
				[Deductible2USD]					= CASE  WHEN  EXCHANGE_RATE = '1' THEN SUBPOLLUTIONATTACH ELSE CAST(CAST(SUBPOLLUTIONATTACH as DECIMAL(38, 15))*CAST(EXCHANGE_RATE as DECIMAL(38, 15)) as DECIMAL(20, 2)) END, 
				[COV_FLG_1]							= CASE  WHEN  rl.policy_account_state IS NULL THEN ins.DomicileState ELSE rl.policy_account_state END, 
				[COV_FLG_2]							= NULL, 
				[COV_FLG_3]							= NULL, 
				[COV_NBR_1]							= NULL, 
				[COV_EXT_CD_1]						= 'Uncoded', 
				[COV_EXT_CD_2]						= 'Uncoded', 
				[COV_EXT_DT_1]						= '01/01/1900', 
				[COV_EXT_DT_2]						= '01/01/1900', 
				[COV_EXT_DT_3]						= '01/01/1900', 
				[COV_EXT_DT_4]						= '01/01/1900', 
				[COV_EXT_NBR_1]						= NULL, 
				[COV_EXT_NBR_2]						= NULL, 
				[COV_EXT_NBR_3]						= NULL, 
				[COV_EXT_NBR_4]						= NULL, 
				[COV_EXT_NBR_5]						= NULL, 
				[COV_EXT_NBR_6]						= NULL, 
				[COV_NARTVE]						= NULL, 
				[COV_EXT_REF_1]						= NULL, 
				[COV_EXT_REF_2]						= NULL, 	
				[COV_ProductCode]					= UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, ' ', ''), '/', ''), '-', ''), '&', ''), 25)), 
				[COV_POLL_CD]						= NULL, 
				[COV_IND_CLASS]						= NULL, 
				[NJ_SURPLUS]						= NULL,  
				[AUDITABLE]							= NULL, 
				[ADMITTED]							= CASE  subadmitted WHEN  'Yes' THEN 'Y' WHEN  'No' THEN 'N' ELSE 'Uncoded' END, 
				[EXEMPT]							= NULL,  
				[SUB_PROD_COMM_PCT]					= NULL
			
			FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins on 'DRA' + pol.subaccid = ins.companycode
				LEFT OUTER JOIN src_drw_db.dbo.DRW_RISK_LOC_STATE rl on rl.policy_subid = CASE  WHEN  LEN(pol.subid) < 6 THEN REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid ELSE pol.subid END
			
			WHERE 	pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
				AND (pol.SUBPOLLUTIONPRIMARYLIMIT IS NOT NULL OR pol.SUBPOLLUTIONATTACH IS NOT NULL)
					
				


			--STG_CBE_Coverage_DRW

				DELETE FROM EDW_STAGING.dbo.STG_CBE_Coverage_DRW WHERE PolicyCode LIKE 'CLM%';
				
				DELETE FROM    EDW_STAGING.dbo.STG_CBE_Coverage_DRW									   
				WHERE 
					PolicyCode IN (SELECT  DISTINCT CASE    WHEN  LEN(subid) < 6 THEN  REPLICATE('0', 6 - LEN(subid)) + subid ELSE  subid END AS subid FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta);

				INSERT INTO EDW_STAGING.dbo.STG_CBE_Coverage_DRW
					(
					   PolicyCode
					   ,SectionCode
					   ,SectionDetailCode
					   ,CoverageCode
					   ,CoverageEndorsementNumber
					   ,CoverageName
					   ,CoverageCategory
					   ,CoverageType
					   ,CoverageEndorsementStartDate
					   ,CoverageEndorsementEndDate
					   ,Kalido_TransactionDateTime
					   ,CoverageOrigCurrency
					   ,Deductible1Currency
					   ,Deductible2Currency
					   ,PremiumRate
					   ,Premium
					   ,PremiumUSD
					   ,ExchangeRate
					   ,RatingBasisAmount
					   ,LimitAmount
					   ,LimitAmountUSD
					   ,Deductible1
					   ,Deductible1USD
					   ,Deductible2
					   ,Deductible2USD
					   ,COV_FLG_1
					   ,COV_FLG_2
					   ,COV_FLG_3
					   ,COV_NBR_1
					   ,COV_EXT_CD_1
					   ,COV_EXT_CD_2
					   ,COV_EXT_DT_1
					   ,COV_EXT_DT_2
					   ,COV_EXT_DT_3
					   ,COV_EXT_DT_4
					   ,COV_EXT_NBR_1
					   ,COV_EXT_NBR_2
					   ,COV_EXT_NBR_3
					   ,COV_EXT_NBR_4
					   ,COV_EXT_NBR_5
					   ,COV_EXT_NBR_6
					   ,COV_NARTVE
					   ,COV_EXT_REF_1
					   ,COV_EXT_REF_2
					   ,COV_ProductCode
					   ,COV_POLL_CD
					   ,COV_IND_CLASS
					   ,NJ_SURPLUS
					   ,AUDITABLE
					   ,ADMITTED
					   ,EXEMPT
					   ,SUB_PROD_COMM_PCT
					   ,join_PolicyCode
				)
				SELECT 
						cov.PolicyCode,
						cov.SectionCode,
						cov.SectionDetailCode,
						cov.CoverageCode,
						cov.CoverageEndorsementNumber,
						cov.CoverageName,
						cov.CoverageCategory,
						cov.CoverageType,
						cov.CoverageEndorsementStartDate,
						cov.CoverageEndorsementEndDate,
						cov.Kalido_TransactionDateTime,
						cov.CoverageOrigCurrency,
						cov.Deductible1Currency,
						cov.Deductible2Currency,
						cov.PremiumRate,
						cov.Premium,
						cov.PremiumUSD,
						cov.ExchangeRate,
						cov.RatingBasisAmount,
						cov.LimitAmount,
						cov.LimitAmountUSD,
						cov.Deductible1,
						cov.Deductible1USD,
						cov.Deductible2,
						cov.Deductible2USD,
						cov.COV_FLG_1,
						cov.COV_FLG_2,
						cov.COV_FLG_3,
						cov.COV_NBR_1,
						cov.COV_EXT_CD_1,
						cov.COV_EXT_CD_2,
						cov.COV_EXT_DT_1,
						cov.COV_EXT_DT_2,
						cov.COV_EXT_DT_3,
						cov.COV_EXT_DT_4,
						cov.COV_EXT_NBR_1,
						cov.COV_EXT_NBR_2,
						cov.COV_EXT_NBR_3,
						cov.COV_EXT_NBR_4,
						cov.COV_EXT_NBR_5,
						cov.COV_EXT_NBR_6,
						cov.COV_NARTVE,
						cov.COV_EXT_REF_1,
						cov.COV_EXT_REF_2,
						cov.COV_ProductCode,
						cov.COV_POLL_CD,
						cov.COV_IND_CLASS,
						cov.NJ_SURPLUS,
						cov.AUDITABLE,
						cov.ADMITTED,
						cov.EXEMPT,
						cov.SUB_PROD_COMM_PCT,
						'D' + cov.PolicyCode
						
			FROM EDW_Staging.dbo.MAP_DRW_COVERAGE cov
			INNER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol
				ON cov.policycode = pol.policycode 
			
			WHERE 
			cov.PolicyCode IN (SELECT  DISTINCT CASE    WHEN  LEN(subid) < 6 THEN  REPLICATE('0', 6 - LEN(subid)) + subid ELSE  subid END AS subid FROM   SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta);




		--ALTER INDEX ALL ON EDW_Staging.dbo.Stg_cbe_coverage_drw
		--REBUILD WITH (FILLFACTOR = 80,  SORT_IN_TEMPDB = ON,  maxdop = 8,  ONLINE = OFF)

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_END_datetime = CURRENT_TIMESTAMP
        SELECT   @vn_max_event_id = ISNULL(@vn_last_processed_event_id, 
                                         @vn_max_event_id)
                                         
		SELECT  @vdt_data_datetime = (SELECT  sql_date FROM   etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name, 
           @pn_rows_processed = @vn_rows_processed, 
           @pdt_data_datetime = @vdt_data_datetime, 
           @pdt_process_start_datetime = @vdt_process_start_datetime, 
           @pdt_process_END_datetime = @vdt_process_END_datetime, 
           @pn_error_number = @vn_error,  @ps_comment = NULL, 
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_END_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name, 
            @pn_rows_processed = @vn_rows_processed, 
            @pdt_process_start_datetime = @vdt_process_start_datetime, 
            @pdt_data_datetime = @vdt_data_datetime, 
            @pdt_process_END_datetime = @vdt_process_END_datetime, 
            @pn_error_number = @vn_error,  @ps_comment = @vs_user_message, 
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name, 
            @object_name = @vs_object_name,  @user_message = @vs_user_message, 
            @status = 0,  @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message,  @vn_error_severity,  @vn_error_state )

    END CATCH	

