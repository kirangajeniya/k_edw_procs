-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_TDS_Claims



CREATE PROCEDURE [Websure].[usp_load_TDS_Claims]
AS
/*****************************************************************************************************************************************************

**		Name:	Websure.usp_load_TDS_Claims
**
**		Date:	    Author:				Description:
**		----------	-----------------	---------------------------------------
**		11Oct2017	Carlos Goncalves	Initial version.
**		17Apr2018	Paul Cusack			Changed the script to populate TABLE [EDW_Staging].[Websure].[TDS_Claims]
**										to include the columns [REINSDESIGNATIONCODE1] & [REINSDESIGNATIONCODE2].
**										As per AccuRev request no. 4620
**		2021-01-25  Colin Daley			WEB-324: adding partition date logic so current period is staged, instead of all data
**										Changing delete from staging table to truncate
**		2021-03-25  Colin Daley			SD-147435: Commenting out filter on @vdt_partition_date as it is causing variance issues after quarter end
**		2021-03-28  Colin Daley			SD-147683: if the partition date is > current date we override to use the start of the current month
**		2021-04-12  Colin Daley			SD-148313: removing @vdt_partition_date filter completely as it is causing variance issues
**		2021-05-12  Colin Daley         	SD-152791: Changing Payee flag definition to use Payee input during claim settlement process
**		2021-08-10  Colin Daley			ECU-51: adding explicit field types / lengths
**		2021-09-15  Tom Pickrell		create index on temp table #PoliciesAndSectionCodes for update optimzation for rd1 code
**      06/15/2022	MAS					PAYMENTMETHOD,	PAYMENTDELIVERYTYPE for Genius and Websure
**		2023-08-22  Robert Mc Gonigle   SD-251075 Fix for missing claim handler.
**      2024-02-01  Brent Dej           SD-270955 Include new Scheme 692 (GM Commericial UKC)
**		2024-02-14  Sonal Pathak		SD-174086 Add SettlementType to staging table
**      2024-11-26  Robert McGonigle    SD-314433 Change fx rate JOIN to use ISO Code.
**      2025-11-06  Seva Posviatenko    DENG-276 Adding TransRef field to STAT_HDR_SQ.
******************************************************************************************************************************************************/

    SET NOCOUNT ON;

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
        SET ANSI_WARNINGS OFF;

	   /*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Websure';

		/*delete table before load*/
        TRUNCATE TABLE websure.TDS_Claims;

		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10);
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

		

		/*Data set for payments and reserves*/
		INSERT INTO websure.TDS_Claims
				(
				CLM_CD
				,SEC_CD
				,CLM_TRN_HDR_CD
				,CLM_TRN_AMT_CD
				,DIRECT_PLCY_CD
				,DIRECT_SECT_CD
				,DIRECT_SECT_DTL_CD
				,DIRECT_COV_CD
				,DIRECT_MSTR_PLCY_CD
				,DIRECT_MSTR_PLCY_SD_CD
				,RI_PLCY_CD
				,RI_SECT_CD
				,RI_ATTCH_SQ
				,ORIG_CURR
				,OUTSNG_PAYMNT
				,OUTSNG_TYP
				,FGU_AMT
				,CLM_MVMT_TYP2
				,STAT_HDR_SQ
				,STAT_SEC_SQ
				,PAYMNT_DT
				,ENTRY_DT
				,CLM_DT_PIAD_FROM
				,CLM_DT_PAID_TO
				,RPTNG_DT
				,POSTNG_DT
				,TRANS_DT
				,TRANS_AMT
				,MVMT_AMT
				,TRANS_AMT_USD
				,MVMT_AMT_USD
				,AUTH_STS
				,OS_STS
				,PAYEE_CD
				,CLM_USR_CD
				,AMT_RETAINED_FLAG
				,Genius_TRANS_DT
				,CLM_PMT_AUTH
				,CLM_PMT_AUTH_DATE
				,CLM_PMT_AUTH_TIME
				,CLM_TXN_ASLOB
				,ClaimTransactionFXRate
				,ICP
				,ICPFlag
				,policycode
				,loaded_by_sub_query
				,clm100_class
				,riskgp
				,transaction_date
				,hash_byte_audit_number
				,audit_number
				,reporting_currency_code_1
				,reporting_currency_code_2
				,reporting_currency_rate_1
				,reporting_currency_rate_2
				,override_currency_flag
				,source_key
				,settlement_currency_code
				,PostingDate
				,PAYMENTMETHOD
				,PAYMENTDELIVERYTYPE
				,SettlementType
				)
    		SELECT
				 ClmTran.ClaimCode AS CLM_CD
				--,CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) AS SEC_CD

				,CAST(CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR(20))), '99999') AS VARCHAR(50)) AS SEC_CD

				,CAST(CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL(CAST(ClmTran.SettlementID AS VARCHAR(20)), 'Uncoded') AS VARCHAR(200)) AS CLM_TRN_HDR_CD
				,'1' AS CLM_TRN_AMT_CD
				--,ClmTran.PolicyCode AS DIRECT_PLCY_CD
				--,(LTRIM(RTRIM((CAST(ISNULL((NULLIF(Clm.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ClmTran.PolicyCode AS  VARCHAR(10)))))) AS DIRECT_PLCY_CD

			 --we put section detail in as the mstr policy code for claims... strange but true
              ,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(10)))
               + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '0')
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999') AS VARCHAR(40))  AS DIRECT_PLCY_CD

              ,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS  VARCHAR(10)))
                + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '00') AS VARCHAR(40)) AS DIRECT_SECT_CD
              ,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS  VARCHAR(10)))
               + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '0')
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999') AS VARCHAR(200)) AS DIRECT_SECT_DTL_CD

