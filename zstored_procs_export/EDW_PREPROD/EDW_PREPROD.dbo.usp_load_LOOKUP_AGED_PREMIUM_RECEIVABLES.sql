-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGED_PREMIUM_RECEIVABLES



CREATE         PROCEDURE [dbo].[usp_load_LOOKUP_AGED_PREMIUM_RECEIVABLES]
AS

	/*************************************************************************************************************************************
	**	**		Name:	dbo.usp_load_LOOKUP_AGED_PREMIUM_RECEIVABLES
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_AGED_PREMIUM_RECEIVABLES.
	
				Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	
	**		26Jul2024	Pratik A.		Initial Version, Created this new SP for [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECEIVABLES] Lookup table creation as a part of SF-178 ticket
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


			DROP TABLE IF EXISTS #LOOKUP_AGEDOUT_PREMIUM_RECEIVABLES  

;WITH    
			gross_premiums
			AS (
			SELECT				
					rdu.L01,
					rdu.MBU,
					mpd.PLCY_CD,
					mpd.BRKR_LEGAL_NM AS BROKER_NAME,
					mpd.BRKR_CD AS BROKER_CODE,
					MAX(mpd.ASSRD_NAME) AS ASSURED_NAME,
					rdu.accounting_period_date,
					MAX(mpd.INCEPT__1) AS INCEPTIONDATE,
					MAX(mpd.EXP__1) AS EXPIRYDATE,
					rdu.TRANS_REF1,
					aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,
					SUM(rdu.PREMIUM) AS PREMIUM,
					SUM(rdu.COMMISION) AS COMMISSION,
					SUM(rdu.BROKERAGE) AS BROKERAGE,
					SUM(rdu.GST_TX_ADD_ORIG)+ISNULL(SUM(CASE WHEN mpd.source_key =18 AND rev.REV_CD_CD='NSW' THEN rdu.TRANSACTION_AMOUNT ELSE 0 END),0) AS GST_PREM,
					SUM(rdu.GST_TX_DED_ORIG) AS GST_COMM,

					SUM(rdu.PREMIUMUSD) AS PREMIUMUSD,
					SUM(rdu.COMMISSIONUSD) AS COMMISSIONUSD,
					SUM(rdu.BROKERAGEUSD) AS BROKERAGEUSD,
					SUM(rdu.GST_TX_ADD_USD)+ISNULL(SUM(CASE WHEN mpd.source_key =18 AND rev.REV_CD_CD='NSW' THEN rdu.TRANSACTION_AMOUNT__USD_ ELSE 0 END),0) AS GST_PREM_USD,
					SUM(rdu.GST_TX_DED_USD) AS GST_COMM_USD,

					SUM(rdu.PREMIUM*rdu.RPTCURR1) AS PREMIUMRPT,
					SUM(rdu.COMMISION*rdu.RPTCURR1) AS COMMISSIONRPT,
					SUM(rdu.BROKERAGE*rdu.RPTCURR1) AS BROKERAGERPT,
					SUM(rdu.GST_TX_ADD_ORIG *rdu.RPTCURR1)+ISNULL(SUM(CASE WHEN mpd.source_key =18 AND rev.REV_CD_CD='NSW' THEN rdu.TRANSACTION_AMOUNT*rdu.RPTCURR1 ELSE 0 END),0) AS GST_PREM_RPT,
					SUM(rdu.GST_TX_DED_ORIG *rdu.RPTCURR1) AS GST_COMM_RPT,
					rdu.source_key,
					MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
					MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
					MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
					MAX(mpd.BRKR_CTRY) BRKR_CTRY,
					MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
					MAX(rdu.L02) AS L02,
					MAX(LEFT(rdu.L10,3) ) AS L10,
					MAX(ISNULL(aam.ACCT_MSTR_CD,'-9999')) AS ACCOUNT_CODE,
					MAX(ISNULL(aam.be_name,'Uncoded')) AS ACCOUNT_NAME,
					MAX(ISNULL(mpd.REASSRD_CODE,'Uncoded')) AS REASSRD_CODE,
					MAX(ISNULL(mpd.REASSRD_NAME,'Uncoded')) AS REASSRD_NAME,
					@monthEndDate AS MonthEndDate,
					mpd.SECT_CD as PLCY_TYPE,                 ----new column added 070225
                    mpd.SECT_NAME as PLCY_DESC,               ----new column added 070225
					lkp.Bank_Loan_Reference_Number AS [Bank_Loan_Reference_Number],
					lkp.MIP_Premium_Payment_Method AS [MIP_Premium_Payment_Method],
					MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					MAX(rdu.L03) AS L03,
					MAX(rdu.L04) AS L04,
					MAX(rdu.L05) AS L05,
					MAX(rdu.L06) AS L06,
					MAX(rdu.L07) AS L07,
					MAX(rdu.L08) AS L08,
					MAX(rdu.L09) AS L09,
					MAX(rdu.GD1) AS GD1
			FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
		INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
		LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  ON aam.ACCT_MSTR_CD = (CASE WHEN rdu.source_key = 5 THEN 'PSG' WHEN rdu.source_key = 6 THEN 'PLB' WHEN rdu.source_key = 7 THEN 'PHK' END) + SUBSTRING(rdu.TRANS_REF1,11,14) AND aam.end_date = '9999-12-31'
		LEFT JOIN EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW AS rev  ON rev.BE_ID = rdu.REV_CD_OID AND rev.end_date = '9999-12-31'
		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)
			WHERE rdu.source_key IN (5,6,7,18)
			AND rdu.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
			AND rdu.GROSS_RI_OID = '486622'
			AND rdu.JRNL_OID = '486656'
			AND NOT EXISTS (SELECT 1  
							FROM  EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
							WHERE pf.source_key IN (5,6,7,18)
							AND pf.DATAGROUP = 'Premium & Commission' 
							AND rdu.TRANS_REF1 = pf.TRANS_REF1 COLLATE DATABASE_DEFAULT
							)
			GROUP BY mpd.PLCY_CD ,
								mpd.BRKR_LEGAL_NM ,
								mpd.BRKR_CD ,
								rdu.accounting_period_date,
								rdu.TRANS_REF1 ,
								aoc.ORIG_CURR_CD,
								rdu.source_key,
								rdu.L01,
								rdu.MBU,mpd.SECT_CD ,----new column added 070225
							   mpd.SECT_NAME, ----new column added 070225
							   lkp.Bank_Loan_Reference_Number,
							   lkp.MIP_Premium_Payment_Method,
							   MAP_PARTICIPANT.PART_CD
			),

			premium_extras AS 
			(
			SELECT rda.TRANS_REF1,
				   SUM(rda.CLSD_AMT_ORIG) AS HK_TAXES,
				   SUM(rda.CLSD_AMT_ORIG * RPTCURR1) AS HK_TAXES_RPT
			FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
								INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc WITH(NOLOCK) ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
								INNER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW AS aam ON aam.be_id = rda.ACCT_MSTR_OID AND aam.END_DATE = '9999-12-31'
			WHERE rda.source_key = 
			CASE WHEN ( rda.source_key = 7 ) THEN 7 ELSE -1 END
								AND rda.accounting_period_date  BETWEEN '2015-04-01' AND @vdt_partition_date
								AND aam.ACCT_MSTR_CD = 'PHK26415'
								AND rda.JRNL_OID = '7061338'
			GROUP BY rda.TRANS_REF1


			),

			gross_claims AS 
			(
			   SELECT							
					rdu.MBU,
					rdu.L01,
					MAX(mpd.PLCY_CD) AS PLCY_CD,
					mpd.BRKR_LEGAL_NM AS BROKER_NAME,
					mpd.BRKR_CD AS BROKER_CODE,
					MAX(ISNULL(aam.ACCT_MSTR_CD,'-9999')) AS ACCOUNT_CODE,
					MAX(ISNULL(aam.be_name,'Uncoded')) AS ACCOUNT_NAME,
					rdu.accounting_period_date,
					rdu.TRANS_REF1 AS TRANS_REF1,
					aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,
					SUM(rdu.AUTH_CLM_PD + rdu.LAE)					AS GROSS_LOSS_ALAE_PD,
					SUM(rdu.AUTH_CLM_PD_USD + rdu.LAE_USD)			AS GROSS_LOSS_ALAE_PD_USD,
					SUM((rdu.AUTH_CLM_PD * rdu.RPTCURR1) + (rdu.LAE * rdu.RPTCURR1)) AS GROSS_LOSS_ALAE_PD_RPT,
					rdu.source_key,
					MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
					MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
					MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
					MAX(mpd.BRKR_CTRY) BRKR_CTRY,
					MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
					MAX(rdu.L02) AS L02,
					MAX(LEFT(rdu.L10,3) ) AS L10 ,
					MAX(ISNULL(mpd.REASSRD_CODE,'Uncoded')) AS REASSRD_CODE,
					MAX(ISNULL(mpd.REASSRD_NAME,'Uncoded')) AS REASSRD_NAME,
					@monthEndDate AS MonthEndDate,
					mpd.SECT_CD as PLCY_TYPE,    ----new column added 070225
                    mpd.SECT_NAME as PLCY_DESC   ----new column added 070225
					,MAX(mpd.ASSRD_NAME) AS ASSURED_NAME,
					lkp.Bank_Loan_Reference_Number AS [Bank_Loan_Reference_Number],
					lkp.MIP_Premium_Payment_Method AS [MIP_Premium_Payment_Method],
					MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					MAX(rdu.L03) AS L03,
					MAX(rdu.L04) AS L04,
					MAX(rdu.L05) AS L05,
					MAX(rdu.L06) AS L06,
					MAX(rdu.L07) AS L07,
					MAX(rdu.L08) AS L08,
					MAX(rdu.L09) AS L09,
					MAX(rdu.GD1) AS GD1
					FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)	ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
					INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
                    LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  ON aam.ACCT_MSTR_CD = (CASE WHEN rdu.source_key = 5 THEN 'PSG' WHEN rdu.source_key = 6 THEN 'PLB' WHEN rdu.source_key = 7 THEN 'PHK' END) + SUBSTRING(rdu.TRANS_REF1,11,14) AND aam.end_date = '9999-12-31'
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)
					WHERE rdu.source_key IN (5,6,7,18)
					AND rdu.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
					AND rdu.JRNL_OID = '486660'
					AND rdu.GROSS_RI_OID = '486622'
					AND LEFT(rdu.TRANS_REF1,2) NOT IN ('Y_','Z_')
					AND RIGHT(rdu.TRANS_REF1,7) NOT IN ('_GSTREC','GSTREOF','_GSTPAY')
					AND  NOT EXISTS (SELECT 1  
					FROM  EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
											WHERE pf.source_key IN (5,6,7,18)
											AND pf.DATAGROUP IN ('Claims','Payment_Claim','Receipt_Claim') 
											AND rdu.TRANS_REF1 =  pf.TRANS_REF1 COLLATE DATABASE_DEFAULT
										)
								GROUP BY 
										mpd.BRKR_LEGAL_NM ,
										mpd.BRKR_CD ,
										rdu.accounting_period_date,
										rdu.TRANS_REF1 ,
										aoc.ORIG_CURR_CD,
										rdu.source_key,
										rdu.L01,
										rdu.MBU,
										mpd.SECT_CD,     ----new column added 070225
										mpd.SECT_NAME,   ----new column added 070225
										lkp.Bank_Loan_Reference_Number,
										lkp.MIP_Premium_Payment_Method,
										MAP_PARTICIPANT.PART_CD

			),

			gross_miscellaneous AS 
			(
			SELECT				
					rda.MBU,
					rda.source_key,rda.L01,
					rda.accounting_period_date,
					
				
					MAX(ISNULL(aam.ACCT_MSTR_CD,'-9999')) AS ACCOUNT_CODE,
					MAX(ISNULL(aam.be_name,'Uncoded')) AS ACCOUNT_NAME,
					rda.TRANS_REF1,
					aoc.ORIG_CURR_CD,
					SUM(rda.CLSD_AMT_ORIG)	AS MISC_CASH,
					SUM(rda.CLSD_AMT_USD)	AS MISC_CASH_USD,
					SUM(rda.CLSD_AMT_ORIG * rda.RPTCURR1) AS MISC_CASH_RPT,
					MAX(rda.TRANSACTION_DATE) TRANSACTION_DATE,
					MAX(rda.SettlementDue_DT) AS SETTLEMENTDUE_DATE,
					MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
					MAX(mpd.BRKR_CTRY) BRKR_CTRY,
					MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
					MAX(rda.L02) AS L02,
					MAX(LEFT(rda.L10,3) ) AS L10,
					@monthEndDate AS MonthEndDate,
						mpd.SECT_CD as PLCY_TYPE,       ----new column added 070225
                    mpd.SECT_NAME as PLCY_DESC       ----new column added 070225
					,MAX(mpd.ASSRD_NAME) AS ASSURED_NAME,
					lkp.Bank_Loan_Reference_Number AS [Bank_Loan_Reference_Number],
					lkp.MIP_Premium_Payment_Method AS [MIP_Premium_Payment_Method],
					MAX(ISNULL(mpd.REASSRD_CODE,'Uncoded')) AS REASSRD_CODE,
					MAX(ISNULL(mpd.REASSRD_NAME,'Uncoded')) AS REASSRD_NAME,
					MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					MAX(rda.L03) AS L03,
					MAX(rda.L04) AS L04,
					MAX(rda.L05) AS L05,
					MAX(rda.L06) AS L06,
					MAX(rda.L07) AS L07,
					MAX(rda.L08) AS L08,
					MAX(rda.L09) AS L09,
					MAX(rda.GD1) AS GD1
			FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
				LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rda.DIRECT_MSTR_PLCY_OID
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
				INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj        ON aj.old_be_id = rda.JRNL_OID           AND aj.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  ON aam.ACCT_MSTR_CD = (CASE WHEN rda.source_key = 5 THEN 'PSG' WHEN rda.source_key = 6 THEN 'PLB' WHEN rda.source_key = 7 THEN 'PHK' END) + SUBSTRING(rda.TRANS_REF1,11,14) AND aam.end_date = '9999-12-31'
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rda.PART_OID = MAP_PARTICIPANT.BE_ID)
			WHERE rda.source_key IN (5,6,7,18) 
			AND rda.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
			AND aj.JRNL_CD = '1'
			AND rda.GROSS_RI_OID = '486622'
			AND rda.TransDesc IN ('Miscellaneous, debit note','Miscellaneous, Credit note')
			AND  NOT EXISTS (SELECT 1  
			FROM EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
							WHERE pf.source_key IN (5,6,7,18)
						AND pf.DATAGROUP IN ('Miscellaneous') 
							AND rda.TRANS_REF1 = pf.TRANS_REF1 COLLATE DATABASE_DEFAULT
						)
			GROUP BY 
					rda.source_key,
					rda.accounting_period_date,
					rda.TRANS_REF1,
					aoc.ORIG_CURR_CD  ,rda.L01, rda.MBU    ,
					mpd.SECT_CD,    ----new column added 070225
                    mpd.SECT_NAME,   ----new column added 070225
					lkp.Bank_Loan_Reference_Number,
					lkp.MIP_Premium_Payment_Method,
					MAP_PARTICIPANT.PART_CD
			),

			gross_cash AS 
			(
			SELECT 
					rda.MBU,rda.L01,
					rda.accounting_period_date    AS ACCOUNTING_PERIOD_DATE,
					ISNULL(aam.ACCT_MSTR_CD,'-9999') AS ACCOUNT_CODE,
					ISNULL(aam.be_name,'Uncoded') AS ACCOUNT_NAME,
					rda.TRANS_REF1				AS TRANS_REF1,
					aoc.ORIG_CURR_CD				AS ORIGINALCURRENCY,
					rda.CLSD_AMT_ORIG			AS CASH,
					rda.CLSD_AMT_USD				AS CASH_USD,
					(rda.CLSD_AMT_ORIG * rda.RPTCURR1) AS CASH_RPT,
					rda.source_key,
					rda.TRANSACTION_DATE AS TRANSACTION_DATE,
					rda.SettlementDue_DT AS SETTLEMENTDUE_DATE,
					mpd.UW__1 AS [UNDERWRITING YEAR],
					mpd.BRKR_CTRY AS BRKR_CTRY,
					mpd.ASSRD_CTRY AS ASSRD_CTRY,
					rda.L02 AS L02,
					LEFT(rda.L10,3) AS L10,
					@monthEndDate AS MonthEndDate,
					mpd.SECT_CD as PLCY_TYPE,----new column added 070225
                    mpd.SECT_NAME as PLCY_DESC, ----new column added 070225
					mpd.ASSRD_NAME AS ASSURED_NAME,
					lkp.Bank_Loan_Reference_Number AS [Bank_Loan_Reference_Number],
					lkp.MIP_Premium_Payment_Method AS [MIP_Premium_Payment_Method],
					ISNULL(mpd.REASSRD_CODE,'Uncoded') AS REASSRD_CODE,
					ISNULL(mpd.REASSRD_NAME,'Uncoded') AS REASSRD_NAME,
					MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					rda.L03 AS L03,
					rda.L04 AS L04,
					rda.L05 AS L05,
					rda.L06 AS L06,
					rda.L07 AS L07,
					rda.L08 AS L08,
					rda.L09 AS L09,
					rda.GD1 AS GD1
			FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
					LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rda.DIRECT_MSTR_PLCY_OID
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
					INNER JOIN EDW_PREPROD.cognos.att_jrnl AS aj			ON aj.old_be_id = rda.JRNL_OID AND aj.end_date = '9999-12-31'
					INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
					LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  ON aam.ACCT_MSTR_CD = (CASE WHEN rda.source_key = 5 THEN 'PSG' WHEN rda.source_key = 6 THEN 'PLB' WHEN rda.source_key = 7 THEN 'PHK' END) + SUBSTRING(rda.TRANS_REF1,11,14) AND aam.end_date = '9999-12-31'
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rda.PART_OID = MAP_PARTICIPANT.BE_ID)
			WHERE  rda.source_key IN (5,6,7,18)
			AND   rda.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
			AND aj.JRNL_CD = '1'
			AND rda.TransDesc IN ('Payment','Receipt')
			AND rda.GROSS_RI_OID = '486622'
			AND  NOT EXISTS (SELECT 1  
			FROM EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS paaf 
						WHERE paaf.source_key IN (5,6,7,18)
						AND paaf.DATAGROUP IN ('Payments','Receipts') 
						AND rda.TRANS_REF1 =  paaf.TRANS_REF1 COLLATE DATABASE_DEFAULT
						)
       
			),

			allocated AS 
			(
			SELECT                  
					a.TRANSDESC,
					a.TRANS_REF2,
					a.ORIG_CURR_CD,
					SUM(a.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG,
					SUM(a.CLSD_AMT_USD) AS CLSD_AMT_USD,
					SUM(a.CLSD_AMT_RPT) AS CLSD_AMT_RPT
                                                                
			FROM 
			(
							SELECT 
									aoc.ORIG_CURR_CD        AS ORIG_CURR_CD,
									rda.CLSD_AMT_ORIG     AS CLSD_AMT_ORIG,
									rda.CLSD_AMT_USD       AS CLSD_AMT_USD,
									rda.CLSD_AMT_ORIG * rda.RPTCURR1 AS CLSD_AMT_RPT,
									rda.TRANS_REF2                              AS TRANS_REF2,
									rda.TransDesc                    AS TRANSDESC
							FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
															INNER JOIN EDW_PREPROD.dbo.ATT_JRNL AS aj                ON aj.BE_ID = rda.JRNL_OID AND aj.END_DATE ='9999-12-31'
															INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
							WHERE rda.source_key IN (5,6,7,18)
								AND rda.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
								AND aj.JRNL_CD = '2'
								AND rda.TransDesc IN ('Match_Premium & Commission','Match_Claims','Match_Miscellaneous','Match_Receipts','Match_Payments')

							UNION ALL

							SELECT 
									aoc.ORIG_CURR_CD        AS ORIG_CURR_CD,
									rda.CLSD_AMT_ORIG     AS CLSD_AMT_ORIG,
									rda.CLSD_AMT_USD       AS CLSD_AMT_USD,
									rda.CLSD_AMT_ORIG * rda.RPTCURR1 AS CLSD_AMT_RPT,
									rda.TRANS_REF1                              AS TRANS_REF2,
									rda.TransDesc                    AS TRANSDESC
							FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
															INNER JOIN EDW_PREPROD.dbo.ATT_JRNL AS aj                ON aj.BE_ID = rda.JRNL_OID AND aj.END_DATE ='9999-12-31'
															INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
							WHERE rda.source_key IN (5,6,7,18)
								AND rda.accounting_period_date BETWEEN '2015-04-01' AND  @vdt_partition_date
								AND aj.JRNL_CD = '1'
								AND rda.TransDesc IN ('Payment_Claim','Receipt_Claim')

								) a
								GROUP BY a.TRANSDESC,
										 a.TRANS_REF2,
										 a.ORIG_CURR_CD
			)

			,
			policy_data_grosslossses AS 
			(
								SELECT	mpd.PLCY_CD,mpd.BRKR_CD,mpd.BRKR_LEGAL_NM,mpd.INCEPT__1,mpd.EXP__1, mpd.ASSRD_NAME AS ASSURED_NAME,
								ISNULL(mpd.REASSRD_CODE,'Uncoded') AS REASSRD_CODE,ISNULL(mpd.REASSRD_NAME,'Uncoded') AS REASSRD_NAME
								FROM	EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)
									
								WHERE mpd.policy_source = 'PREMIUM' 
																AND mpd.BRANCH_CD = 
																CASE    WHEN ( mpd.source_key = 5) THEN 'SINGAST'
																		WHEN ( mpd.source_key = 6 ) THEN 'LABUAN'
																		WHEN ( mpd.source_key = 7 ) THEN 'HNGKAST'
																		WHEN ( mpd.source_key = 18) THEN 'AUS'
																					END
																AND mpd.PLCY_SECT_CD = 'NOOID'
																AND EXISTS (SELECT 1 FROM gross_claims cc WHERE cc.PLCY_CD = cc.PLCY_CD)
			)

			SELECT  
					pd.source_key,
					pd.MBU,
					pd.L01,
					pd.PLCY_CD,
					IIF(pd.BROKER_CODE = '-9999' , pd.BROKER_CODE,  SUBSTRING(pd.BROKER_CODE,4,12) ) AS BROKER_CODE,
					pd.BROKER_NAME,
			
					pd.INCEPTIONDATE,
					pd.EXPIRYDATE,
					pd.accounting_period_date  AS ACCOUNTING_PERIOD_DATE,
					pd.TRANS_REF1,
					IIF(pd.ACCOUNT_CODE = '-9999' , pd.ACCOUNT_CODE,  SUBSTRING(pd.ACCOUNT_CODE,4,15) ) AS ACCOUNT_CODE,
					pd.ACCOUNT_NAME AS ACCOUNT_NAME,
					
					pd.ORIGINALCURRENCY,
					pd.PREMIUM,
					pd.BROKERAGE,
					pd.COMMISSION,
					CASE WHEN ( pd.source_key = 7  ) THEN ISNULL(pe.HK_TAXES,0) ELSE pd.GST_PREM END AS GST_PREM,
					pd.GST_COMM,
					pd.PREMIUM + pd.BROKERAGE + pd.COMMISSION + pd.GST_PREM + pd.GST_COMM + ISNULL(pe.HK_TAXES,0) AS NET_PREMIUM,
					0 AS GROSS_LOSS_ALAE_PD,
					0 AS CASH,
					ISNULL(ta.CLSD_AMT_ORIG,0)	AS CASH_ALLOCATED,
					ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
					ISNULL(pd.PREMIUM,0) + ISNULL(pd.BROKERAGE,0) + ISNULL(pd.COMMISSION,0) + ISNULL(pd.GST_PREM,0) + ISNULL(pe.HK_TAXES,0) + ISNULL(pd.GST_COMM,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS 
					UNALLOCATED,
					ISNULL(pd.PREMIUMUSD,0) + ISNULL(pd.BROKERAGEUSD,0) + ISNULL(pd.COMMISSIONUSD,0) + ISNULL(pd.GST_PREM_USD,0) + ISNULL(pd.GST_COMM_USD,0)+ ISNULL(ta.CLSD_AMT_USD,0)  AS UNALLOCATED_USD,
					CASE WHEN pd.source_key IN (5,7) THEN ISNULL(pd.PREMIUMRPT,0) + ISNULL(pd.BROKERAGERPT,0) + ISNULL(pd.COMMISSIONRPT,0) +  ISNULL(pd.GST_PREM_RPT,0) + ISNULL(pd.GST_COMM_RPT,0) + ISNULL(HK_TAXES_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
								WHEN pd.source_key IN (6) THEN ISNULL(pd.PREMIUMUSD,0) + ISNULL(pd.BROKERAGEUSD,0) + ISNULL(pd.COMMISSIONUSD,0) + ISNULL(pd.GST_PREM_USD,0) + ISNULL(pd.GST_COMM_USD,0)+ ISNULL(ta.CLSD_AMT_USD,0)
					END  AS UNALLOCATED_RPTCURR,
					
					'Gross Premiums' AS DATAGROUP,
					pd.MonthEndDate,
					pd.PLCY_TYPE,   ----new column added 070225
                    pd.PLCY_DESC,   ----new column added 070225
					pd.[Bank_Loan_Reference_Number],
					pd.[MIP_Premium_Payment_Method],
					pd.ASSURED_NAME,
					pd.REASSRD_CODE,
					pd.REASSRD_NAME,
					pd.Participant_Name_Code,
					pd.L02,pd.L03,pd.L04,pd.L05,pd.L06,pd.L07,pd.L08,pd.L09,pd.L10,
					pd.SETTLEMENTDUE_DATE,
					pd.GD1,pd.BRKR_CTRY,pd.ASSRD_CTRY
			INTO  #LOOKUP_AGEDOUT_PREMIUM_RECEIVABLES
			FROM   gross_premiums pd
                LEFT JOIN premium_extras pe ON pe.TRANS_REF1 = pd.TRANS_REF1
		LEFT JOIN allocated AS ta ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT AND ta.TRANSDESC = 'Match_Premium & Commission'
																	--FORMAT(DATEADD(MONTH,1,CAST(@monthEndDate AS DATETIME)),'yyyy/MM')
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth AND ex.ISOCode = 
																												CASE WHEN ( pd.source_key = 5 ) THEN 'SGD' 
																																				WHEN ( pd.source_key = 6) THEN 'MYR'
																																				WHEN ( pd.source_key = 7  ) THEN 'HKD'
																																				WHEN (pd.source_key = 18 ) THEN 'AUD'
																																				END
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = pd.ORIGINALCURRENCY COLLATE DATABASE_DEFAULT
		WHERE
		ROUND(ISNULL(pd.PREMIUM,0) + ISNULL(pd.BROKERAGE,0) + ISNULL(pd.COMMISSION,0) + ISNULL(pd.GST_PREM,0) + ISNULL(pd.GST_COMM,0) + ISNULL(HK_TAXES,0) + ISNULL(ta.CLSD_AMT_ORIG,0) ,0) != 0

			UNION ALL 

			SELECT  
					pd.source_key,
					pd.MBU,
					pd.L01,
					p.PLCY_CD,
					IIF(p.BRKR_CD = '-9999' , p.BRKR_CD,  SUBSTRING(p.BRKR_CD,4,15) ) AS BROKER_CODE,
					p.BRKR_LEGAL_NM AS BROKER_NAME,
					
					p.INCEPT__1 AS INCEPTIONDATE,
					p.EXP__1 AS EXPIRYDATE,
					pd.accounting_period_date  AS ACCOUNTING_PERIOD_DATE,
					pd.TRANS_REF1,
					IIF(pd.ACCOUNT_CODE = '-9999' , pd.ACCOUNT_CODE,  SUBSTRING(pd.ACCOUNT_CODE,4,15) ) AS ACCOUNT_CODE,
					pd.ACCOUNT_NAME AS ACCOUNT_NAME,
					
					pd.ORIGINALCURRENCY,
					0 AS PREMIUM,
					0 AS BROKERAGE,
					0 AS COMMISSION,
					0 AS GST_PREM,
					0 as GST_COMM,
					0 AS NET_PREMIUM,
					pd.GROSS_LOSS_ALAE_PD AS GROSS_LOSS_ALAE_PD,
					0 AS CASH,
					ISNULL(ta.CLSD_AMT_ORIG,0) AS CASH_ALLOCATED,
					ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
					ISNULL(pd.GROSS_LOSS_ALAE_PD,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED,
					ISNULL(pd.GROSS_LOSS_ALAE_PD_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
					CASE WHEN pd.source_key IN (5,7) THEN ISNULL(pd.GROSS_LOSS_ALAE_PD_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0) 
					WHEN pd.source_key IN (6) THEN ISNULL(pd.GROSS_LOSS_ALAE_PD_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) 
					END  AS UNALLOCATED_RPTCURR,
					
					'Gross Losses' AS DATAGROUP,
					pd.MonthEndDate,
					pd.PLCY_TYPE,    ----new column added 070225
                    pd.PLCY_DESC,     ----new column added 070225
					pd.[Bank_Loan_Reference_Number],
					pd.[MIP_Premium_Payment_Method],
					pd.ASSURED_NAME,
					pd.REASSRD_CODE,
					pd.REASSRD_NAME,
					pd.Participant_Name_Code,
					pd.L02,pd.L03,pd.L04,pd.L05,pd.L06,pd.L07,pd.L08,pd.L09,pd.L10,
					pd.SETTLEMENTDUE_DATE,
					pd.GD1,pd.BRKR_CTRY,pd.ASSRD_CTRY
			FROM   gross_claims pd
			LEFT JOIN allocated AS ta ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT AND ta.TRANSDESC IN ('Match_Claims','Payment_Claim','Receipt_Claim')
					LEFT JOIN policy_data_grosslossses p ON p.PLCY_CD = pd.PLCY_CD COLLATE DATABASE_DEFAULT
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth AND ex.ISOCode = 
																																						CASE WHEN ( pd.source_key = 5 ) THEN 'SGD' 
																																				WHEN ( pd.source_key = 6) THEN 'MYR'
																																				WHEN ( pd.source_key = 7  ) THEN 'HKD'
																																				WHEN (pd.source_key = 18 ) THEN 'AUD'
																																				END
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = pd.ORIGINALCURRENCY COLLATE DATABASE_DEFAULT
			WHERE	
					ROUND ( ISNULL(pd.GROSS_LOSS_ALAE_PD,0) + ISNULL(ta.CLSD_AMT_ORIG,0) ,0 ) != 0	                 

			UNION ALL

			SELECT  
					m.source_key,
					m.MBU,
					m.L01,
					'-9999' AS PLCY_CD,
					'-9999' AS BROKER_CODE,
					'Uncoded' AS BROKER_NAME,
					
					NULL AS INCEPTION_DATE,
					NULL AS EXPIRY_DATE,
					m.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
					m.TRANS_REF1,
					IIF(m.ACCOUNT_CODE = '-9999' , m.ACCOUNT_CODE,  SUBSTRING(m.ACCOUNT_CODE,4,15) ) AS ACCOUNT_CODE,
					m.ACCOUNT_NAME AS ACCOUNT_NAME,
				
					m.ORIG_CURR_CD ,
					0 AS PREMIUM,
					0 AS BROKERAGE,
					0 AS COMMISSION,
						0 AS GST_PREM,
						0 as GST_COMM,
					0 AS NET_PREMIUM,
					0 AS GROSS_LOSS_ALAE_PD,
					m.MISC_CASH				AS CASH,
					ISNULL(a.CLSD_AMT_ORIG,0)	AS CASH_ALLOCATED,
					a.ORIG_CURR_CD				AS CASH_CURRENCY,
					ISNULL(m.MISC_CASH,0) + ISNULL(a.CLSD_AMT_ORIG,0) AS UNALLOCATED,
					ISNULL(m.MISC_CASH_USD,0) + ISNULL(a.CLSD_AMT_USD,0)     AS UNALLOCATED_USD,
					CASE WHEN m.source_key IN (5,7) THEN ISNULL(m.MISC_CASH_RPT,0) + ISNULL(a.CLSD_AMT_RPT,0) 
									WHEN m.source_key IN (6) THEN ISNULL(m.MISC_CASH_USD,0) + ISNULL(a.CLSD_AMT_USD,0)  END	AS UNALLOCATED_RPTCURR,
					
					'Gross Miscellaneous' AS DATAGROUP,
					m.MonthEndDate,
					m.PLCY_TYPE,   ----new column added 070225
                    m.PLCY_DESC,   ----new column added 070225
					m.[Bank_Loan_Reference_Number],
					m.[MIP_Premium_Payment_Method],
					m.ASSURED_NAME,
					m.REASSRD_CODE,
					m.REASSRD_NAME,
					m.Participant_Name_Code,
					m.L02,m.L03,m.L04,m.L05,m.L06,m.L07,m.L08,m.L09,m.L10,
					m.SETTLEMENTDUE_DATE,
					m.GD1,m.BRKR_CTRY,m.ASSRD_CTRY
			FROM   gross_miscellaneous m
		LEFT JOIN allocated a ON a.TRANS_REF2 = m.TRANS_REF1 COLLATE DATABASE_DEFAULT AND a.TRANSDESC IN ('Match_Miscellaneous')
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth AND ex.ISOCode =  
																																			CASE WHEN ( m.source_key = 5 ) THEN 'SGD' 
																																				WHEN ( m.source_key = 6) THEN 'MYR'
																																				WHEN ( m.source_key = 7  ) THEN 'HKD'
																																				WHEN (m.source_key = 18 ) THEN 'AUD'
																																				END
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = m.ORIG_CURR_CD COLLATE DATABASE_DEFAULT
		WHERE
		ROUND( ISNULL(m.MISC_CASH,0) + ISNULL(a.CLSD_AMT_ORIG,0) ,0) != 0	              


			UNION ALL 

			SELECT 
					gc.source_key,
					gc.MBU,
					gc.L01,
					'-9999' AS PLCY_CD,
					'-9999' AS BROKER_CODE,
					'Uncoded' AS BROKER_NAME,
					
					NULL AS INCEPTIONDATE,
					NULL AS EXPIRYDATE,
					gc.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
					gc.TRANS_REF1 AS TRANS_REF1,
					IIF(gc.ACCOUNT_CODE = '-9999' , gc.ACCOUNT_CODE,  SUBSTRING(gc.ACCOUNT_CODE,4,15) ) AS ACCOUNT_CODE,
					gc.ACCOUNT_NAME AS ACCOUNT_NAME,
					
					gc.ORIGINALCURRENCY AS ORIGINALCURRENCY,
					0 AS PREMIUM,
					0 AS COMMISSION,
					0 AS BROKERAGE,
					0 AS GST_PREM,
					0 as GST_COMM,
					0 AS NET_PREMIUM,
					0 AS GROSS_LOSS_ALAE_PD,
					gc.CASH	AS CASH,
					ISNULL(mc.CLSD_AMT_ORIG,0)			AS CASH_ALLOCATED,
					ISNULL(mc.ORIG_CURR_CD,'')	COLLATE DATABASE_DEFAULT	AS CASH_CURRENCY,
					ISNULL(gc.CASH,0) + ISNULL(mc.CLSD_AMT_ORIG,0) AS UNALLOCATED,
					ISNULL(gc.CASH_USD,0) + ISNULL(mc.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
					CASE WHEN gc.source_key IN (5,7) THEN ISNULL(gc.CASH_RPT,0) + ISNULL(mc.CLSD_AMT_RPT,0)
					WHEN gc.source_key IN (6) THEN ISNULL(gc.CASH_USD,0) + ISNULL(mc.CLSD_AMT_USD,0)
					END AS UNALLOCATED_RPTCURR,
					
					'Gross Cash' AS DATAGROUP,
							gc.MonthEndDate,
							gc.PLCY_TYPE,  ----new column added 070225
						    gc.PLCY_DESC,   ----new column added 070225
					gc.[Bank_Loan_Reference_Number],
					gc.[MIP_Premium_Payment_Method],
					gc.ASSURED_NAME,
					gc.REASSRD_CODE,
					gc.REASSRD_NAME,
					gc.Participant_Name_Code,
					gc.L02,gc.L03,gc.L04,gc.L05,gc.L06,gc.L07,gc.L08,gc.L09,gc.L10,
					gc.SETTLEMENTDUE_DATE,
					gc.GD1,gc.BRKR_CTRY,gc.ASSRD_CTRY
			FROM   gross_cash gc
	        LEFT JOIN allocated mc	ON mc.TRANS_REF2 = gc.TRANS_REF1 COLLATE DATABASE_DEFAULT AND mc.TRANSDESC IN ('Match_Receipts','Match_Payments')
   		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth AND ex.ISOCode =  
																																			CASE WHEN ( gc.source_key = 5 ) THEN 'SGD' 
																																				WHEN ( gc.source_key = 6) THEN 'MYR'
																																				WHEN ( gc.source_key = 7  ) THEN 'HKD'
																																				WHEN (gc.source_key = 18 ) THEN 'AUD'
																																			-- WHEN ( #prompt('p_branch','string')#= 'AWAC Brisbane' ) THEN 'AUD'
																																			END
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = gc.ORIGINALCURRENCY COLLATE DATABASE_DEFAULT
		WHERE  ROUND( ISNULL(gc.CASH,0) + ISNULL(mc.CLSD_AMT_ORIG,0) ,0) != 0                
			OPTION(RECOMPILE)
 
			DELETE 
			FROM	[EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECEIVABLES]
			WHERE	MonthEndDate = @monthEndDate


			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECEIVABLES] 
			SELECT * FROM #LOOKUP_AGEDOUT_PREMIUM_RECEIVABLES

				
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

