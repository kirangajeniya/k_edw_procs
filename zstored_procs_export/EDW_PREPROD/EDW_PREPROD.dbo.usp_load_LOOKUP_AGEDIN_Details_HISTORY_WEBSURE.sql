-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGEDIN_Details_HISTORY_WEBSURE



CREATE     PROCEDURE [dbo].[usp_load_LOOKUP_AGEDIN_Details_HISTORY_WEBSURE]
AS
	/*************************************************************************************************************************************
	**	**		Name:	dbo.usp_load_LOOKUP_AGEDIN_Details_HISTORY_WEBSURE
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_AGEDIN_Details_HISTORY.
	
				Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	
	**		26Jul2024	Pratik A.		Initial Version, Created this new SP for [EDW_PREPROD].[dbo].[LOOKUP_AGEDIN_Details_HISTORY] Lookup table creation as a part of SF-182 ticket
	**************************************************************************************************************************************/
	

	SET NOCOUNT ON; 
	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED  ;



			DECLARE 
				@vdtCloseDate DATETIME , 
				@monthEndDate DATETIME, 
				@ASat_period VARCHAR(10),
				@accounting_period_date DATETIME,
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
			DECLARE @vdt_partition_date DATETIME;
 
			SELECT  @vdt_partition_date = current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL'

			SET		@accounting_period_date =  DATEADD(mm, DATEDIFF(m,0,@monthEndDate),0)

			SELECT TOP 1 @ASat_period =  ap.accounting_period_code FROM EDW_PREPROD.dbo.accounting_periods AS ap 
			WHERE ap.accounting_period_date = @vdt_partition_date




			DROP TABLE IF EXISTS #LOOKUP_AGEDIN_Details_HISTORY


			;WITH 
			"MAP_ORIGINAL_CURRENCY0" AS 
				(
				 SELECT * FROM (
								SELECT  OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI GENIUS_CURR_CD_JOIN_CIAI ,
										CASE WHEN CURR_RANK = 1 THEN (ORIG_CURR_CD) ELSE (BE_ID) END COLLATE Latin1_General_CI_AI ORIG_CURR_CD_JOIN_CIAI,
									   BE_ID,[START_DATE] ,
									   END_DATE,
									   ORIG_CURR,
									   ORIG_CURR_NAME,
									   ORIG_CURR_CD,
									   CASE WHEN CURR_RANK = 1 THEN (ORIG_CURR_CD) ELSE (BE_ID) END OLD_ORIG_CURR_CD,	  
									   OLD_ORIG_CURR_CD GENIUS_CURR_CD,     
									   CURR_RANK
								FROM (     SELECT BE_ID,
										   [START_DATE] ,
										   END_DATE,           
										   ORIG_CURR,
										   ORIG_CURR_NAME,
										   ORIG_CURR_CD,
										   OLD_ORIG_CURR_CD ,
										   count(1) OVER (PARTITION BY ORIG_CURR_CD ORDER BY BE_ID DESC) CURR_RANK
									FROM EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY
									WHERE 1 = 1
										  AND END_DATE = '9999-12-31'
								) AS MAP_ORIGINAL_CURRENCY_CTE1
							) AS MAP_ORIGINAL_CURRENCY_CTE2
				), 
			"POLICY_DIRECT1" AS 
				(
				 SELECT  MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
						MAP_POLICY_DIRECT.PLCY COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY2] ,
						MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
						MAP_POLICY_DIRECT.PLCY_SECT_DET COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_DET2] ,
						MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
						MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
						MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS,
						MAP_POLICY_DIRECT.policy_source  COLLATE SQL_Latin1_General_CP1_CI_AS policy_source_CI_AS,
						MAP_POLICY_DIRECT.*  ,LLTOC.SubClass,US_BUSINESS_TYPE,US_BUSINESS_TYPE_FLAG,
						ATT_PLCY_AFFILIATE_EDW.AFFILIATE_GL_T1CODE AS AffiliateGLT1Code,
						ISNULL(ATT_PLCY_DIRECT.MASterAffiliateFlag, 'X') AS MASterAffiliateFlag
				FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW 
												ON ATT_PLCY_AFFILIATE_EDW.PLCY_NBR = MAP_POLICY_DIRECT.PLCY_NBR
			LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_TYPEOFSUBCLASS LLTOC on LLTOC.PLCY_NBR=MAP_POLICY_DIRECT.PLCY_NBR,
			(SELECT MSTR_PLCY_CD,SIF_OIF,MASterAffiliateFlag,US_BUSINESS_TYPE,US_BUSINESS_TYPE_FLAG  FROM  [EDW_PREPROD].dbo.ATT_PLCY_EDW AS ATT_PLCY WHERE ICP IS NOT NULL ) ATT_PLCY_DIRECT
										  WHERE (ATT_PLCY_DIRECT.MSTR_PLCY_CD = MAP_POLICY_DIRECT.MSTR_PLCY_CD)
				), 
	
			"SQ0_qWebsureData" AS 
				(
				SELECT
					"D1"."C0" AS "L01___Entity", 
					"D1"."C1" AS "Policy_Number", 
					"D1"."C2" AS "Original_Currency_Code", 
					"D1"."C3" AS "CashTransactionType", 
					"D1"."C4" AS "Voucher", 
					"D1"."C5" AS "Transaction_Type", 
					"D1"."C6" AS "Query_Type", 
					MIN("D1"."C1") AS "Allocation_Status", 
					SUM("D1"."C7") AS "Allocation_Status1", 
					SUM("D1"."C8") AS "Closed_Amount__Original_", 
					SUM("D1"."C9") AS "Net_Premium__OC_", 
					SUM("D1"."C10") AS "Allocated_Amount__OC_", 
					SUM("D1"."C11") AS "Unallocated__OC_", 
					SUM("D1"."C12") AS "Closed_Amount__USD_", 
					SUM("D1"."C13") AS "Allocated_Amount__USD_", 
					SUM("D1"."C14") AS "Unallocated__USD_",
					"D1"."C15" AS "L02",
					"D1"."C16" AS "L03",
					"D1"."C17" AS "L06",
					"D1"."C18" AS "L10",
					"D1"."C19" AS "GD1",
					"D1"."C20" AS "GD8",
					"D1"."C21" AS "MBU",
					"D1"."C22" AS  MONTHENDDate,
					"D1"."C30" AS "accounting_period_date",
					"D1"."C31" AS "Underwriter_Name",
					"D1"."C32" AS "Inception_Date",
					"D1"."C33" AS "Expiry_Date",
					"D1"."C34" AS "US_BusinessType",
					"D1"."C35" AS "US_BusinessTypeflag",
					"D1"."C36" AS "Payee_Code",
					"D1"."C37" AS "Gross_RI",
					"D1"."C38" AS "Underwriting_Year",
					"D1"."C39" AS "AffiliateGLT1Code",
					"D1"."C40" AS "MASterAffiliateFlag",
					"D1"."C41" AS "Settlement_Due_Date",
					"D1"."C42" AS "Major_A_C_Type",
					"D1"."C43" AS "Participant_Name_Code",
					"D1"."C44" AS "Participant_Name",
					"D1"."C45" AS "FAC/Treaty",
					"D1"."C46" AS "L04",
					"D1"."C47" AS "L05",
					"D1"."C48" AS "L07",
					"D1"."C49" AS "L08",
					"D1"."C50" AS "L09"


				FROM
					(
					SELECT 
						"F_RS_Direct_Account"."L01" AS "C0",
						"POLICY_DIRECT1"."PLCY_NBR" AS "C1", 
						"MAP_ORIGINAL_CURRENCY0"."ORIG_CURR_CD" AS "C2", 
						"F_RS_Direct_Account"."CashTransactionType" AS "C3", 
						"F_RS_Direct_Account"."voucher_reference" AS "C4", 
						CASE 
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								"F_RS_Direct_Account"."CashTransactionType" IN ( 
									'BANK_Aloc' ) AND
								"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'Bank Cash Payment' ) AND
								"F_RS_Direct_Account"."CashTransactionType" IN ( 
									'BANK', 
									'-9999' )
								THEN
									'Allocation'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) )
								THEN
									'Allocation2'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'LEDGER OPENING AMOUNT' )
								THEN
									'Amount'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Profit and Loss' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' )
								THEN
									"ACCOUNT_MASTER"."ACCT_MSTR_CD"
							ELSE 'Uncoded'
						END AS "C5", 
						CASE 
							WHEN 
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Profit and Loss' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' '
								THEN
									'3rd Party'
							WHEN 
								left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' ' AND
								"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
								THEN
									'Premium'
							WHEN 
								left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' ' AND
								"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
								THEN
									'Bank'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' '
								THEN
									'Claim'
							ELSE 'Uncoded'
						END AS "C6", 
						CASE 
							WHEN 
								CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD"
							ELSE 0.0
						END AS "C7", 
						"F_RS_Direct_Account"."CLSD_AMT_ORIG" AS "C8", 
						CASE 
							WHEN 
								CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG"
							ELSE 0.0
						END AS "C9", 
						CASE 
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) ) AND
								"F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
								CASE 
									WHEN 
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'3rd Party'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
										THEN
											'Premium'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
										THEN
											'Bank'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'Claim'
									ELSE 'Uncoded'
								END = '3rd Party'
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG"
							ELSE 0.0
						END AS "C10", 
						CASE 
							WHEN 
								CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG"
							ELSE 0.0
						END + CASE 
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) ) AND
								"F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
								CASE 
									WHEN 
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'3rd Party'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
										THEN
											'Premium'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
										THEN
											'Bank'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'Claim'
									ELSE 'Uncoded'
								END = '3rd Party'
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_ORIG"
							ELSE 0.0
						END AS "C11", 
						"F_RS_Direct_Account"."CLSD_AMT_USD" AS "C12", 
						CASE 
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) ) AND
								"F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
								CASE 
									WHEN 
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'3rd Party'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
										THEN
											'Premium'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
										THEN
											'Bank'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'Claim'
									ELSE 'Uncoded'
								END = '3rd Party'
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD" * -1
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD"
							ELSE 0.0
						END AS "C13", 
						CASE 
							WHEN 
								CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD"
							ELSE 0.0
						END + CASE 
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) ) AND
								"F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
								CASE 
									WHEN 
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'3rd Party'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
										THEN
											'Premium'
									WHEN 
										left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) AND
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' ' AND
										"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
										THEN
											'Bank'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."voucher_reference" > ' '
										THEN
											'Claim'
									ELSE 'Uncoded'
								END = '3rd Party'
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD" * -1
							WHEN 
								NOT ( CASE 
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK_Aloc' ) AND
										"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'Bank Cash Payment' ) AND
										"F_RS_Direct_Account"."CashTransactionType" IN ( 
											'BANK', 
											'-9999' )
										THEN
											'Allocation'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' ) AND
										NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
											'D', 
											'J', 
											'P', 
											'R' ) )
										THEN
											'Allocation2'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Balance Sheet' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'LEDGER OPENING AMOUNT' )
										THEN
											'Amount'
									WHEN 
										"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
											'Profit and Loss' ) AND
										"F_RS_Direct_Account"."cheque_number" IN ( 
											'CASH ALLOCATED AMOUNT' )
										THEN
											"ACCOUNT_MASTER"."ACCT_MSTR_CD"
									ELSE 'Uncoded'
								END IN ( 
									'Amount', 
									'Amount2' ) )
								THEN
									"F_RS_Direct_Account"."CLSD_AMT_USD"
							ELSE 0.0
						END AS "C14",
					"F_RS_Direct_Account"."L02" AS "C15", 
					"F_RS_Direct_Account"."L03" AS "C16", 
					"F_RS_Direct_Account"."L06" AS "C17", 
					"F_RS_Direct_Account"."L10" AS "C18", 
					"F_RS_Direct_Account"."GD1" AS "C19", 
					"F_RS_Direct_Account"."GD8" AS "C20", 
					"F_RS_Direct_Account"."MBU" AS "C21",
					@monTHENDDate  AS "C22",
					"F_RS_Direct_Account"."accounting_period_date" AS "C30",
					"POLICY_DIRECT1".UW_NAME AS "C31",
					"POLICY_DIRECT1".INCEPT__1 AS "C32",
					"POLICY_DIRECT1".EXP__1  AS "C33",
					"POLICY_DIRECT1"."US_BUSINESS_TYPE" AS "C34",
					"POLICY_DIRECT1"."US_BUSINESS_TYPE_FLAG" AS "C35",
					"MAP_PAYEE"."PAYEE_CD" AS "C36",
					"MAP_GROSS_RI"."GROSS_RI_NAME" AS "C37",
					"POLICY_DIRECT1".UW__1 AS "C38",
					"POLICY_DIRECT1"."AffiliateGLT1Code" AS "C39",
					"POLICY_DIRECT1"."MASterAffiliateFlag" AS "C40",
					"F_RS_Direct_Account"."SettlementDue_DT"  as  "C41",
					"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME"  as  "C42",
					"MAP_PARTICIPANT"."PART_CD"  as  "C43",
					"MAP_PARTICIPANT"."PART_NAME"  as  "C44",
					CASE WHEN RI.PLCY_TYPE_NAME IN ( 'FAC Non Proportional', 'Fac Proportional' ) THEN 'F'  
											WHEN RI.PLCY_TYPE_NAME = 'Treaty RI' THEN 'T'
                                       ELSE 'U' END AS "C45",
					"F_RS_Direct_Account"."L04" AS "C46", 
					"F_RS_Direct_Account"."L05" AS "C47", 
					"F_RS_Direct_Account"."L07" AS "C48", 
					"F_RS_Direct_Account"."L08" AS "C49",
					"F_RS_Direct_Account"."L09" AS "C50"

					FROM
						"EDW_PREPROD"."WHSUSR"."RS_DIRECT_ACCOUNT" "F_RS_Direct_Account"
							LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_ACCT_MSTR_EDW" "ACCOUNT_MASTER"
							ON "ACCOUNT_MASTER"."BE_ID" = "F_RS_Direct_Account"."ACCT_MSTR_OID"
								LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY0"
								ON "MAP_ORIGINAL_CURRENCY0"."BE_ID" = "F_RS_Direct_Account"."ORIG_ORIG_CURR_OID"
									LEFT OUTER JOIN "EDW_PREPROD"."dbo"."lookup_time_period" "MAP_TIME_ACCOUNTINGPERIOD"
									ON "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID" = "F_RS_Direct_Account"."ACCOUNTING_PERIOD_MONTH__"
										LEFT OUTER JOIN "POLICY_DIRECT1"
										ON "POLICY_DIRECT1"."BE_ID" = "F_RS_Direct_Account"."DIRECT_MSTR_PLCY_OID"
											LEFT OUTER JOIN  "EDW_PREPROD"."dbo"."MAP_PAYEE_EDW" MAP_PAYEE
											ON ("MAP_PAYEE"."BE_ID" = "F_RS_Direct_Account".PAYEE_OID) AND MAP_PAYEE.END_DATE  =  '9999-12-31'
												LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI MAP_GROSS_RI
												ON ("MAP_GROSS_RI"."BE_ID" = "F_RS_Direct_Account"."GROSS_RI_OID") AND  MAP_GROSS_RI.END_DATE = '9999-12-31'
													LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
													ON ("F_RS_Direct_Account".PART_OID = MAP_PARTICIPANT.BE_ID)
														LEFT OUTER JOIN EDW_PREPROD.DBO.MAP_POLICY_RI RI on RI.BE_ID="F_RS_Direct_Account"."CEDED_MSTR_PLCY_OID"


					WHERE 
						"F_RS_Direct_Account"."source_key" = 11 AND
						"F_RS_Direct_Account"."voucher_reference" > ' ' AND
						CASE 
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								"F_RS_Direct_Account"."CashTransactionType" IN ( 
									'BANK_Aloc' ) AND
								"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'Bank Cash Payment' ) AND
								"F_RS_Direct_Account"."CashTransactionType" IN ( 
									'BANK', 
									'-9999' )
								THEN
									'Allocation'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) )
								THEN
									'Allocation2'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'LEDGER OPENING AMOUNT' )
								THEN
									'Amount'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Profit and Loss' ) AND
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' )
								THEN
									"ACCOUNT_MASTER"."ACCT_MSTR_CD"
							ELSE 'Uncoded'
						END <> 'Uncoded' AND

 				 "MAP_TIME_ACCOUNTINGPERIOD"."YEAR_MONTH" BETWEEN '2015/04' AND @ASat_period 

							AND
						CASE 
							WHEN 
								"F_RS_Direct_Account"."cheque_number" IN ( 
									'CASH ALLOCATED AMOUNT' ) AND
								"F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Profit and Loss' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' '
								THEN
									'3rd Party'
							WHEN 
								left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' ' AND
								"POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
								THEN
									'Premium'
							WHEN 
								left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
									'D', 
									'J', 
									'P', 
									'R' ) AND
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' ' AND
								"POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
								THEN
									'Bank'
							WHEN 
								"ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
									'Balance Sheet' ) AND
								"F_RS_Direct_Account"."voucher_reference" > ' '
								THEN
									'Claim'
							ELSE 'Uncoded'
						END IN ( 
							'Premium', 
							'Claim' )
					) "D1" 
				GROUP BY 
					"D1"."C0", 
					"D1"."C1", 
					"D1"."C2", 
					"D1"."C3", 
					"D1"."C4", 
					"D1"."C5", 
					"D1"."C6",
					"D1"."C15", 
					"D1"."C16", 
					"D1"."C17", 
					"D1"."C18", 
					"D1"."C19", 
					"D1"."C20",
					"D1"."C21",
					"D1"."C22",
					"D1"."C30",
					"D1"."C31",
					"D1"."C32",
					"D1"."C33",
					"D1"."C34",
					"D1"."C35",
					"D1"."C36",
					"D1"."C37",
					"D1"."C38",
					"D1"."C39",
					"D1"."C40",
					"D1"."C41",
					"D1"."C42",
					"D1"."C43",
					"D1"."C44",
					"D1"."C45",
					"D1"."C46",
					"D1"."C47",
					"D1"."C48",
					"D1"."C49",
					"D1"."C50"
				), 
			"RSF_qWebsureData" AS 
				(
				SELECT
					"SQ0_qWebsureData"."L01___Entity" AS "L01___Entity", 
					"SQ0_qWebsureData"."Policy_Number" AS "Policy_Number", 
					"SQ0_qWebsureData"."Original_Currency_Code" AS "Original_Currency_Code", 
					"SQ0_qWebsureData"."CashTransactionType" AS "CashTransactionType", 
					"SQ0_qWebsureData"."Voucher" AS "Voucher", 
					"SQ0_qWebsureData"."Transaction_Type" AS "Transaction_Type", 
					"SQ0_qWebsureData"."Query_Type" AS "Query_Type", 
					"SQ0_qWebsureData"."Closed_Amount__Original_" AS "Closed_Amount__Original_", 
					"SQ0_qWebsureData"."Net_Premium__OC_" AS "Net_Premium__OC_", 
					"SQ0_qWebsureData"."Allocated_Amount__OC_" AS "Allocated_Amount__OC_", 
					"SQ0_qWebsureData"."Unallocated__OC_" AS "Unallocated__OC_", 
					"SQ0_qWebsureData"."Closed_Amount__USD_" AS "Closed_Amount__USD_", 
					"SQ0_qWebsureData"."Allocation_Status1" AS "Net_Premium__USD_", 
					"SQ0_qWebsureData"."Allocated_Amount__USD_" AS "Allocated_Amount__USD_", 
					"SQ0_qWebsureData"."Unallocated__USD_" AS "Unallocated__USD_", 
					SUM("SQ0_qWebsureData"."Unallocated__OC_")
						OVER(
							PARTITION BY
								"SQ0_qWebsureData"."Policy_Number", 
								"SQ0_qWebsureData"."Original_Currency_Code", 
								"SQ0_qWebsureData"."Query_Type"
						) AS "Total_Unallocated_for_Policy", 
					SUM("SQ0_qWebsureData"."Unallocated__OC_")
						OVER(
							PARTITION BY
								"SQ0_qWebsureData"."Policy_Number", 
								"SQ0_qWebsureData"."Original_Currency_Code", 
								"SQ0_qWebsureData"."Query_Type", 
								"SQ0_qWebsureData"."Voucher"
						) AS "Total_Unallocated_for_Voucher", 
					"SQ0_qWebsureData"."Allocation_Status" AS "Allocation_Status1",

					"SQ0_qWebsureData"."L02" AS "L02",
					"SQ0_qWebsureData"."L03" AS "L03",
					"SQ0_qWebsureData"."L06" AS "L06",
					"SQ0_qWebsureData"."L10" AS "L10",
					"SQ0_qWebsureData"."GD1" AS "GD1",
					"SQ0_qWebsureData"."GD8" AS "GD8",
					"SQ0_qWebsureData"."MBU" AS "MBU",
					"SQ0_qWebsureData".MONTHENDDate AS MONTHENDDate,
					"SQ0_qWebsureData"."accounting_period_date" AS "accounting_period_date",
					"SQ0_qWebsureData"."Underwriter_Name" AS "Underwriter_Name",
					"SQ0_qWebsureData"."Inception_Date" AS "Inception_Date",
					"SQ0_qWebsureData"."Expiry_Date" AS "Expiry_Date",
					"SQ0_qWebsureData"."US_BusinessType" AS "US_BusinessType",
					"SQ0_qWebsureData"."US_BusinessTypeflag" AS "US_BusinessTypeflag",
					"SQ0_qWebsureData"."Payee_Code" AS "Payee_Code",
					"SQ0_qWebsureData"."Gross_RI" AS "Gross_RI",
					"SQ0_qWebsureData"."Underwriting_Year" AS "Underwriting_Year",
					"SQ0_qWebsureData"."AffiliateGLT1Code" AS "AffiliateGLT1Code",
					"SQ0_qWebsureData"."MASterAffiliateFlag" AS "MASterAffiliateFlag",
					"SQ0_qWebsureData"."Settlement_Due_Date" AS "Settlement_Due_Date",
					"SQ0_qWebsureData"."Major_A_C_Type" AS "Major_A_C_Type",
					"SQ0_qWebsureData"."Participant_Name_Code" AS "Participant_Name_Code",
					"SQ0_qWebsureData"."Participant_Name" AS "Participant_Name",
					"SQ0_qWebsureData"."FAC/Treaty" AS "FAC/Treaty",
					"SQ0_qWebsureData"."L04" AS "L04",
					"SQ0_qWebsureData"."L05" AS "L05",
					"SQ0_qWebsureData"."L07" AS "L07",
					"SQ0_qWebsureData"."L08" AS "L08",
					"SQ0_qWebsureData"."L09" AS "L09"
				FROM
					"SQ0_qWebsureData"
				)
			SELECT
				"RSF_qWebsureData"."L01___Entity" AS "L01___Entity", 
				"RSF_qWebsureData"."Policy_Number" AS "Policy_Number", 
				"RSF_qWebsureData"."Original_Currency_Code" AS "Original_Currency_Code", 
				CASE 
					WHEN 
						SUM("RSF_qWebsureData"."Unallocated__OC_")
							OVER(
								PARTITION BY
									"RSF_qWebsureData"."Policy_Number", 
									"RSF_qWebsureData"."Original_Currency_Code", 
									"RSF_qWebsureData"."Query_Type"
							) = 0 AND
						"RSF_qWebsureData"."Allocation_Status1" <> 'Uncoded'
						THEN
							'Fully Allocated'
					WHEN 
						SUM("RSF_qWebsureData"."Unallocated__OC_")
							OVER(
								PARTITION BY
									"RSF_qWebsureData"."Policy_Number", 
									"RSF_qWebsureData"."Original_Currency_Code", 
									"RSF_qWebsureData"."Query_Type", 
									"RSF_qWebsureData"."Voucher"
							) = 0 AND
						"RSF_qWebsureData"."Allocation_Status1" = 'Uncoded'
						THEN
							'Fully Allocated'
					WHEN 
						SUM("RSF_qWebsureData"."Unallocated__OC_")
							OVER(
								PARTITION BY
									"RSF_qWebsureData"."Policy_Number", 
									"RSF_qWebsureData"."Original_Currency_Code", 
									"RSF_qWebsureData"."Query_Type"
							) = "RSF_qWebsureData"."Net_Premium__USD_" AND
						"RSF_qWebsureData"."Allocation_Status1" <> 'Uncoded'
						THEN
							'Fully unallocated'
					ELSE 'Partially Allocated'
				END AS "Allocation_Status", 
				"RSF_qWebsureData"."CashTransactionType" AS "CashTransactionType", 
				"RSF_qWebsureData"."Voucher" AS "Voucher", 
				"RSF_qWebsureData"."Transaction_Type" AS "Transaction_Type", 
				"RSF_qWebsureData"."Query_Type" AS "Query_Type", 
				"RSF_qWebsureData"."Closed_Amount__Original_" AS "Closed_Amount__Original_", 
				"RSF_qWebsureData"."Net_Premium__OC_" AS "Net_Premium__OC_", 
				"RSF_qWebsureData"."Allocated_Amount__OC_" AS "Allocated_Amount__OC_", 
				"RSF_qWebsureData"."Unallocated__OC_" AS "Unallocated__OC_", 
				"RSF_qWebsureData"."Closed_Amount__USD_" AS "Closed_Amount__USD_", 
				"RSF_qWebsureData"."Net_Premium__USD_" AS "Net_Premium__USD_", 
				"RSF_qWebsureData"."Allocated_Amount__USD_" AS "Allocated_Amount__USD_", 
				"RSF_qWebsureData"."Unallocated__USD_" AS "Unallocated__USD_", 
				SUM("RSF_qWebsureData"."Unallocated__OC_")
					OVER(
						PARTITION BY
							"RSF_qWebsureData"."Policy_Number", 
							"RSF_qWebsureData"."Original_Currency_Code", 
							"RSF_qWebsureData"."Query_Type"
					) AS "Total_Unallocated_for_Policy", 
				SUM("RSF_qWebsureData"."Unallocated__OC_")
					OVER(
						PARTITION BY
							"RSF_qWebsureData"."Policy_Number", 
							"RSF_qWebsureData"."Original_Currency_Code", 
							"RSF_qWebsureData"."Query_Type", 
							"RSF_qWebsureData"."Voucher"
					) AS "Total_Unallocated_for_Voucher",

					"RSF_qWebsureData"."L02" AS "L02",
					"RSF_qWebsureData"."L03" AS "L03",
					"RSF_qWebsureData"."L06" AS "L06",
					"RSF_qWebsureData"."L10" AS "L10",
					"RSF_qWebsureData"."GD1" AS "GD1",
					"RSF_qWebsureData"."GD8" AS "GD8",
					"RSF_qWebsureData"."MBU" AS "MBU",
					'' AS "Ledger_ID",
					"RSF_qWebsureData".MONTHENDDate AS MonthEndDate,
					"RSF_qWebsureData"."accounting_period_date" AS "accounting_period_date",
					"RSF_qWebsureData"."Underwriter_Name" AS "Underwriter_Name",
					"RSF_qWebsureData"."Inception_Date" AS "Inception_Date",
					"RSF_qWebsureData"."Expiry_Date" AS "Expiry_Date",
					"RSF_qWebsureData"."Gross_RI" AS "Gross_RI",
					CASE 	WHEN (DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) IS null) THEN ('0') 
							WHEN (DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=30) then ('0 - 30') 
							WHEN (DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=31 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=60) THEN ('31 - 60') 
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=61 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=90) then ('61 - 90') 
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=91 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=120) then ('91 - 120') 
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=121 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=150) then ('121 - 150') 
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=151 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=180) then ('151 - 180')
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) >=181 and DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=365) then ('181 - 365') 
							WHEN(DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) <=0) then ('0') 
							ELSE ('365+') END AS "OD days group",
					"RSF_qWebsureData"."Major_A_C_Type" AS "Major_A_C_Type",
					"RSF_qWebsureData"."Participant_Name_Code" AS "Participant_Name_Code",
					"RSF_qWebsureData"."US_BusinessType" AS "US_BusinessType",
					"RSF_qWebsureData"."US_BusinessTypeflag" AS "US_BusinessTypeflag",
					"RSF_qWebsureData"."MASterAffiliateFlag" AS "MASterAffiliateFlag",
					"RSF_qWebsureData"."AffiliateGLT1Code" AS "AffiliateGLT1Code",
					"RSF_qWebsureData"."Payee_Code" AS "Payee_Code",
					"RSF_qWebsureData"."Underwriting_Year" AS "Underwriting_Year",
					"RSF_qWebsureData"."Settlement_Due_Date" AS "Settlement_Due_Date",
					"RSF_qWebsureData"."Participant_Name" AS "Participant_Name",
					"RSF_qWebsureData"."FAC/Treaty" AS "FAC/Treaty",
					CASE  when DATEDIFF( DAY, EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) < 0 
							THEN DATEDIFF( DAY,  EOMONTH("accounting_period_date"), "Settlement_Due_Date" ) * -1 
							ELSE DATEDIFF( DAY,  EOMONTH("accounting_period_date"), "Settlement_Due_Date") * -1   
							end AS "OVERDUEDAYS",					
					"RSF_qWebsureData"."L04" AS "L04",
					"RSF_qWebsureData"."L05" AS "L05",
					"RSF_qWebsureData"."L07" AS "L07",
					"RSF_qWebsureData"."L08" AS "L08",
					"RSF_qWebsureData"."L09" AS "L09"
			INTO #LOOKUP_AGEDIN_Details_HISTORY 
		
			FROM
				"RSF_qWebsureData" 
			WHERE 
				CASE 
					WHEN 
						"RSF_qWebsureData"."Total_Unallocated_for_Policy" = 0 AND
						"RSF_qWebsureData"."Allocation_Status1" <> 'Uncoded'
						THEN
							'Fully Allocated'
					WHEN 
						"RSF_qWebsureData"."Total_Unallocated_for_Voucher" = 0 AND
						"RSF_qWebsureData"."Allocation_Status1" = 'Uncoded'
						THEN
							'Fully Allocated'
					WHEN 
						"RSF_qWebsureData"."Total_Unallocated_for_Policy" = "RSF_qWebsureData"."Net_Premium__USD_" AND
						"RSF_qWebsureData"."Allocation_Status1" <> 'Uncoded'
						THEN
							'Fully unallocated'
					ELSE 'Partially Allocated'
				END <> 'Fully Allocated'
		OPTION(RECOMPILE)

			DELETE 
			FROM	EDW_PREPROD.dbo.LOOKUP_AGEDIN_Details_HISTORY
			WHERE	MonthEndDate = @monthEndDate


			INSERT INTO EDW_PREPROD.dbo.LOOKUP_AGEDIN_Details_HISTORY
			SELECT * FROM #LOOKUP_AGEDIN_Details_HISTORY 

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