--				,CAST(ClmTran.PolicyCode AS VARCHAR(200)) + '_' + '00000' AS DIRECT_SECT_CD  -- this needs to match policy section code
--				,CAST(ClmTran.PolicyCode AS VARCHAR(200)) + '_' + '00000' + '_' + '00000'  AS DIRECT_SECT_DTL_CD  -- this needs to match policy section detail code
				,'-9999' AS DIRECT_COV_CD
				,NULL AS DIRECT_MSTR_PLCY_CD
				,NULL AS DIRECT_MSTR_PLCY_SD_CD
				,'-9999' AS RI_PLCY_CD
				,'-9999' AS RI_SECT_CD
				,'-9999' AS RI_ATTCH_SQ
				,ClmTran.OriginalCurrency AS ORIG_CURR
				,1 AS OUTSNG_PAYMNT
        ,'-9999' AS OUTSNG_TYP
				,'-9999' AS FGU_AMT
				,ISNULL(cmt.EDWMovementTypeCode, '-9999') AS CLM_MVMT_TYP2
					,CAST(ClmTran.TransRef AS VARCHAR(200)) AS STAT_HDR_SQ
					,1 AS STAT_SEC_SQ
					,mov_d.kalido_join_date  AS PAYMNT_DT
					--,ent_d.kalido_join_date  AS ENTRY_DT--of the claim
					,mov_ap.kalido_join_date  AS ENTRY_DT--of the claim
					,mov_d.kalido_join_date  AS CLM_DT_PAID_FROM--loss fate of claim
					,mov_d.kalido_join_date  AS CLM_DT_PAID_TO--loss fate of claim
					,mov_ap.kalido_join_date  AS RPTNG_DT --accounting period date using settlement date
					,ent_d.kalido_join_date  AS POSTNG_DT --settlement date
					,CONVERT(VARCHAR(10), movementdate.new_transaction_date, 101) AS TRANS_DT --accounting period date using settlement date
					,ClmTran.AmountOCY AS TRANS_AMT
					,0 AS MVMT_AMT
					,ClmTran.AmountOCY * x.ExchangeRate AS TRANS_AMT_USD
					,0 AS MVMT_AMT_USD
					,1 AS AUTH_STS
					,'-9999' AS OS_STS
				    ,CASE WHEN NULLIF(nlt.AccountCode,'') IS NULL THEN '-9999'
						  ELSE 'WEB' + TRIM(nlt.AccountCode)
					 END AS PAYEE_CD
				    ,CAST(LTRIM(RTRIM(COALESCE(usr.UserName, NULLIF(ClmTran.HandlerCode, ''), '-9999'))) AS VARCHAR(20)) AS CLM_USR_CD --handler
					,0 AS AMT_RETAINED_FLAG
					,CAST(LEFT(mov_ap.kalido_join_date,7) AS VARCHAR(40)) AS Genius_TRANS_DT --set date
					,CAST(LTRIM(RTRIM(COALESCE(pusr.UserName, NULLIF(ClmTran.UserID, ''), '-9999'))) AS VARCHAR(50)) AS CLM_PMT_AUTH --claim auth by
					,'01/01/1900' AS CLM_PMT_AUTH_DATE
					,'00:00:00' AS CLM_PMT_AUTH_TIME
					,0 AS CLM_TXN_ASLOB
					,x.ExchangeRate AS ClaimTransactionFXRate
					,0.85 AS ICP
					,'Gross' AS ICPFlag
					--,ClmTran.PolicyCode AS policycode
					,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(10))) AS VARCHAR(30)) AS PolicyCode
					,1 AS loaded_by_sub_query
					,Null AS clm100_class
					,Null AS riskgp
					,mov_d.sql_date AS transaction_date
					,Null AS hash_byte_audit_number
					,Null AS audit_number
					,'GBP' AS reporting_currency_code_1
					,Null AS reporting_currency_code_2
					--,CASE WHEN ClmTran.OriginalCurrency = 'GBP' THEN 1 ELSE ClmTran.OriginalCurrency END AS reporting_currency_rate_1
					,1 AS reporting_currency_rate_1
					,Null AS reporting_currency_rate_2
					,Null AS override_currency_flag
					,@source_key AS source_key
					,ClmTran.SettlementCurrency AS settlement_currency_code
					,pd.new_transaction_date AS PostingDate
					,CAST(ISNULL(pmt.Name, '') AS VARCHAR(25))  AS PAYMENTMETHOD
					,CAST(ISNULL(pmt.Name, '') AS VARCHAR(30)) AS PAYMENTDELIVERYTYPE
					,ClmTran.SettlementType
