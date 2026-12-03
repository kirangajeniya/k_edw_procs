-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_tds_claims


CREATE PROCEDURE [steadfast].[usp_load_tds_claims]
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

    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
      FROM Insight.dbo.sources
     WHERE source_name = 'STEADFAST';


	/*--Delta load - Number of days to stage--*/
    DECLARE @days_tostage INT;
    SELECT  @days_tostage = control_value_int
    FROM    EDW_PREPROD.edw2.build_control
    WHERE   control_name = 'STEADFAST_days_to_stage';


	 IF OBJECT_ID('tempdb.dbo.#psd') IS NOT NULL
		DROP TABLE #psd;

	
	;   WITH cte_vehicle AS
	(

	SELECT      DISTINCT 
				C.ClaimNumber,
				PC.policyLocator,
				ec.state
	  FROM      AW_SRC.socotra.claims AS C
	 INNER JOIN AW_SRC.socotra.perils AS Pc
		ON PC.policyLocator                  = C.PolicyLocator
	  JOIN      AW_SRC.socotra.exposureCharacteristics ec
		ON PC.exposureLocator = ec.exposureLocator
	   AND PC.policyLocator                  = ec.policyLocator
	 WHERE     ec.replacedTimestamp      = '1900-01-01'
	 --AND  PC.replacedTimestamp = '1900-01-01'	 
	   --AND ec.endTimestamp > GETDATE()
	   --AND pc.endTimestamp > GETDATE()
	   AND      EXISTS (   SELECT 1
							 FROM AW_SRC.socotra.subclaims s
							WHERE s.claimLocator  = C.claimLocator
							  AND PC.perilLocator = s.peril_locator)
			 )
	SELECT *
	INTO #psd
	FROM cte_vehicle;

    BEGIN TRANSACTION;


    TRUNCATE TABLE steadfast.tds_claims;

    INSERT INTO steadfast.tds_claims (CLM_CD,
                            SEC_CD,
                            CLM_TRN_HDR_CD,
                            CLM_TRN_AMT_CD,
                            DIRECT_PLCY_CD,
                            DIRECT_SECT_CD,
                            DIRECT_SECT_DTL_CD,
                            DIRECT_COV_CD,
                            RI_PLCY_CD,
                            RI_SECT_CD,
                            RI_ATTCH_SQ,
                            ORIG_CURR,
                            OUTSNG_PAYMNT,
                            OUTSNG_TYP,
                            FGU_AMT,
                            CLM_MVMT_TYP2,
                            STAT_HDR_SQ,
                            STAT_SEC_SQ,
                            PAYMNT_DT,
                            ENTRY_DT,
                            CLM_DT_PIAD_FROM,
                            CLM_DT_PAID_TO,
                            RPTNG_DT,
                            POSTNG_DT,
                            TRANS_DT,
                            PARTICIPANT_CD,
                            PARTICIPANTSHAREOFWHOLE,
                            TRANS_AMT,
                            MVMT_AMT,
                            TRANS_AMT_USD,
                            MVMT_AMT_USD,
                            AUTH_STS,
                            OS_STS,
                            PAYEE_CD,
                            CLM_USR_CD,
                            AMT_RETAINED_FLAG,
                            Genius_TRANS_DT,
                            CLM_PMT_AUTH,
                            CLM_PMT_AUTH_DATE,
                            CLM_PMT_AUTH_TIME,
                            CLM_TXN_ASLOB,
                            ClaimTransactionFXRate,
                            ICP,
                            ICPFlag,
                            policycode,
                            loaded_by_sub_query,
                            transaction_date,
							source_key,
                            reporting_currency_code_1,
                            reporting_currency_code_2,
                            reporting_currency_rate_1,
                            reporting_currency_rate_2)
   
	 ----------Payments----
    SELECT c.ClaimNumber AS CLM_CD,
           c.ClaimNumber+'_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED') AS SEC_CD,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator +'_' + 'GP' +'_'+sp.payableLocator+ '_'+Sp.comment+'_'+CONVERT(VARCHAR(40), sp.createdTimestamp, 112)   AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           p.policyDisplayId AS DIRECT_PLCY_CD,
           CONCAT(p.policyDisplayId,'_SEC') AS DIRECT_SECT_CD,
		   p.policyDisplayId + '_SEC_' + psd.state AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'AUD' AS ORIG_CURR,
           '1' AS OUTSNG_PAYMNT,
           '-9999' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           CASE WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Legal Fees',
                                        'AW - Third Party Claim - Legal Fees') THEN 'LEG'
				WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Assessor Fees',
                                        'AW - Insured Vehicle Claim - Investigator Fees',
                                        'AW - Insured Vehicle Claim - Towing',
                                        'AW - Third Party Claim - Assessor Fees',
                                        'AW - Third Party Claim - Investigator Fees',
                                        'AW - Third Party Claim - Towing') THEN 'ALA' ELSE 'IND' END AS CLM_MVMT_TYP2,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator +'_' + 'GP' +'_'+sp.payableLocator+ '_'+Sp.comment+'_'+CONVERT(VARCHAR(40), sp.createdTimestamp, 112) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), sp.createdTimestamp, 101) AS TRANS_DT,
		   '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           -1*sp.amount AS TRANS_AMT,
           0 AS MVMT_AMT,
           -1*sp.amount * ex.ExchangeRate AS TRANS_AMT_USD,
           0 AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
         '-9999' AS OS_STS,
           'INNO_'+LTRIM(RTRIM(UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(sp.recipient,'!',''),'(',''),')',''),'-',''),'%',''),'.',''),'&',''),'*',''),' ',''),25)))) AS  Payee_cd,
		   CASE WHEN ISNULL(s.txn_CreatorName ,'') = '' THEN '-9999' 
		        ELSE 'INNO_'+LEFT(s.txn_CreatorName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_CreatorName,CHARINDEX(' ', s.txn_CreatorName)+1,20))) END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, d.kalido_join_date), 7) AS Genius_TRANS_DT,
            CASE WHEN ISNULL(s.txn_AuthoriserName,'')= '' THEN '-9999'
			     ELSE 'INNO_'+LEFT(s.txn_AuthoriserName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_AuthoriserName,CHARINDEX(' ', s.txn_AuthoriserName)+1,20))) END AS CLM_PMT_AUTH,
           CAST(CONVERT(VARCHAR(40), sp.createdTimestamp, 101) AS DATE) AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           p.policyDisplayId AS policycode,
           1 AS loaded_by_sub_query,
           CAST(sp.createdTimestamp AS DATE) AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           ex.ExchangeRate AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2    
    FROM AW_SRC.socotra.claims AS C
	INNER JOIN AW_SRC.socotra.subclaims AS S
	ON c.claimLocator = s.claimLocator
	INNER JOIN AW_src.socotra.subclaimpayments AS Sp (NOLOCK)
	ON Sp.claimLocator = C.claimLocator
	AND Sp.subclaimLocator = S.subclaimLocator
	INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
	INNER JOIN #psd AS psd ON psd.policyLocator = p.policyLocator AND psd.ClaimNumber = C.ClaimNumber
    LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(sp.createdTimestamp AS DATE)
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.JoinMonth = d.accounting_period_code AND ex.ISOCode = 'AUD'
    WHERE s.txn_Type = 'Estimate'
	AND sp.createdTimestamp > DATEADD(day,-@days_tostage, GETDATE()) 
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.payableLocator = sp.payableLocator AND ce.fixedFlag = 0)
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
	
	UNION 
	 ----------Payments Reserves= O/S Gross Reserves----
    SELECT c.ClaimNumber AS CLM_CD,
           c.ClaimNumber+'_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED') AS SEC_CD,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator +'_' + 'GPR' +'_'+sp.payableLocator + '_'+Sp.comment+'_'+CONVERT(VARCHAR(40), sp.createdTimestamp, 112)  AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           p.policyDisplayId AS DIRECT_PLCY_CD,
           CONCAT(p.policyDisplayId,'_SEC') AS DIRECT_SECT_CD,
		   p.policyDisplayId + '_SEC_' + psd.state AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'AUD' AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           CASE WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Legal Fees',
                                        'AW - Third Party Claim - Legal Fees') THEN 'LEG'
				WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Assessor Fees',
                                        'AW - Insured Vehicle Claim - Investigator Fees',
                                        'AW - Insured Vehicle Claim - Towing',
                                        'AW - Third Party Claim - Assessor Fees',
                                        'AW - Third Party Claim - Investigator Fees',
                                        'AW - Third Party Claim - Towing') THEN 'ALA' ELSE 'IND' END AS CLM_MVMT_TYP2,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator +'_' + 'GPR' +'_'+sp.payableLocator + '_'+Sp.comment+'_'+CONVERT(VARCHAR(40), sp.createdTimestamp, 112) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), sp.createdTimestamp, 101) AS TRANS_DT,
		   '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           '0' AS TRANS_AMT,
           -1*-1*sp.amount  AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           -1*-1*sp.amount * ex.ExchangeRate  AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           '-9999' AS  Payee_cd,
		   CASE WHEN ISNULL(s.txn_CreatorName ,'') = '' THEN '-9999' 
		        ELSE 'INNO_'+LEFT(s.txn_CreatorName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_CreatorName,CHARINDEX(' ', s.txn_CreatorName)+1,20))) END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, d.kalido_join_date), 7) AS Genius_TRANS_DT,
            CASE WHEN ISNULL(s.txn_AuthoriserName,'')= '' THEN '-9999'
			     ELSE 'INNO_'+LEFT(s.txn_AuthoriserName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_AuthoriserName,CHARINDEX(' ', s.txn_AuthoriserName)+1,20))) END AS CLM_PMT_AUTH,
           '01/01/1900'  AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           p.policyDisplayId AS policycode,
           2 AS loaded_by_sub_query,
           CAST(sp.createdTimestamp AS DATE) AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           ex.ExchangeRate AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2    
    FROM AW_SRC.socotra.claims AS C
	INNER JOIN AW_SRC.socotra.subclaims AS S
	ON c.claimLocator = s.claimLocator
	INNER JOIN AW_src.socotra.subclaimpayments AS Sp (NOLOCK)
	ON Sp.claimLocator = C.claimLocator
	AND Sp.subclaimLocator = S.subclaimLocator
	INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
	INNER JOIN #psd AS psd ON psd.policyLocator = p.policyLocator AND psd.ClaimNumber = C.ClaimNumber
    LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(sp.createdTimestamp AS DATE)
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.JoinMonth = d.accounting_period_code AND ex.ISOCode = 'AUD'
    WHERE s.txn_Type = 'Estimate'
	AND sp.createdTimestamp > DATEADD(day,-@days_tostage, GETDATE()) 
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.payableLocator = sp.payableLocator AND ce.fixedFlag = 0)
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)

	UNION 
	----------Reserves----
    SELECT c.ClaimNumber AS CLM_CD,
           c.ClaimNumber+'_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED') AS SEC_CD,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator+ '_' + 'GR_'+LTRIM(RTRIM(s.subClaimType))+'_'+CAST(sp.reserveBalance AS VARCHAR(20))+'_'+CONVERT(VARCHAR(40), sp.changeTimestamp, 112) AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           p.policyDisplayId AS DIRECT_PLCY_CD,
           CONCAT(p.policyDisplayId,'_SEC') AS DIRECT_SECT_CD,
		   p.policyDisplayId + '_SEC_' + psd.state AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'AUD' AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           CASE WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Legal Fees',
                                        'AW - Third Party Claim - Legal Fees') THEN 'LEG'
				WHEN s.subClaimType IN ('AW - Insured Vehicle Claim - Assessor Fees',
                                        'AW - Insured Vehicle Claim - Investigator Fees',
                                        'AW - Insured Vehicle Claim - Towing',
                                        'AW - Third Party Claim - Assessor Fees',
                                        'AW - Third Party Claim - Investigator Fees',
                                        'AW - Third Party Claim - Towing') THEN 'ALA' ELSE 'IND' END AS CLM_MVMT_TYP2,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator+ '_' + 'GR_'+LTRIM(RTRIM(s.subClaimType))+'_'+CAST(sp.reserveBalance AS VARCHAR(20))+'_'+CONVERT(VARCHAR(40), sp.changeTimestamp, 112)  AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), sp.changeTimestamp, 101) AS TRANS_DT,
		   '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           0 AS TRANS_AMT,
          -1*CASE WHEN sp.changeType = 'reserve.opened' THEN  sp.newAmount 
		          WHEN  sp.amountChange <> 0.0 THEN  sp.amountChange
				  END AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
          -1*CASE WHEN sp.changeType = 'reserve.opened' THEN  sp.newAmount 
		          WHEN  sp.amountChange <> 0.0 THEN  sp.amountChange
				  END * ex.ExchangeRate AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           '-9999' AS  Payee_cd,
		   CASE WHEN ISNULL(s.txn_CreatorName ,'') = '' THEN '-9999' 
		        ELSE 'INNO_'+LEFT(s.txn_CreatorName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_CreatorName,CHARINDEX(' ', s.txn_CreatorName)+1,20))) END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, d.kalido_join_date), 7) AS Genius_TRANS_DT,
            CASE WHEN ISNULL(s.txn_AuthoriserName,'')= '' THEN '-9999'
			     ELSE 'INNO_'+LEFT(s.txn_AuthoriserName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_AuthoriserName,CHARINDEX(' ', s.txn_AuthoriserName)+1,20))) END AS CLM_PMT_AUTH,
          '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           p.policyDisplayId AS policycode,
           3 AS loaded_by_sub_query,
           CAST(sp.changeTimestamp AS DATE) AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           ex.ExchangeRate AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2    
    FROM AW_SRC.socotra.claims AS C
	INNER JOIN AW_SRC.socotra.subclaims AS S
	ON c.claimLocator = s.claimLocator
	INNER JOIN AW_src.socotra.subclaimreserves  AS Sp(NOLOCK)
	ON Sp.subclaimLocator = S.subclaimLocator
	INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
	INNER JOIN #psd AS psd ON psd.policyLocator = p.policyLocator AND psd.ClaimNumber = C.ClaimNumber
    LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(sp.changeTimestamp AS DATE)
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.JoinMonth = d.accounting_period_code AND ex.ISOCode = 'AUD'
    WHERE s.txn_Type = 'Estimate'
	AND (sp.newAmount <> 0.0 OR sp.amountChange <> 0.0)
	AND sp.changeTimestamp > DATEADD(day,-@days_tostage, GETDATE()) 
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.subclaimLocator = sp.subclaimLocator AND ce.fixedFlag = 0 AND ce.subclaimType = 'reserve' AND ce.changeTimestamp = sp.changeTimestamp )
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
	
	UNION 
	----------Salvage/Recovery----
    SELECT c.ClaimNumber AS CLM_CD,
           c.ClaimNumber+'_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED') AS SEC_CD,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator+ '_' +  CASE WHEN S.txn_Type = 'Recovery' THEN 'RV'
																							    WHEN S.txn_Type ='Salvage' THEN 'SAL' END+'_'+LTRIM(RTRIM(s.subClaimType))+'_'+CONVERT(VARCHAR(40), s.txn_CreatedDate, 112)   AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           p.policyDisplayId AS DIRECT_PLCY_CD,
           CONCAT(p.policyDisplayId,'_SEC') AS DIRECT_SECT_CD,
		   p.policyDisplayId + '_SEC_' + psd.state AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'AUD' AS ORIG_CURR,
           '1' AS OUTSNG_PAYMNT,
           '-9999' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
		    CASE WHEN S.txn_Type = 'Recovery' THEN 'SUB'
		        WHEN S.txn_Type ='Salvage' THEN 'SAL' END  AS CLM_MVMT_TYP2,
           c.ClaimNumber+ '_'+ISNULL(UPPER(REPLACE(s.PartyType,' ', '')),'INSURED')+'_'+s.subclaimLocator+ '_' +  CASE WHEN S.txn_Type = 'Recovery' THEN 'RV'
																							    WHEN S.txn_Type ='Salvage' THEN 'SAL' END+'_'+LTRIM(RTRIM(s.subClaimType))+'_'+CONVERT(VARCHAR(40), s.txn_CreatedDate, 112) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), s.txn_CreatedDate, 101) AS TRANS_DT,
		   '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           s.Payment_Amount AS TRANS_AMT,--amount as negative
           0 AS MVMT_AMT,
           s.Payment_Amount * ex.ExchangeRate AS TRANS_AMT_USD,
           0 AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '-9999' AS OS_STS,
           '-9999' AS  Payee_cd,
		   CASE WHEN ISNULL(s.txn_CreatorName ,'') = '' THEN '-9999' 
		        ELSE 'INNO_'+LEFT(s.txn_CreatorName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_CreatorName,CHARINDEX(' ', s.txn_CreatorName)+1,20))) END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, d.kalido_join_date), 7) AS Genius_TRANS_DT,
            CASE WHEN ISNULL(s.txn_AuthoriserName,'')= '' THEN '-9999'
			     ELSE 'INNO_'+LEFT(s.txn_AuthoriserName,1)+'_'+LTRIM(RTRIM(SUBSTRING(s.txn_AuthoriserName,CHARINDEX(' ', s.txn_AuthoriserName)+1,20))) END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           p.policyDisplayId AS policycode,
           4 AS loaded_by_sub_query,
           CAST(s.txn_CreatedDate AS DATE) AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           ex.ExchangeRate AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2    
    FROM AW_SRC.socotra.claims AS C
	INNER JOIN AW_SRC.socotra.subclaims AS S
	ON c.claimLocator = s.claimLocator
	INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
	INNER JOIN #psd AS psd ON psd.policyLocator = p.policyLocator AND psd.ClaimNumber = C.ClaimNumber
    LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(s.txn_CreatedDate AS DATE)
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.JoinMonth = d.accounting_period_code AND ex.ISOCode = 'AUD'
    WHERE s.txn_Type IN (N'Salvage',N'Recovery')
	AND s.Payment_Amount <> 0.0
	AND s.createdTimestamp 	> DATEADD(day,-@days_tostage, GETDATE()) 
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.subclaimLocator = s.subclaimLocator AND ce.fixedFlag = 0 AND ce.subclaimType = S.txn_Type AND ce.changeTimestamp = s.createdTimestamp)
	AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
	AND CASE WHEN txn_Type = 'Salvage' AND subClaimType = 'Actual Recovery/Salvage Banked Amount' THEN 1
	         WHEN txn_Type = 'Recovery' AND subClaimType = 'Recovery Amount [Inc Tax]' THEN 1 
			 ELSE 0 END = 1
  ;



    SET @vn_rows_processed = ROWCOUNT_BIG();

	 UPDATE c
    SET c.RPTNG_DT = rpt.kalido_join_date,
        c.Genius_TRANS_DT = ap.kalido_join_date
    FROM AW_STG.steadfast.tds_claims c
        CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(c.transaction_date, '1900-01-01') f --reporting date or transaction date
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap
            ON ap.accounting_period_key = f.accounting_period_key
        LEFT JOIN ETL.dbo.day rpt
            ON rpt.sql_date = f.new_transaction_date
    WHERE c.source_key = @source_key;

   UPDATE AW_STG.steadfast.tds_claims
   SET hash_byte_audit_number = CAST(HASHBYTES(
                                         'MD5',
                                         CONCAT(
                                             CLM_TRN_HDR_CD,
                                             TRANS_AMT,
                                             MVMT_AMT,
                                             POSTNG_DT)) AS VARCHAR(32)),
       concatenated_audit_string = CONCAT(
                                       CLM_TRN_HDR_CD,
                                       '_',
                                       TRANS_AMT,
                                       '_',
                                       MVMT_AMT,
                                       '_',
                                       POSTNG_DT)
    WHERE source_key = @source_key;


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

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
