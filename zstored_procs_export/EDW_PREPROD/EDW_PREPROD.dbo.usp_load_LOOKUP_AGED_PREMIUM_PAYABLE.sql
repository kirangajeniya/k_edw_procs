-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGED_PREMIUM_PAYABLE


CREATE     PROCEDURE [dbo].[usp_load_LOOKUP_AGED_PREMIUM_PAYABLE]

AS


	/*************************************************************************************************************************************
	**	**		Name:	dbo.usp_load_LOOKUP_AGED_PREMIUM_PAYABLE
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_AGED_PREMIUM_PAYABLE.
	
				Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	
	**		26Jul2024	Pratik A.		Initial Version, Created this new SP for [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_PAYABLE] Lookup table creation as a part of SF-178 ticket
	**************************************************************************************************************************************/
	

	SET NOCOUNT ON; 
	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED  ;

			DECLARE 
			@vdtCloseDate DATETIME ,  
			@monthEndDate DATETIME,
			@vs_user_message VARCHAR(8000) ,
			@vn_error INT ,
			@vn_error_severity INT ,
			@vn_error_state INT,
			@vs_process_name VARCHAR(100) ,
            @vn_last_processed_event_id BIGINT ,
            @vn_max_event_id BIGINT ,
            @vdt_process_start_datetime DATETIME ,
            @vdt_process_end_datetime DATETIME ,
            @vn_rows_processed BIGINT ,
            @vdt_data_datetime DATETIME ,
            @vs_object_name VARCHAR(50);
          
         SET @vn_error = 0
         SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
             + OBJECT_NAME(@@PROCID)
         SET @vn_rows_processed = 0
         SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
		BEGIN TRANSACTION
 


			/***********************************************************
			Get CloseDate for date prior to todays date
			************************************************************/


			SET @vdtCloseDate = (
			SELECT	TOP 1  Closedate
			FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END WITH(NOLOCK)
			WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WITH(NOLOCK) WHERE today  =  1)
			ORDER	BY CloseDate DESC);

			SET		@monthEndDate = @vdtCloseDate;

			/******************************************************************************************************************
			Determine if it's the Partition day of the current period. 
			*******************************************************************************************************************/
			DECLARE @vdt_partition_date DATETIME
 
			SELECT  @vdt_partition_date = current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL'






			DROP TABLE IF EXISTS #LOOKUP_AGEDOUT_PREMIUM_PAYABLE
				
				;WITH	policy_data AS 
				(
				SELECT	
						MAX(mpr.PLCY_CD) AS CEDEDPOLICYCODE,
						MAX(mpr.PLCY_NAME) AS CEDEDPOLICY,
						MAX(mpr.PLCY_TYPE_NAME) AS PLCY_TYPE_NAME,
						MAX(mpr.INCEPT__1) AS INCEPTION_DATE,
						MAX(rdu.accounting_period_date) AS accounting_period_date,
						rdu.TRANS_REF1,
						aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,
						SUM(rdu.CEDEDPREMIUM) AS CEDED_PREMIUM,
						SUM(rdu.CEDING_COMMISSION) AS CEDED_COMMISSION,
						SUM(rdu.CEDEDPREMIUMUSD) AS CEDEDPREMIUMUSD,
						SUM(rdu.CEDING_COMMISSION_USD) AS CEDED_COMMISSION_USD,
						SUM(rdu.CEDEDPREMIUM*rdu.RPTCURR1) AS CEDED_PREMIUM_RPT,
						SUM(rdu.CEDING_COMMISSION*rdu.RPTCURR1) AS CEDED_COMMISSION_RPT,
						MAX(CASE WHEN rdu.source_key = 5 THEN 'PSG'
								 WHEN rdu.source_key = 6 THEN 'PLB'
							     WHEN rdu.source_key = 7 THEN 'PHK'
							END			+REPLACE(SUBSTRING(rdu.TRANS_REF1,CHARINDEX('_',rdu.TRANS_REF1,9)+1,10) ,'_','') ) AS ACCT_MSTR,
						MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
						MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
						MAX(mpd.BRKR_CTRY) BRKR_CTRY,
						MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
						MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
						MAX(rdu.L02) AS L02,
						MAX(LEFT(rdu.L10,3)) AS L10,
						MAX(rdu.GD1) AS GD1,
						MAX(rdu.GD8) AS GD8,
						MAX(rdu.L01) AS L01,	
						MAX(rdu.L03) AS L03,
						MAX(rdu.L04) AS L04,
						MAX(rdu.L05) AS L05,
						MAX(rdu.L06) AS L06,
						MAX(rdu.L07) AS L07,
						MAX(rdu.L08) AS L08,
						MAX(rdu.L09) AS L09,
						MAX(rdu.MBU) AS MBU,
						rdu.source_key,
						LKP.Bank_Loan_Reference_Number,
						LKP.MIP_Premium_Payment_Method,
						MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code
				FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH(NOLOCK) ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
						LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce WITH(NOLOCK) ON mce.BE_ID = rdu.CLM_SECT_OID AND mce.CLAIM_SOURCE = 'PREMIUM'
						INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'
						LEFT JOIN DM_DataStandard.PREMIUM.ExcludedTreaties  AS ET ON ET.Source_key = RDU.Source_key AND mpr.PLCY_CD  = 'PHK' + treatycode COLLATE DATABASE_DEFAULT
										AND ET.Source_key = 7 AND datagroup ='Payables' AND IsExcluded = 1
						LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
							ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)
				WHERE	rdu.source_key IN (5,6,7) 
					   AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
											  WHERE pf.source_key IN (5,6,7)
											  AND pf.DATAGROUP = 'Premium & Commission' 
											  AND pf.TRANS_REF1 = rdu.TRANS_REF1  COLLATE DATABASE_DEFAULT)	
						AND rdu.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
						AND rdu.TRANSACTION_AMOUNT != 0.00
						AND rdu.GROSS_RI_OID = '486618'
						AND rdu.JRNL_OID = '486656'
						AND ISNULL(rdu.is_procede,0) = 0
						AND ET.treatycode IS NULL 
				GROUP BY 
						rdu.TRANS_REF1,
						aoc.ORIG_CURR_CD,
						rdu.source_key,
						LKP.Bank_Loan_Reference_Number,
						LKP.MIP_Premium_Payment_Method,
						MAP_PARTICIPANT.PART_CD
		
				),

				cash_data AS 
				(
				SELECT 
					   rda.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
					   rda.TRANS_REF1 AS TRANS_REF1,
					   CASE WHEN rda.source_key = 5 THEN 'PSG'
							WHEN rda.source_key = 6 THEN 'PLB'
							WHEN rda.source_key = 7 THEN 'PHK' 
						END +REPLACE(SUBSTRING(rda.TRANS_REF1,CHARINDEX('_',rda.TRANS_REF1,9)+1,10) ,'_','') AS ACCT_MSTR,
						aoc.ORIG_CURR_CD AS ORIG_CURRENCY,
					    CONVERT(MONEY,rda.CLSD_AMT_ORIG)	AS CASH_ORIG,
					    CONVERT(MONEY,rda.CLSD_AMT_USD)	AS CASH_USD,
					    CONVERT(MONEY,rda.CLSD_AMT_ORIG*rda.RPTCURR1)	AS CASH_RPT,
	   					rda.TRANSACTION_DATE AS TRANSACTION_DATE,
						rda.SettlementDue_DT AS SETTLEMENTDUE_DATE,
						mpd.UW__1 AS [UNDERWRITING YEAR],
						mpd.BRKR_CTRY AS BRKR_CTRY,
						mpd.ASSRD_CTRY AS ASSRD_CTRY,
						rda.L02 AS L02,
						LEFT(rda.L10,3) AS L10,
						rda.GD1 AS GD1,
						rda.GD8 AS GD8,
						rda.L01 AS L01,	  
						rda.L03 AS L03,
						rda.L04 AS L04,
						rda.L05 AS L05,
						rda.L06 AS L06,
						rda.L07 AS L07,
						rda.L08 AS L08,
						rda.L09 AS L09,
						rda.MBU AS MBU,
						rda.source_key,
						LKP.Bank_Loan_Reference_Number,
						LKP.MIP_Premium_Payment_Method,
						MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code
				FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
  					   INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rda.DIRECT_MSTR_PLCY_OID
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
					   INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj			ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
					   INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc	ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID           AND aoc.end_date = '9999-12-31'
					   LEFT JOIN EDW_PREPROD.cognos.att_brkr AS ab			ON ab.brkr_cd = 
																							CASE WHEN ( rda.source_key = 5 ) THEN 'PSG'
																								 WHEN ( rda.source_key = 6 ) THEN 'PLB'
																								 WHEN ( rda.source_key = 7 ) THEN 'PHK'
																							END
																							+RTRIM(SUBSTRING(rda.TRANS_REF1,11,14)) COLLATE DATABASE_DEFAULT AND ab.end_date = '9999-12-31'
						LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
							ON (rda.PART_OID = MAP_PARTICIPANT.BE_ID)
				WHERE  rda.source_key IN (5,6,7)
					  AND NOT EXISTS (SELECT 1  FROM EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
												WHERE pf.source_key IN (5,6,7)
												AND pf.DATAGROUP IN ('Receipts','Payments') 
												AND rda.TRANS_REF1 = pf.TRANS_REF1 COLLATE DATABASE_DEFAULT
									  )             
					   AND rda.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
					   AND aj.jrnl_cd = '1'
					   AND rda.TransDesc IN ('Payment','Receipt')
					   AND rda.GROSS_RI_OID = '486618'
					   AND ISNULL(rda.is_procede,0) = 0
				),

				miscellaneous_data AS 
				(
				SELECT	rda.source_key,
						rda.accounting_period_date,
						MAX(CASE WHEN rda.source_key = 5 THEN 'PSG'
								WHEN rda.source_key = 6 THEN 'PLB'
								WHEN rda.source_key = 7 THEN 'PHK' 
							END
							   +REPLACE(SUBSTRING(rda.TRANS_REF1,CHARINDEX('_',rda.TRANS_REF1,9)+1,10) ,'_','') ) AS ACCT_MSTR,
						rda.TRANS_REF1			AS TRANS_REF1,
						aoc.ORIG_CURR_CD		AS ORIG_CURRENCY,
						SUM(rda.CLSD_AMT_ORIG)	AS MISC_ORIG,
						SUM(rda.CLSD_AMT_USD)	AS MISC_USD,
						SUM(rda.CLSD_AMT_ORIG*rda.RPTCURR1)	AS MISC_RPT,
						MAX(rda.TRANSACTION_DATE) TRANSACTION_DATE,
						MAX(rda.SettlementDue_DT) AS SETTLEMENTDUE_DATE,
						MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
						MAX(mpd.BRKR_CTRY) BRKR_CTRY,
						MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
						MAX(rda.L02) AS L02,
						MAX(LEFT(rda.L10,3)) AS L10,
						MAX(rda.GD1) AS GD1,
						MAX(rda.GD8) AS GD8,
						MAX(rda.L01) AS L01,	
						MAX(rda.L03) AS L03,
						MAX(rda.L04) AS L04,
						MAX(rda.L05) AS L05,
						MAX(rda.L06) AS L06,
						MAX(rda.L07) AS L07,
						MAX(rda.L08) AS L08,
						MAX(rda.L09) AS L09,
						MAX(rda.MBU) AS MBU,
						LKP.Bank_Loan_Reference_Number,
						LKP.MIP_Premium_Payment_Method,
						MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code
				FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
  						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rda.DIRECT_MSTR_PLCY_OID
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
						INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc	ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'
						INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID AND aj.end_date = '9999-12-31'
						LEFT JOIN EDW_PREPROD.cognos.att_acct_mstr AS aam   ON aam.old_be_id = rda.ACCT_MSTR_OID AND aam.end_date = '9999-12-31'
						LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
							ON (rda.PART_OID = MAP_PARTICIPANT.BE_ID)
				WHERE	rda.source_key IN (5,6,7) 
						AND  NOT EXISTS (
										  SELECT 1  
										  FROM EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
										  WHERE pf.source_key IN (5,6,7)
										  AND pf.DATAGROUP IN ('Miscellaneous') 
										  AND rda.TRANS_REF1 = pf.TRANS_REF1 COLLATE DATABASE_DEFAULT)		
						AND rda.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
						AND aj.jrnl_cd = '1'
						AND LEFT(rda.TRANS_REF1,1) IN ('Q','V')
						AND rda.GROSS_RI_OID = '486618'
								AND ISNULL(rda.is_procede,0) = 0
				GROUP BY 
						rda.source_key,
						rda.accounting_period_date,
						rda.TRANS_REF1,
						aoc.ORIG_CURR_CD,
						LKP.Bank_Loan_Reference_Number,
						LKP.MIP_Premium_Payment_Method,
						MAP_PARTICIPANT.PART_CD
				),

				allocated AS 
				(
				SELECT	a.TRANS_REF2,
								a.TRANSDESC,
						a.ORIG_CURR_CD,
						SUM(a.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG,
						SUM(a.CLSD_AMT_USD) AS CLSD_AMT_USD,
						SUM(a.CLSD_AMT_RPT) AS CLSD_AMT_RPT
				FROM 
						(
								SELECT  
										rda.TRANS_REF2 AS TRANS_REF2,
										aoc.ORIG_CURR_CD AS ORIG_CURR_CD,
																rda.TRANSDESC,
										CONVERT(MONEY,rda.CLSD_AMT_ORIG) CLSD_AMT_ORIG,
										CONVERT(MONEY,rda.CLSD_AMT_USD) CLSD_AMT_USD,
										CONVERT(MONEY,rda.CLSD_AMT_ORIG*rda.RPTCURR1) CLSD_AMT_RPT
								FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT as rda WITH(NOLOCK)
										INNER JOIN EDW_PREPROD.dbo.ATT_JRNL AS aj		ON aj.BE_ID = rda.JRNL_OID AND aj.END_DATE = '9999-12-31'
										INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc	ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
								WHERE	rda.source_key IN (5,6,7)
										AND rda.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
										AND aj.JRNL_CD = '2'
										AND ISNULL(rda.is_procede,0) = 0

				
						) a GROUP BY a.TRANS_REF2,a.TRANSDESC,a.ORIG_CURR_CD
				)

				SELECT	 pd.source_key,	
						 IIF(pd.CEDEDPOLICYCODE = '-9999' , pd.CEDEDPOLICYCODE,  SUBSTRING(pd.CEDEDPOLICYCODE,4,25) ) AS CEDEDPOLICYCODE,
						 pd.CEDEDPOLICY,
						 pd.PLCY_TYPE_NAME AS CEDEDPOLICY_TYPE,
						 CONVERT(varchar(10),pd.INCEPTION_DATE,120) AS INCEPTION_DATE,
						 IIF(pd.ACCT_MSTR = '-9999' , pd.ACCT_MSTR,  SUBSTRING(pd.ACCT_MSTR,4,12) ) AS ACCT_CODE,
						 am.BE_NAME AS ACCT_NAME,
						 FORMAT(pd.ACCOUNTING_PERIOD_DATE,'yyyy/MM') AS ACCOUNTING_PERIOD_DATE,
						 pd.TRANS_REF1,
						 pd.ORIGINALCURRENCY,
						 pd.CEDED_PREMIUM,
						 pd.CEDED_COMMISSION,
						 (pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ) AS NET_CEDED_PREMIUM,
						 0 AS CEDED_CASH,
						 ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
						 ISNULL(ta.CLSD_AMT_ORIG,0) AS CASH_ALLOCATED,
						 ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED_OC,
						 ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
						 CASE WHEN ( pd.source_key = 5  ) THEN ISNULL(pd.CEDED_PREMIUM_RPT + pd.CEDED_COMMISSION_RPT ,0) + ISNULL(ta.CLSD_AMT_RPT,0)
							  WHEN ( pd.source_key = 6  ) THEN ISNULL(pd.CEDEDPREMIUMUSD + pd.CEDED_COMMISSION_USD ,0) + ISNULL(ta.CLSD_AMT_USD,0)
							  WHEN ( pd.source_key = 7  ) THEN ISNULL(pd.CEDED_PREMIUM_RPT + pd.CEDED_COMMISSION_RPT ,0) + ISNULL(ta.CLSD_AMT_RPT,0)
						 END 
						 AS UNALLOCATED_RPTCURR,
						CASE WHEN ( pd.source_key = 5 ) THEN (ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='SGD'  THEN  1.00 ELSE IIF(pd.ORIGINALCURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
							 WHEN ( pd.source_key = 6) THEN (ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='USD'  THEN  1.00 ELSE ex1.ExchangeRate END)
							WHEN  ( pd.source_key = 7 ) THEN (ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='HKD'  THEN  1.00 ELSE IIF(pd.ORIGINALCURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
						END 
						 AS UNALLOCATED_RPTCURR_REVALUED,
						CONVERT(varchar(10),pd.TRANSACTION_DATE,120) AS TRANSACTION_DATE,
						CONVERT(varchar(10),pd.SETTLEMENTDUE_DATE,120) AS SETTLEMENTDUE_DATE,
						pd.[UNDERWRITING YEAR],
						pd.BRKR_CTRY,
						pd.ASSRD_CTRY,
						pd.L02,
						pd.L10,
						pd.GD8 AS GD8,
						pd.GD1 AS GD1,
						pd.L01 AS L01,	
						pd.L03 AS L03,
						pd.L04 AS L04,
						pd.L05 AS L05,
						pd.L06 AS L06,
						pd.L07 AS L07,
						pd.L08 AS L08,
						pd.L09 AS L09,
						pd.MBU AS MBU,
						@monthEndDate AS MonthEndDate,
						pd.Bank_Loan_Reference_Number,
						pd.MIP_Premium_Payment_Method,
						pd.Participant_Name_Code,
						CASE  when DATEDIFF( DAY, EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) < 0 
							THEN DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) * -1 
							ELSE DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE) * -1   
							end AS OVERDUEDAYS
						
				INTO #LOOKUP_AGEDOUT_PREMIUM_PAYABLE
				FROM	policy_data pd
						LEFT JOIN allocated AS ta		ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT AND ta.TransDesc = 'Match_Premium & Commission'
						LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW AS am ON am.ACCT_MSTR_CD = pd.ACCT_MSTR AND am.END_DATE = '9999-12-31'
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth 
						AND ex.ISOCode = --'HKD'--IN ('SGD','MYR','HKD') 
								CASE WHEN ( pd.source_key = 5) THEN 'SGD' 
									 WHEN ( pd.source_key = 6) THEN 'MYR'
									 WHEN ( pd.source_key = 7) THEN 'HKD'
								END
								LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode =  pd.ORIGINALCURRENCY COLLATE DATABASE_DEFAULT
				WHERE	
						ROUND(ISNULL(pd.CEDED_PREMIUM + pd.CEDED_COMMISSION ,0) + ISNULL(ta.CLSD_AMT_ORIG,0) ,0) != 0

				UNION ALL 

				SELECT		 
					pd.source_key,
					'-9999'			AS CEDEDPOLICYCODE,
					'Uncoded'		AS CEDEDPOLICY,
					'-9999'			AS CEDEDPOLICY_TYPE,
					NULL AS INCEPTION_DATE,
					IIF(pd.ACCT_MSTR = '-9999' , pd.ACCT_MSTR,  SUBSTRING(pd.ACCT_MSTR,4,12) )	AS ACCT_CODE,
					am.BE_NAME		AS ACCT_NAME,
					FORMAT(pd.ACCOUNTING_PERIOD_DATE,'yyyy/MM') AS ACCOUNTING_PERIOD_DATE,
					pd.TRANS_REF1,
					pd.ORIG_CURRENCY	AS  ORIGINALCURRENCY,
					0				AS CEDED_PREMIUM,
					0				AS CEDED_COMMISSION,
					0			        AS NET_CEDED_PREMIUM,
							pd.CASH_ORIG   AS CEDED_CASH,
					ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
					ISNULL(ta.CLSD_AMT_ORIG,0) AS CASH_ALLOCATED,
					ISNULL(pd.CASH_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED_OC,
					ISNULL(pd.CASH_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
					CASE WHEN ( pd.source_key = 5  ) THEN ISNULL(pd.CASH_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
						 WHEN ( pd.source_key = 6  ) THEN ISNULL(pd.CASH_USD,0) + ISNULL(ta.CLSD_AMT_USD,0)
						 WHEN ( pd.source_key = 7 ) THEN ISNULL(pd.CASH_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
					END 
						AS UNALLOCATED_RPTCURR,
					CASE WHEN ( pd.source_key = 5) THEN (ISNULL(pd.CASH_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='SGD'  THEN  1.00 ELSE IIF(pd.ORIG_CURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
						 WHEN ( pd.source_key = 6) THEN (ISNULL(pd.CASH_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='USD'  THEN  1.00 ELSE ex1.ExchangeRate END)
						 WHEN ( pd.source_key = 7) THEN (ISNULL(pd.CASH_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='HKD'  THEN  1.00 ELSE IIF(pd.ORIG_CURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
					END 
						AS UNALLOCATED_RPTCURR_REVALUED,
					CONVERT(varchar(10),pd.TRANSACTION_DATE,120) AS TRANSACTION_DATE,
					CONVERT(varchar(10),pd.SETTLEMENTDUE_DATE,120) AS SETTLEMENTDUE_DATE,
					pd.[UNDERWRITING YEAR],
					pd.BRKR_CTRY,
					pd.ASSRD_CTRY,
					pd.L02,
					pd.L10,
					pd.GD8 AS GD8,
					pd.GD1 AS GD1,
					pd.L01 AS L01,	
					pd.L03 AS L03,
					pd.L04 AS L04,
					pd.L05 AS L05,
					pd.L06 AS L06,
					pd.L07 AS L07,
					pd.L08 AS L08,
					pd.L09 AS L09,
					pd.MBU AS MBU,
					@monthEndDate AS MonthEndDate,
					pd.Bank_Loan_Reference_Number,
					pd.MIP_Premium_Payment_Method,
					pd.Participant_Name_Code,
					CASE  when DATEDIFF( DAY, EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) < 0 
							THEN DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) * -1 
							ELSE DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE) * -1   
							end AS OVERDUEDAYS
				FROM	cash_data pd
						LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW AS am ON am.ACCT_MSTR_CD = pd.ACCT_MSTR AND am.END_DATE = '9999-12-31'
						LEFT JOIN allocated AS ta		ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT AND ta.TransDesc IN ('Match_Payments','Match_Receipts')
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth 
						AND ex.ISOCode =   
								CASE WHEN ( pd.source_key = 5) THEN 'SGD' 
									 WHEN ( pd.source_key = 6) THEN 'MYR'
									 WHEN ( pd.source_key = 7) THEN 'HKD'
								END
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode =pd.ORIG_CURRENCY  COLLATE DATABASE_DEFAULT
				WHERE	ROUND( ISNULL(pd.CASH_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0) ,0) != 0

				UNION ALL 

				SELECT		
						pd.source_key,
						'-9999'			        AS CEDEDPOLICYCODE,
						'Uncoded'		        AS CEDEDPOLICY,
						'-9999'			        AS CEDEDPOLICY_TYPE,
							NULL AS INCEPTION_DATE,
						IIF(pd.ACCT_MSTR = '-9999' , pd.ACCT_MSTR,  SUBSTRING(pd.ACCT_MSTR,4,12) )  AS ACCT_CODE,
						am.BE_NAME			    AS ACCT_NAME,
							FORMAT(pd.ACCOUNTING_PERIOD_DATE,'yyyy/MM') AS ACCOUNTING_PERIOD_DATE,
							pd.TRANS_REF1,
						pd.ORIG_CURRENCY		AS  ORIGINALCURRENCY,
						0					   AS CEDED_PREMIUM,
						0					   AS CEDED_COMMISSION,
						0		                           AS NET_CEDED_PREMIUM,
							pd.MISC_ORIG AS CEDED_CASH,
						ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
						ISNULL(ta.CLSD_AMT_ORIG,0) AS CASH_ALLOCATED,
						ISNULL(pd.MISC_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED_OC,
						ISNULL(pd.MISC_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
						CASE WHEN ( pd.source_key = 5  ) THEN ISNULL(pd.MISC_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
							WHEN ( pd.source_key = 6  ) THEN ISNULL(pd.MISC_USD,0) + ISNULL(ta.CLSD_AMT_USD,0)
						WHEN  ( pd.source_key = 7  ) THEN ISNULL(pd.MISC_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
											END 
						AS UNALLOCATED_RPTCURR	,
						CASE WHEN (pd.source_key = 5) THEN (ISNULL(pd.MISC_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='SGD'  THEN  1.00 ELSE IIF(pd.ORIG_CURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
							 WHEN (pd.source_key = 6) THEN (ISNULL(pd.MISC_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='USD'  THEN  1.00 ELSE ex1.ExchangeRate END)
						     WHEN (pd.source_key = 7) THEN (ISNULL(pd.MISC_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIG_CURRENCY ='HKD'  THEN  1.00 ELSE IIF(pd.ORIG_CURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
						END 
						AS UNALLOCATED_RPTCURR_REVALUED,
						CONVERT(varchar(10),pd.TRANSACTION_DATE,120) AS TRANSACTION_DATE,
						CONVERT(varchar(10),pd.SETTLEMENTDUE_DATE,120) AS SETTLEMENTDUE_DATE,
						pd.[UNDERWRITING YEAR],
						pd.BRKR_CTRY,
						pd.ASSRD_CTRY,
						pd.L02,
						pd.L10,
						pd.GD8 AS GD8,
						pd.GD1 AS GD1,
						pd.L01 AS L01,	
						pd.L03 AS L03,
						pd.L04 AS L04,
						pd.L05 AS L05,
						pd.L06 AS L06,
						pd.L07 AS L07,
						pd.L08 AS L08,
						pd.L09 AS L09,
						pd.MBU AS MBU,
						@monthEndDate AS MonthEndDate,
						pd.Bank_Loan_Reference_Number,
						pd.MIP_Premium_Payment_Method,
						pd.Participant_Name_Code,
						CASE  when DATEDIFF( DAY, EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) < 0 
							THEN DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) * -1 
							ELSE DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE) * -1   
							end AS OVERDUEDAYS
				FROM	miscellaneous_data pd
						LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW AS am ON am.ACCT_MSTR_CD = pd.ACCT_MSTR AND am.END_DATE = '9999-12-31'
						LEFT JOIN allocated AS ta		ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT AND ta.TransDesc = 'Match_Miscellaneous'
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth 
						AND ex.ISOCode  =  
								CASE WHEN ( pd.source_key = 5) THEN 'SGD' 
									 WHEN ( pd.source_key = 6) THEN 'MYR'
									 WHEN ( pd.source_key = 7) THEN 'HKD'
								END
						LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = pd.ORIG_CURRENCY  COLLATE DATABASE_DEFAULT
				WHERE	
						ROUND(ISNULL(pd.MISC_ORIG,0) + ISNULL(ta.CLSD_AMT_ORIG,0) , 0) != 0
				OPTION(RECOMPILE)		 

			DELETE 
			FROM	[EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_PAYABLE]
			WHERE	MonthEndDate = @monthEndDate


			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_PAYABLE]
			SELECT * FROM #LOOKUP_AGEDOUT_PREMIUM_PAYABLE 

		
		
		/*Gather info for etl_controller*/
     			
             SET @vn_rows_processed = ROWCOUNT_BIG()
             SET @vn_last_processed_event_id = SCOPE_IDENTITY()
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
             SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                               @vn_max_event_id)
                                              
             SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                            FROM     etl.dbo.DAY
                                            WHERE    today = 1
                                          )    
     
     		/*Update etl_controller:*/
                            
             EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                 @pn_rows_processed = @vn_rows_processed,
                 @pdt_data_datetime = @vdt_data_datetime,
                 @pdt_process_start_datetime = @vdt_process_start_datetime,
                 @pdt_process_end_datetime = @vdt_process_end_datetime,
                 @pn_error_number = @vn_error, @ps_comment = NULL,
                 @pn_max_processed_event_id = @vn_max_event_id						
		
		COMMIT TRANSACTION

    END TRY
	BEGIN CATCH
        
             IF @@TRANCOUNT > 0
                 BEGIN
                     ROLLBACK TRANSACTION;
                 END
     
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
     
             SET @vs_user_message = 'Error: Loading destination_table_name between '
                 + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
                 + CAST(@vn_max_event_id AS VARCHAR) + '.'
     
     		/*Update etl_controller:*/
     
             EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                 @pn_rows_processed = @vn_rows_processed,
                 @pdt_process_start_datetime = @vdt_process_start_datetime,
                 @pdt_data_datetime = @vdt_data_datetime,
                 @pdt_process_end_datetime = @vdt_process_end_datetime,
                 @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
                 @pn_max_processed_event_id = @vn_max_event_id
                 
     		/*Log error in error_log table */
     
             EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                 @object_name = @vs_object_name, @user_message = @vs_user_message,
                 @status = 0, @remedy = 'Contact EDW team'
     
     		/*Raise error to SQL Agent*/
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

	END CATCH	

SET ANSI_NULLS ON