FROM AW_STG.websure.tblClaim Clm
					JOIN AW_STG.websure.qryEDW_ClaimTransactions ClmTran
           ON Clm.ClaimID = ClmTran.ClaimCode
           AND Clm.LossDate BETWEEN Clm.CoverFrom AND Clm.CoverTo  -- new
           AND Clm.CoverFrom >= '2017-12-16'
           LEFT JOIN AW_STG.websure.qryEDW_Policy pol
           ON pol.PolicyCode = ClmTran.PolicyCode
            LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
            --ON qItem.InsuredID = ClmTran.InsuredID
			ON qItem.InsuredID = CASE WHEN ClmTran.ClaimCode IN (1313423, 1313513, 1313563) AND ClmTran.InsuredID IS NULL THEN 11183133 ELSE ClmTran.InsuredID END
			OUTER APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(@vdt_process_start_datetime AS DATE)) AS DATETIME),CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME)) movementdate
							OUTER APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME),CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME)) pd
							LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
							LEFT OUTER JOIN ETL.dbo.day mov_d ON ClmTran.SettlementDate = mov_d.sql_date
							LEFT OUTER JOIN ETL.dbo.day ent_d ON ClmTran.SettlementDate = ent_d.sql_date
							LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES  AS x  ON ClmTran.OriginalCurrency COLLATE DATABASE_DEFAULT = x.ISOCode COLLATE DATABASE_DEFAULT
																									  AND x.JoinMonth = (CASE WHEN mov_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE mov_ap.accounting_period_code END )
      LEFT JOIN [DM_DataStandard].[websure].[ClaimMovementType] cmt
      ON ClmTran.SettlementType = cmt.WebsureMovementTypeCode

      LEFT JOIN AW_STG.websure.qryEDW_Users usr
      ON ClmTran.HandlerCode = usr.UserName

      LEFT JOIN AW_STG.websure.qryEDW_Users pusr
      ON ClmTran.UserID = pusr.UserName

	  	 -- Payee Mapping
	  LEFT JOIN aw_stg.websure.qryEDW_NLTransactions nlt ON nlt.ClaimCode = ClmTran.ClaimCode AND convert(varchar(10),nlt.PaymentRef) = convert(varchar(10),ClmTran.TransRef) AND nlt.AccountCode NOT IN ('AW','UWACC1') 
	--Get Payment info
	  LEFT JOIN AW_STG.websure.tblClaimSettlement tcs
          ON ClmTran.ClaimCode = tcs.ClaimID
          AND ClmTran.TransRef = tcs.TransRef
		LEFT JOIN aw_stg.websure.qryEDW_Lookup pmt
          ON tcs.PayMethod = pmt.Code
          AND pmt.ListID = 'PayMClmSet'	
		
	WHERE	pol.schemecode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
      AND ClmTran.TransRef IS NOT NULL
      AND pol.CoverFrom >= '2017-12-16'
      AND ClmTran.AmountOCY != 0

      UNION ALL

    		SELECT
				 ClmTran.ClaimCode AS CLM_CD
				--,CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) AS SEC_CD

        ,CAST(CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999') AS VARCHAR(50)) AS SEC_CD
				,CAST(CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL(CAST(ClmTran.SettlementID AS VARCHAR(20)), 'Uncoded') AS VARCHAR(200)) AS CLM_TRN_HDR_CD
				,'1' AS CLM_TRN_AMT_CD
				--,ClmTran.PolicyCode AS DIRECT_PLCY_CD
				--,(LTRIM(RTRIM((CAST(ISNULL((NULLIF(Clm.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ClmTran.PolicyCode AS  VARCHAR(10)))))) AS DIRECT_PLCY_CD
			--we put section detail in as the mstr policy code for claims... strange but true
              ,CAST ((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(10)))
               + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '0')
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999') AS VARCHAR(40)) AS DIRECT_PLCY_CD

              ,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(10)))
                + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '00') AS VARCHAR(40)) AS DIRECT_SECT_CD
              ,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(10)))
               + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '0')
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999') AS VARCHAR(200)) AS DIRECT_SECT_DTL_CD

--				,CAST(ClmTran.PolicyCode AS VARCHAR(200)) + '_' + '00000' AS DIRECT_SECT_CD  -- this needs to match policy section code
--				,CAST(ClmTran.PolicyCode AS VARCHAR(200)) + '_' + '00000' + '_' + '00000'  AS DIRECT_SECT_DTL_CD  -- this needs to match policy section detail code
				,'-9999' AS DIRECT_COV_CD
				,NULL AS DIRECT_MSTR_PLCY_CD
				,NULL AS DIRECT_MSTR_PLCY_SD_CD
				,'-9999' AS RI_PLCY_CD
				,'-9999' AS RI_SECT_CD
				,'-9999' AS RI_ATTCH_SQ
				,ClmTran.OriginalCurrency AS ORIG_CURR
				,0 AS OUTSNG_PAYMNT
        ,1 AS OUTSNG_TYP
				,'-9999' AS FGU_AMT
				,ISNULL(cmt.EDWMovementTypeCode, '-9999') AS CLM_MVMT_TYP2
					,CAST(ClmTran.TransRef AS VARCHAR(200)) AS STAT_HDR_SQ
					,1 AS STAT_SEC_SQ
					,mov_d.kalido_join_date  AS PAYMNT_DT
					--,ent_d.kalido_join_date  AS ENTRY_DT--of the claim
					,mov_ap.kalido_join_date  AS ENTRY_DT--of the claim
					,mov_d.kalido_join_date  AS CLM_DT_PAID_FROM--loss fate of claim
					,mov_d.kalido_join_date  AS CLM_DT_PAID_TO--loss fate of claim
					,mov_ap.kalido_join_date  AS RPTNG_DT --accounting period date using settlement date
					,ent_d.kalido_join_date  AS POSTNG_DT --settlement date
					,CONVERT(VARCHAR(10), movementdate.new_transaction_date, 101) AS TRANS_DT --accounting period date using settlement date
					,0 AS TRANS_AMT
					,ClmTran.ReserveChangeOCY AS MVMT_AMT
					,0 AS TRANS_AMT_USD
					,ClmTran.ReserveChangeOCY * x.ExchangeRate AS MVMT_AMT_USD
					,1 AS AUTH_STS
					,'-9999' AS OS_STS
					,'-9999' AS PAYEE_CD
					,CAST(LTRIM(RTRIM(COALESCE(usr.UserName, NULLIF(ClmTran.HandlerCode, ''), '-9999'))) AS VARCHAR(20)) AS CLM_USR_CD --handler
					,0 AS AMT_RETAINED_FLAG
					,CAST(LEFT(mov_ap.kalido_join_date,7) AS VARCHAR(40))  AS Genius_TRANS_DT --set date
					,CAST(LTRIM(RTRIM(COALESCE(pusr.UserName, NULLIF(ClmTran.UserID, ''), '-9999'))) AS VARCHAR(50))  AS CLM_PMT_AUTH --claim auth by
					,'01/01/1900' AS CLM_PMT_AUTH_DATE
					,'00:00:00' AS CLM_PMT_AUTH_TIME
					,0 AS CLM_TXN_ASLOB
					,x.ExchangeRate AS ClaimTransactionFXRate
					,0.85 AS ICP
					,'Gross' AS ICPFlag
					--,ClmTran.PolicyCode AS policycode
					,CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(Clm.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(ClmTran.PolicyCode AS VARCHAR(30))) AS VARCHAR(20))  AS PolicyCode
					,1 AS loaded_by_sub_query
					,Null AS clm100_class
					,Null AS riskgp
					,mov_d.sql_date AS transaction_date
					,Null AS hash_byte_audit_number
					,Null AS audit_number
					,'GBP' AS reporting_currency_code_1
					,Null AS reporting_currency_code_2
					--,CASE WHEN ClmTran.OriginalCurrency = 'GBP' THEN 1 ELSE ClmTran.OriginalCurrency END AS reporting_currency_rate_1
					,1 AS reporting_currency_rate_1
					,Null AS reporting_currency_rate_2
					,Null AS override_currency_flag
					,@source_key AS source_key
					,ClmTran.SettlementCurrency AS settlement_currency_code
					,pd.new_transaction_date AS PostingDate
					,CAST( '' AS VARCHAR(25))  AS PAYMENTMETHOD
					,CAST( '' AS VARCHAR(30)) AS PAYMENTDELIVERYTYPE
					,ClmTran.SettlementType
FROM AW_STG.websure.tblClaim Clm
					JOIN AW_STG.websure.qryEDW_ClaimTransactions ClmTran
           ON Clm.ClaimID = ClmTran.ClaimCode
           AND Clm.LossDate BETWEEN Clm.CoverFrom AND Clm.CoverTo  -- new
           AND Clm.CoverFrom >= '2017-12-16'
           LEFT JOIN AW_STG.websure.qryEDW_Policy pol
           ON pol.PolicyCode = ClmTran.PolicyCode
            LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
			ON qItem.InsuredID = CASE WHEN ClmTran.ClaimCode IN (1313423, 1313513, 1313563) AND ClmTran.InsuredID IS NULL THEN 11183133 ELSE ClmTran.InsuredID END
--            ON qItem.InsuredID = ClmTran.InsuredID

			OUTER APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(@vdt_process_start_datetime AS DATE)) AS DATETIME),CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME)) movementdate
							OUTER APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME),CAST((CAST(ClmTran.SettlementDate AS DATE)) AS DATETIME)) pd
							LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
							LEFT OUTER JOIN ETL.dbo.day mov_d ON ClmTran.SettlementDate = mov_d.sql_date
							LEFT OUTER JOIN ETL.dbo.day ent_d ON ClmTran.SettlementDate = ent_d.sql_date
							LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES  AS x  ON ClmTran.OriginalCurrency COLLATE DATABASE_DEFAULT = x.ISOCode COLLATE DATABASE_DEFAULT
																									  AND x.JoinMonth = (CASE WHEN mov_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE mov_ap.accounting_period_code END )
      LEFT JOIN [DM_DataStandard].[websure].[ClaimMovementType] cmt
      ON ClmTran.SettlementType = cmt.WebsureMovementTypeCode

      LEFT JOIN AW_STG.websure.qryEDW_Users usr
      ON ClmTran.HandlerCode = usr.UserName

      LEFT JOIN AW_STG.websure.qryEDW_Users pusr
      ON ClmTran.UserID = pusr.UserName

			WHERE	pol.schemecode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
      AND ClmTran.TransRef IS NOT NULL
      AND pol.CoverFrom >= '2017-12-16'
      AND ClmTran.ReserveChangeOCY != 0

	  	--assign InsuredIds to records we don't have any for.

		UPDATE EDW_Staging.Websure.TDS_Claims
		SET SEC_CD = REPLACE(SEC_CD, '-9999', '11183133'), CLM_TRN_HDR_CD = REPLACE(CLM_TRN_HDR_CD, '-9999', '11183133')
		WHERE SEC_CD IN ('1313423_-9999')

		UPDATE EDW_Staging.Websure.TDS_Claims
		SET SEC_CD = REPLACE(SEC_CD, '-9999', '11183133'), CLM_TRN_HDR_CD = REPLACE(CLM_TRN_HDR_CD, '-9999', '11183133')
		WHERE SEC_CD IN ('1313513_-9999')

		UPDATE EDW_Staging.Websure.TDS_Claims
		SET SEC_CD = REPLACE(SEC_CD, '-9999', '11183133'), CLM_TRN_HDR_CD = REPLACE(CLM_TRN_HDR_CD, '-9999', '11183133')
		WHERE SEC_CD IN ('1313563_-9999')

		--	Start of New code to include the columns [REINSDESIGNATIONCODE1] & [REINSDESIGNATIONCODE2].
		--										As per AccuRev request no. 4620

		--
		--  START CODE BLOCK TO GET RD CODES
		--

		--First populate a temporary table with our policies and section codes
		IF EXISTS ( SELECT  *
		FROM    tempdb.dbo.sysobjects
		WHERE   id = OBJECT_ID('tempdb.dbo.#PoliciesAndSectionCodes') )
		DROP TABLE #PoliciesAndSectionCodes;

		SELECT DISTINCT CAST((LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))) AS VARCHAR(50))  AS PolicyCode
		, CAST(SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) AS VARCHAR(10))  AS SectionCode
		, CAST(NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE1
		, CAST(NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE2
		INTO #PoliciesAndSectionCodes
		FROM aw_stg.websure.qryEDW_Policy wpolicy
		JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
		ON qItem.PolicyCode = wpolicy.PolicyCode
		WHERE 1 = 1
		AND wpolicy.SchemeCode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
		AND wpolicy.CoverFrom  >= '2017-12-16'
		AND qItem.PremiumID IS NOT NULL

		--
		-- Reinsurance Designation Code
		--

		UPDATE wpolicy
			SET REINSDESIGNATIONCODE1 = CASE
				WHEN SectionCode = 'BD' THEN ext.ExtraInfo45  -- 'Book Debts' AKA Bad Debts
				WHEN SectionCode = 'BI' THEN ext.ExtraInfo45  -- 'BI Perils' - Business Interruption
				WHEN SectionCode = 'CLE' THEN ext.ExtraInfo45 -- 'CLE' - Commercial Legal Expenses
				WHEN SectionCode = 'CLL' THEN ext.ExtraInfo39  -- 'D && O' - Corporate Legal Liability
				WHEN SectionCode = 'CP' THEN ext.ExtraInfo46  -- 'CAR' - Contract Plant
				WHEN SectionCode = 'CW' THEN ext.ExtraInfo45  -- 'CAR' - Contract Works
				WHEN SectionCode = 'CY' THEN ext.ExtraInfo45  -- Cyber
				WHEN SectionCode = 'DO' THEN ext.ExtraInfo37  -- 'D && O' - Directors and Officers
				WHEN SectionCode = 'EL' THEN ext.ExtraInfo45  -- 'Liability' - Employers Liability
				WHEN SectionCode = 'EPL' THEN ext.ExtraInfo38  -- 'D && O' - Employment Practices Liability Section
				WHEN SectionCode = 'GIT' THEN ext.ExtraInfo45  -- Goods In Transit
				WHEN SectionCode = 'HE' THEN ext.ExtraInfo45  -- Healthcare
				WHEN SectionCode = 'MB' THEN ext.ExtraInfo45  -- Machinery Breakdown/Engineering
				WHEN SectionCode = 'MY' THEN ext.ExtraInfo45  -- Money
				WHEN SectionCode = 'PA' THEN ext.ExtraInfo48  -- 'Liability' - Personal Accident
				WHEN SectionCode = 'PD' THEN ext.ExtraInfo45  -- 'PD Perils' - Property Damage
				WHEN SectionCode = 'PI' THEN ext.ExtraInfo45  -- 'PI Q' - Professional Indemnity
				WHEN SectionCode = 'PL' THEN ext.ExtraInfo46  -- 'Liability' - Public Liability
				WHEN SectionCode = 'PR' THEN ext.ExtraInfo47  -- 'Liability' - Products Liability
				WHEN SectionCode = 'SIAR' THEN ext.ExtraInfo46  -- 'PD Perils' - Specified Items All Risks
				WHEN SectionCode = 'TR' THEN ext.ExtraInfo45  -- 'TER' - Terrorism
				WHEN SectionCode = 'ZZ' THEN ext.ExtraInfo45  -- Policy Adjustments
				ELSE ext.ExtraInfo45
			END --AS REINSDESIGNATIONCODE1
		FROM #PoliciesAndSectionCodes wpolicy
		LEFT JOIN [AW_STG].[websure].[tblExtraInfo] ext   -- we have no ZZ section code in tblExtraInfo
    ON ext.RecordID = SUBSTRING(wpolicy.PolicyCode, ((CHARINDEX('/', wpolicy.PolicyCode)) + 1), 8)
		AND CASE
				WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PA' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
				WHEN wpolicy.SectionCode = 'CLL' THEN 'DO'
				WHEN wpolicy.SectionCode = 'EPL' THEN 'DO'
			ELSE wpolicy.SectionCode END = ext.TabName
		WHERE 1 = 1

		CREATE NONCLUSTERED INDEX idx_tmp_PoliciesAndSectionCodes
		ON #PoliciesAndSectionCodes ([PolicyCode],[SectionCode])
		INCLUDE ([REINSDESIGNATIONCODE1])

		UPDATE sd
		SET REINSDESIGNATIONCODE1 = lim.REINSDESIGNATIONCODE1
		FROM [EDW_Staging].[Websure].[TDS_Claims] sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.policycode = lim.PolicyCode
		--AND sd.SectionCode = (lim.PolicyCode + '_' + lim.SectionCode)
		AND SUBSTRING([DIRECT_SECT_DTL_CD], (CHARINDEX('_', [DIRECT_SECT_DTL_CD]) + 1), 2 ) = lim.SectionCode
		WHERE sd.REINSDESIGNATIONCODE1 IS NULL
		AND lim.REINSDESIGNATIONCODE1 IS NOT NULL

		UPDATE EDW_Staging.Websure.TDS_Claims
		SET REINSDESIGNATIONCODE1 = CASE
                                  WHEN REINSDESIGNATIONCODE1 IS NULL THEN 'RD101'
                                  --WHEN REINSDESIGNATIONCODE1 LIKE 'RD%' THEN REINSDESIGNATIONCODE1
                                  WHEN REINSDESIGNATIONCODE1 = 'coveredbytreaty' THEN 'RD101'
                                  WHEN REINSDESIGNATIONCODE1 = 'Nett' THEN 'RD104'
                                  ELSE 'RD101'
                                END

		--	End of New code to include the columns [REINSDESIGNATIONCODE1] & [REINSDESIGNATIONCODE2].

		--SELECT SUBSTRING('155173/210143_PD_30941', 1, (CHARINDEX('_', '155173/210143_PD_30941') - 1))

	  	DELETE FROM [EDW_Staging].[Websure].TDS_Claims WHERE SUBSTRING(DIRECT_PLCY_CD, 1, (CHARINDEX('_', DIRECT_PLCY_CD) - 1)) NOT IN (SELECT PolicyCode FROM [EDW_Staging].[Websure].[Policy])

		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].websure.TDS_Claims

			UPDATE EDW_Staging.websure.TDS_Claims
			SET hash_byte_audit_number = CAST(HASHBYTES('MD5',
											CONCAT(CLM_TRN_HDR_CD, --CLAIMNO + '_' + MVMTNO + '_' + CLAIM_CD + '_' + PAYEE_CODE
											        DIRECT_PLCY_CD,
													CONVERT(VARCHAR(10), CAST(PostingDate AS date), 101),
													TRANS_AMT,
													MVMT_AMT,
													LEFT(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                     4) + 'M'
                                + SUBSTRING(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                            5, 2) + 'D'
                                + SUBSTRING(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                            7, 2),
													CLM_USR_CD,
													OUTSNG_PAYMNT)) AS VARCHAR(32)),

				concatenated_audit_string = CONCAT(CLM_TRN_HDR_CD,
				                                    DIRECT_PLCY_CD,
                                                    CONVERT(VARCHAR(10), CAST(PostingDate AS date), 101),
                                                    TRANS_AMT,
                                                    MVMT_AMT,
                                                    LEFT(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                     4) + 'M'
                                + SUBSTRING(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                            5, 2) + 'D'
                                + SUBSTRING(( CONVERT(VARCHAR(10), PostingDate, 112) ),
                                            7, 2),
                                                    CLM_USR_CD,
                                                    OUTSNG_PAYMNT)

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

