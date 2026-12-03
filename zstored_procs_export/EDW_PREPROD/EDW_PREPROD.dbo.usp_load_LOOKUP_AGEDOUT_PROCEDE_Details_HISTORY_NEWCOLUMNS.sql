-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGEDOUT_PROCEDE_Details_HISTORY_NEWCOLUMNS

CREATE            PROCEDURE  [dbo].[usp_load_LOOKUP_AGEDOUT_PROCEDE_Details_HISTORY_NEWCOLUMNS] -- (@v_source varchar(50))

AS   --[dbo].[usp_load_LOOKUP_AGEDOUT_PROCEDE_Details_HISTORY_NEWCOLUMNS] 'GENIUS'
	/*************************************************************************************************************************************
	**	**		Name:	dbo.usp_load_LOOKUP_AGEDOUT_PROCEDE_Details_HISTORY
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS.
	
				Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		20Jun2025	Somesh M.		Added Transaction Type = 'DEDTAX' to the report on Account 23001 and added new columns.
	**		26Jul2024	Pratik A.		Initial Version, Created this new SP for [EDW_PREPROD].[dbo].[LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS] Lookup table creation as a part of SF-178 ticket
	**************************************************************************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;

		DECLARE @vdtCloseDate DATETIME , 
				@vsAccountingPeriod VARCHAR(10),
				@accountingPeriod VARCHAR(20),
				@PERIOD3 nvarchar(20),				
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





		SELECT	TOP 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END
		WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WHERE today  =  1)
		ORDER	BY CloseDate DESC
 
  		/******************************************************************************************************************
		Determine if it's the Partition day of the current period. 
		*******************************************************************************************************************/
		DECLARE @vdt_partition_date DATETIME
 
		SELECT  @vdt_partition_date = current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL'


		---- =================================== Table build starts


		SET		@monthEndDate = @vdtCloseDate;

		set @PERIOD3 = substring(convert(nvarchar(20), @vdt_partition_date, 101),7,4) + '0'+ substring(convert(nvarchar(20), @vdt_partition_date, 101),1,2)
	--------------------------------------------------------------------------------------------------------------------------------------------------

	--declare @i int, @start int=1, @end int, @v_source varchar(255), @rows int=0
	--drop table if exists #temp_source
	--create table #temp_source(id int identity(1,1), source varchar(50))
	
	--into #temp_source
	--select distinct source_name  from 	insight.dbo.sources where source_name in ('GENIUS')--('GENIUS','WEBSURE','PREMIUM','DRAGON','STEADFAST','OPENBOX')
	----union select  'PREMIUM'

	--select @end=count(id) from #temp_source
	--select @end

	--while (@start<=@end)
	--begin
	
	--select @v_source=source from #temp_source where id=@start 
	
	IF OBJECT_ID('dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS', 'U') IS NOT NULL
BEGIN
   DELETE 	FROM	EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS	WHERE	MonthEndDate = @monthEndDate
END


		--DELETE 	FROM	EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS	WHERE	MonthEndDate = @monthEndDate
;
WITH "SQL1"("Policy_Number", "Assured_Legal_Name", "Account_Code", "Account_Master_Name", "Insurer_Code",/* "Our_Ref",*/ "Branch", "MBU", "L01", "Payee_Name", 
"Product_Department_Name", "Participant_Name", "Risk_Location_State", "Transaction Type Code", "IssuingBranch", "Original_Currency_Code", "TotalUnallocatedAmountUSD", 
"TotalUnallocatedTotalOrig", "allocAmountOrig", "AllocAmountUSD", "Calculated Unallocated Amount (Original)", "Aged 0-30 Days", "Aged 31-60 Days", "Aged 61-90 Days",
"Aged 91-120 Days", "Aged 121-150 Days", "Aged 151-180 Days", "Aged 181-365 Days", "365 - ****** Days ", gd1, gd8, l02, l03, l04, l05, l06, l07, l08, l09, l10,
monthenddate,/* transaction_reference, trans_ref2, auditnumber,*/ pymnt_typ_id, accounting_period_date ,US_BusinessType,US_BusinessTypeflag,AffliliateFlag,AffiliateGLT1Code, payee_code, Underwriting_Year,Settlement_Due_Date
,Underwriter_Name,Inception_Date,Expiry_Date,Major_A_C_Type,Participant_Code--,Gross_RI,[OD days group],Major_A_C_Type,Participant_Code,[FAC/Treaty]

) AS 
    (
    SELECT Policy_Number,
       Assured_Legal_Name,
       Account_Code,
       Account_Master_Name,
       Insurer_Code,
    --   Our_Ref,
       Branch,
       MBU,
       L01,
       Payee_Name,
       Product_Department_Name,
       Participant_Name,
       Risk_Location_State,
       [Transaction Type Code],
       IssuingBranch,
       Original_Currency_Code,
       SUM(ISNULL(TotalUnallocatedAmountUSD, 0)) as TotalUnallocatedAmountUSD,
       SUM(ISNULL(TotalUnallocatedTotalOrig, 0)) as TotalUnallocatedTotalOrig,
       SUM(allocAmountOrig) as allocAmountOrig,
       SUM(AllocAmountUSD) as AllocAmountUSD,
       SUM([Calculated Unallocated Amount (Original)]) AS [Calculated Unallocated Amount (Original)],
       SUM([Aged 0-30 Days]) AS [Aged 0-30 Days],
       SUM([Aged 31-60 Days]) AS [Aged 31-60 Days],
       SUM([Aged 61-90 Days]) AS [Aged 61-90 Days],
       SUM([Aged 91-120 Days]) AS [Aged 91-120 Days],
       SUM([Aged 121-150 Days]) AS [Aged 121-150 Days],
       SUM([Aged 151-180 Days]) AS [Aged 151-180 Days],
       SUM([Aged 181-365 Days]) AS [Aged 181-365 Days],
       SUM([365 - ****** Days ]) AS [365 - ****** Days ],
       GD1,
       GD8,
       L02,
       L03,
       L04,
       L05,
       L06,
       L07,
       L08,
       L09,
       L10,
       MonTHENDDate,
    --   TRANSACTION_REFERENCE,
    --   TRANS_REF2,
    --   AuditNumber,
       PYMNT_TYP_ID,
       accounting_period_date,
	   US_BusinessType,
	   US_BusinessTypeflag,
	   AffliliateFlag,
	   AffiliateGLT1Code,
	   Payee_Code,
	   Underwriting_Year,
	   Settlement_Due_Date,
	   Underwriter_Name,
	   Inception_Date,
	   Expiry_Date,
	  -- Gross_RI,
	   --[OD days group],
	   Major_A_C_Type,
	   Participant_Code
	   --,[FAC/Treaty]
FROM
		(SELECT 
				Policy_Number,
				Assured_Legal_Name,
				Account_Code,
				Account_Master_Name,
				Insurer_Code,
			--	Our_Ref,
				Branch,
				MBU,
				L01,
				Payee_Name,
				Product_Department_Name,
				Participant_Name,
				Risk_Location_State,
				[Transaction Type Code],
				Original_Currency_Code,
				--[OD days group],
				IssuingBranch,
				SUM(ISNULL(TotalUnallocatedAmountUSD,0))  as  TotalUnallocatedAmountUSD,
				SUM(ISNULL(TotalUnallocatedTotalOrig,0))  as  TotalUnallocatedTotalOrig,
				SUM(allocAmountOrig )  as  allocAmountOrig,
				SUM(AllocAmountUSD)  as  AllocAmountUSD,
				SUM([Calculated Unallocated Amount (Original)]) AS [Calculated Unallocated Amount (Original)],
				SUM([Calculated Unallocated Amount (USD)]) AS [Calculated Unallocated Amount (USD)],
				SUM	(CASE when ([OD days group] IN ( '0 - 30') and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)]) 
							ELSE ( 0 ) END) AS [Aged 0-30 Days],
				SUM	(CASE when ([OD days group] IN ( '31 - 60') and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)]) 
							ELSE ( 0 ) END) AS [Aged 31-60 Days],
				SUM	(CASE when ([OD days group] = '61 - 90' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)]) 
							ELSE ( 0 ) END) AS [Aged 61-90 Days],
				SUM	(CASE when ([OD days group] = '91 - 120' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)]) 
							ELSE ( 0 ) END) AS [Aged 91-120 Days],
				SUM (CASE WHEN ([OD days group] = '121 - 150' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)])
	         					ELSE  ( 0 ) END) AS [Aged 121-150 Days],
				SUM	(CASE when ([OD days group] = '151 - 180' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)]) 
							ELSE ( 0 ) END) AS [Aged 151-180 Days],
				SUM (CASE WHEN ([OD days group] = '181 - 365' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)])
							ELSE  ( 0 ) END) AS [Aged 181-365 Days],
				SUM (CASE WHEN ([OD days group] = '365+' and [Transaction Type Code] not in ('CSH','JNL'))
							THEN ([Calculated Unallocated Amount (USD)])
							ELSE  ( 0 ) END) AS [365 - ****** Days ],
				GD1,
				GD8,
				L02,
				L03,
				L04,
				L05,
				L06,
				L07,
				L08,
				L09,
				L10,
				MonTHENDDate,
			--	TRANSACTION_REFERENCE,
			--	TRANS_REF2,
			--	AuditNumber,
				PYMNT_TYP_ID,
				accounting_period_date,
				US_BusinessType,
				US_BusinessTypeflag,
				AffliliateFlag,
				AffiliateGLT1Code,
				Payee_Code,
				Underwriting_Year,
				Settlement_Due_Date,
				Underwriter_Name,
				Inception_Date,
				Expiry_Date,
				--Gross_RI,
				Major_A_C_Type,
				Participant_Code
				--[FAC/Treaty]

			FROM
					(SELECT 
						   Policy_Number,
						   accounts.Assured_Legal_Name  as  Assured_Legal_Name,
						   accounts.Account_Code  as  Account_Code,
						   accounts.Account_Master_Name  as  Account_Master_Name,
						   accounts.Insurer_Code  as  Insurer_Code,
						--   accounts.Transaction_Reference_1  as  Our_Ref,
						   accounts.SIF_OIF_Flag as  SIF_OIF,
						   accounts.UnderwritingYear as  Underwriting_Year,
						   accounts.Payee_Name  as  Payee_Name,
						   accounts.Product_Department_Name  as  Product_Department_Name,
						   accounts.Participant_Code  as  Participant_Code,
						   accounts.Participant_Name  as  Participant_Name,
						   accounts.Risk_Location_State as Risk_Location_State,
						   accounts.Transaction_Type_Code  as  [Transaction Type Code],
						   accounts.Original_Currency_Code  as  Original_Currency_Code,
						   accounts.MBU,
						   accounts.L01,
						   accounts.IssuingBranch,
							Branch,
						   CASE 
								WHEN ([Days O/Due] IS null) THEN ('0') 
								WHEN ([Days O/Due] <=30) then ('0 - 30') 
								WHEN ([Days O/Due] >=31 and [Days O/Due] <=60) THEN ('31 - 60') 
								WHEN([Days O/Due] >=61 and [Days O/Due] <=90) then ('61 - 90') 
								WHEN([Days O/Due] >=91 and [Days O/Due] <=120) then ('91 - 120') 
								WHEN([Days O/Due] >=121 and [Days O/Due] <=150) then ('121 - 150') 
								WHEN([Days O/Due] >=151 and [Days O/Due] <=180) then ('151 - 180')
								WHEN([Days O/Due] >=181 and [Days O/Due] <=365) then ('181 - 365') 
								WHEN([Days O/Due] <=0) then ('0') 
								ELSE ('365+') END AS [OD days group],
						   ISNULL(SUM(accounts.TotalUnallocatedTotalUSD),0)  as  TotalUnallocatedAmountUSD,
						   SUM(ISNULL(accounts.TotalUnallocatedTotalOrig,0))  as  TotalUnallocatedTotalOrig,
						   SUM(accounts.allocAmountOrig )  as  allocAmountOrig,
						   SUM(accounts.AllocAmountUSD)  as  AllocAmountUSD,
						   SUM([Calculated Unallocated Amount (Original)]) AS [Calculated Unallocated Amount (Original)],
						   ISNULL(SUM([Calculated Unallocated Amount (USD)]),0) AS [Calculated Unallocated Amount (USD)],
								GD1,
								GD8,
								L02,
								L03,
								L04,
								L05,
								L06,
								L07,
								L08,
								L09,
								L10,
								MonTHENDDate,
							--	TRANSACTION_REFERENCE,
							--	TRANS_REF2,
							--	AuditNumber,
								PYMNT_TYP_ID,
								accounting_period_date,
								US_BusinessType,
								US_BusinessTypeflag,
								AffliliateFlag,
								AffiliateGLT1Code,
								Payee_Code,
								Settlement_Due_Date,
								Underwriter_Name,
								Inception_Date,
								Expiry_Date,
								--Gross_RI,
								Major_A_C_Type
								--[FAC/Treaty]

							FROM 
								(SELECT distinct 
										Union1.Policy_Number  as  Policy_Number,
										Union1.Acct_Transaction_Insurer_Code  as  Insurer_Code,
									--	Union1.Transaction_Reference_1  as  Transaction_Reference_1,
										Union1.Underwriter_Name  as  Underwriter_Name,
										Union1.Transaction_Type_Code  as  Transaction_Type_Code,
										Union1.Assured_Legal_Name  as  Assured_Legal_Name,
										Union1.Broker_Legal_Name  as  Broker_Legal_Name,
										Union1.Inception_Date  as  Inception_Date,
										Union1.Expiry_Date  as  Expiry_Date,
										Union1.Original_Currency_Code  as  Original_Currency_Code,
										Union1.MBU,
										Union1.L01,
										--Union1.Gross_RI  as  Gross_RI,
										Union1.Payee_Name  as  Payee_Name,
										Union1.Payee_Code  as  Payee_Code,
										Union1.Risk_Location_State  as  Risk_Location_State,
										Union1.Participant_Code  as  Participant_Code,
										Union1.Participant_Name  as  Participant_Name,
										UnallocOrig as  UnallocOrig,
										Union1.Total_Unallocated_Amount__USD_  as  Total_Unallocated_Amount__USD_,
										case when ( Union1.Transaction_Type_Code NOT IN ('CSH','JNL')) then (Union1.UnallocOrig + Union1.Allocation_Amount__Orig_) else 0 end   as TotalUnallocatedTotalOrig,
										case when ( Union1.Transaction_Type_Code NOT IN ('CSH','JNL')) then (Union1.Total_Unallocated_Amount__USD_ + Union1.Allocation_Amount__USD_) else 0 end   as  TotalUnallocatedTotalUSD,
										case when (Union1.Transaction_Type_Code in ('CSH','JNL')) then (Union1.UnallocOrig + Union1.Allocation_Amount__Orig_) else 0 end   as  allocAmountOrig,
										case when (Union1.Transaction_Type_Code in ('CSH','JNL')) then (Union1.Total_Unallocated_Amount__USD_ + Union1.Allocation_Amount__USD_) else 0 end   as  AllocAmountUSD,
										Union1.Allocation_Amount__Orig_  as  Allocation_Amount__Orig_,
										Union1.Allocation_Amount__USD_  as  Allocation_Amount__USD_,
										(Union1.UnallocOrig + Union1.Allocation_Amount__Orig_)  as  [Calculated Unallocated Amount (Original)],
										(Union1.Total_Unallocated_Amount__USD_ + Union1.Allocation_Amount__USD_)  as  [Calculated Unallocated Amount (USD)],
										Union1.Settlement_Due_Date  as  Settlement_Due_Date,
									--	Union1.Transaction_Audit_Number  as  Transaction_Audit_Number,
										Union1.Accounting_Period_Month  as  Accounting_Period_Month,
										Union1.report_date  as  report_date,
										DATEDIFF(day,Union1.Settlement_Due_Date,Union1.report_date)  as  Date_Calc,
										CASE  when DATEDIFF( DAY, Union1.report_date, Union1.Settlement_Due_Date ) < 0 
												THEN DATEDIFF( DAY, Union1.report_date, Union1.Settlement_Due_Date ) * -1 
												ELSE DATEDIFF( DAY, Union1.report_date, Union1.Settlement_Due_Date ) * -1 end  AS [Days O/Due], 

										Union1.Account_Code  as  Account_Code,
										Union1.Account_Master_Name  as  Account_Master_Name,
										Union1.Major_A_C_Type  as  Major_A_C_Type,
										Union1.Entry_Date  as  Entry_Date,
										Union1.Branch  as  Branch,
										Union1.Product_Department_Name,
										Union1.SIF_OIF_Flag,
										Union1.UnderwritingYear,
										IIF(Union1.AffliliateFlag in ( 'A','S') ,AFFILIATE_BRANCH_NAME,TXN_BRCH_NAME) AS IssuingBranch,
										GD1,
										GD8,
										L02,
										L03,
										L04,
										L05,
										L06,
										L07,
										L08,
										L09,
										L10,
										MonTHENDDate,
									--	TRANSACTION_REFERENCE,
									--	TRANS_REF2,
									--	AuditNumber,
										PYMNT_TYP_ID,
										accounting_period_date,
										US_BusinessType,
										US_BusinessTypeflag,
										AffliliateFlag,
										AffiliateGLT1Code
										--[FAC/Treaty]
			 
					FROM 
						  (
			  
						  SELECT 
									 T1.PLCY_NBR  as  Policy_Number,
									 MAP_TXN_INSURER_ACCT.TRANSACTION_INSURER_CODE  as  Acct_Transaction_Insurer_Code,
								--	 RS_Direct_Account.TRANS_REF1  as  Transaction_Reference_1,
									 T1.UW_NAME  as  Underwriter_Name,
									 MAP_TRANSACTION_TYPE.TXN_TYPE_CD  as  Transaction_Type_Code,
									 T1.ASSRD_LEGAL_NM  as  Assured_Legal_Name,
									 T1.BRKR_LEGAL_NM  as  Broker_Legal_Name,
									 T1.INCEPT__1  as  Inception_Date,
									 T1.EXP__1  as  Expiry_Date,
									 MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD  as  Original_Currency_Code,
									 RS_Direct_Account.MBU,
									 RS_Direct_Account.L01,
									 --MAP_GROSS_RI.GROSS_RI_NAME  as  Gross_RI,
									 MAP_PAYEE.PAYEE_NAME  as  Payee_Name,
									 MAP_PAYEE.PAYEE_CD  as  Payee_Code,
									 T1.RISK_LOC_ST_NAME  as  Risk_Location_State,
									 SUM(RS_Direct_Account.TOT_UNALLOCATED_ORIG  )  as  UnallocOrig,
									 SUM(RS_Direct_Account.TOT_UNALLOCATED_USD  )  as  Total_Unallocated_Amount__USD_,
									 0  as  Allocation_Amount__Orig_,
									 0  as  Allocation_Amount__USD_,
									 RS_Direct_Account.SettlementDue_DT  as  Settlement_Due_Date,
								--	 RS_Direct_Account.AuditNumber  as  Transaction_Audit_Number,
									 ((MAP_TIME_ACCOUNTINGPERIOD.YEAR_CODE + '/') + case 
																						WHEN (LEN(MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) = 2) 
																						THEN MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE 
																						ELSE ('0' + MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) end )  as  Accounting_Period_Month,
									 EOMONTH(SUBSTRING( @PERIOD3 ,1 , 4)+'-'+(substring( @PERIOD3, 6 , 2))+'-'+'01') as  report_date,
									 MAP_ACCOUNT_MASTER.ACCT_CD  as  Account_Code,
									 MAP_ACCOUNT_MASTER.ACCT_MSTR_NAME  as  Account_Master_Name,
									 MAP_ACCOUNT_MASTER.MJR_AC_TYPE_NAME  as  Major_A_C_Type,
									 MAP_TIME_ENTRYDATE.K2PERIOD_OF_TIME  as  Entry_Date,
									 MAP_PARTICIPANT.PART_CD  as  Participant_Code,
									 MAP_PARTICIPANT.PART_NAME  as  Participant_Name,
									 MAP_ACCOUNT_MASTER.ACCT_BRCH_NAME  as  Branch,
									 T1.Product_Department_Name,
									 T1.SIF_OIF_Flag,
									 T1.UnderwritingYear,
									 T1.AFFILIATE_BRANCH_NAME,
									 T1.AffliliateFlag,
									 TXN_BRANCH.TXN_BRCH_NAME,
									 RS_Direct_Account.GD1,
									 RS_Direct_Account.GD8,
									 RS_Direct_Account.L02,
									 RS_Direct_Account.L03,
									 RS_Direct_Account.L04,
									 RS_Direct_Account.L05,
									 RS_Direct_Account.L06,
									 RS_Direct_Account.L07,
									 RS_Direct_Account.L08,
									 RS_Direct_Account.L09,
									 RS_Direct_Account.L10,
									 @monTHENDDate AS MonTHENDDate,
								--	 RS_Direct_Account.TRANSACTION_REFERENCE,
								--	 RS_Direct_Account.TRANS_REF2,
								--	 RS_Direct_Account.AuditNumber,
									 RS_Direct_Account.PYMNT_TYP_ID,
									 RS_Direct_Account.accounting_period_date,
									 t1.AffiliateGLT1Code,
									 t1.US_BusinessType,
									 t1.US_BusinessTypeflag
									 --CASE WHEN RI.PLCY_TYPE_NAME IN ( 'FAC Non Proportional', 'Fac Proportional' ) THEN 'F'  
										--	WHEN RI.PLCY_TYPE_NAME = 'Treaty RI' THEN 'T'
          --                             ELSE 'U' END AS [FAC/Treaty]
						   FROM  EDW_PREPROD.WHSUSR.RS_Direct_Account RS_Direct_Account  
						   LEFT OUTER JOIN
									(	SELECT 
											MAP_POLICY_DIRECT.BE_ID  AS  BE_ID,
											MAP_POLICY_DIRECT.RISK_LOC_ST_NAME  AS  RISK_LOC_ST_NAME,
											MAP_POLICY_DIRECT.UW_NAME  AS  UW_NAME,
											MAP_POLICY_DIRECT.BRKR_LEGAL_NM  AS  BRKR_LEGAL_NM,
											MAP_POLICY_DIRECT.ASSRD_LEGAL_NM  AS  ASSRD_LEGAL_NM,
											MAP_POLICY_DIRECT.PLCY_NBR  AS  PLCY_NBR,
											MAP_POLICY_DIRECT.INCEPT__1  AS  INCEPT__1,
											MAP_POLICY_DIRECT.EXP__1  AS  EXP__1,
											MAP_POLICY_DIRECT.PLCY_PROD_DEPT_NAME  AS  Product_Department_Name,
											ATT_PLCY_DIRECT.SIF_OIF  AS  SIF_OIF_Flag,
											MAP_POLICY_DIRECT.UW__1 AS UnderwritingYear,
											ISNULL(ATT_PLCY_DIRECT.MASterAffiliateFlag, 'X') AS AffliliateFlag,
											 ATT_PLCY_AFFILIATE_EDW.AFFILIATE_BRANCH_NAME,
											 ATT_PLCY_DIRECT.US_BUSINESS_TYPE	US_BusinessType,
											 ATT_PLCY_DIRECT.US_BUSINESS_TYPE_FLAG US_BusinessTypeflag,
											 ATT_PLCY_AFFILIATE_EDW.AFFILIATE_GL_T1CODE AffiliateGLT1Code
										  FROM 
												EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT
												LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW 
												ON ATT_PLCY_AFFILIATE_EDW.PLCY_NBR = MAP_POLICY_DIRECT.PLCY_NBR ,
										  (SELECT MSTR_PLCY_CD,SIF_OIF,MASterAffiliateFlag, US_BUSINESS_TYPE,US_BUSINESS_TYPE_FLAG  FROM  [EDW_PREPROD].dbo.ATT_PLCY_EDW AS ATT_PLCY WHERE ICP IS NOT NULL ) ATT_PLCY_DIRECT
										  WHERE (ATT_PLCY_DIRECT.MSTR_PLCY_CD = MAP_POLICY_DIRECT.MSTR_PLCY_CD)
									) T1  ON (T1.BE_ID = RS_Direct_Account.DIRECT_MSTR_PLCY_OID)
							LEFT OUTER JOIN (SELECT DISTINCT BE_ID,TXN_BRCH_NAME FROM [EDW_PREPROD].DBO.MAP_TRX_BRCH BRANCH_TRANSACTION 
							WHERE TXN_BRCH_NAME NOT IN ('Not classified at this LEVEL', 'Uncoded') AND BRANCH_TRANSACTION.END_DATE = '9999-12-31') TXN_BRANCH
							ON (TXN_BRANCH.BE_ID = RS_Direct_Account.TXN_BRCH_OID) 
							LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_TRANSACTION_INSURER" "MAP_TXN_INSURER_ACCT"
							ON (MAP_TXN_INSURER_ACCT.BE_ID = RS_Direct_Account.TRANSACTION_INSURER_OID) AND  "MAP_TXN_INSURER_ACCT"."END_DATE" = '9999-12-31'
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MAP_TRANSACTION_TYPE
							ON (MAP_TRANSACTION_TYPE.BE_ID = RS_Direct_Account.TXN_TYPE_OID) AND MAP_TRANSACTION_TYPE.END_DATE = '9999-12-31'
							LEFT OUTER JOIN  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY 
							ON (MAP_ORIGINAL_CURRENCY.BE_ID = RS_Direct_Account.ORIG_ORIG_CURR_OID) AND MAP_ORIGINAL_CURRENCY.END_DATE = '9999-12-31'
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI MAP_GROSS_RI
							ON (MAP_GROSS_RI.BE_ID = RS_Direct_Account.GROSS_RI_OID) AND  MAP_GROSS_RI.END_DATE = '9999-12-31'
							LEFT OUTER JOIN  EDW_PREPROD.dbo.MAP_PAYEE_EDW MAP_PAYEE
							ON (MAP_PAYEE.BE_ID = RS_Direct_Account.PAYEE_OID) AND MAP_PAYEE.END_DATE  =  '9999-12-31'
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_TIME_ACCOUNTINGPERIOD
							ON (MAP_TIME_ACCOUNTINGPERIOD.BE_ID = RS_Direct_Account.ACCOUNTING_PERIOD_MONTH__) 
							AND MAP_TIME_ACCOUNTINGPERIOD.DAY_ = '$NOOID' 
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW MAP_ACCOUNT_MASTER
							ON (MAP_ACCOUNT_MASTER.BE_ID = RS_Direct_Account.ACCT_MSTR_OID) AND MAP_ACCOUNT_MASTER.end_date =  '9999-12-31'
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_TIME_ENTRYDATE
							ON (MAP_TIME_ENTRYDATE.BE_ID = RS_Direct_Account.ENTRY_DATE_DAY__OID)
							AND  MAP_TIME_ENTRYDATE.DAY_ <> '$NOOID'  
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
							ON (RS_Direct_Account.PART_OID = MAP_PARTICIPANT.BE_ID)
							LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
							LEFT OUTER JOIN [EDW_PREPROD].DBO.MAP_POLICY_RI RI on RI.BE_ID=RS_Direct_Account.CEDED_MSTR_PLCY_OID
						   WHERE 
								  RS_Direct_Account.GD1 IN ('GENIUS','WEBSURE','PREMIUM','DRAGON','STEADFAST','OPENBOX') 
								   --RS_Direct_Account.GD1 =@v_source
								AND
								 (MAP_ACCOUNT_MASTER.MJR_AC_TYPE_NAME <> 'Profit and Loss')  
								AND (NOT (MAP_ACCOUNT_MASTER.ACCT_CD IN ('AWACONAW','LEXN0001','WOFF'))) 
								AND 
								RS_Direct_Account.accounting_period_date <= @vdt_partition_date
							 
								 AND RS_Direct_Account.TOT_UNALLOCATED_USD != 0  
								 AND (MAP_ACCOUNT_MASTER.MNR_AC_TYPE_NAME = 'Reinsurer')  
								 AND (RS_Direct_Account.AuditNumber like 'TRI%')
								 AND ISNULL(RS_Direct_Account.is_procede,0) = 1
								
					
						   GROUP BY 
								 T1.PLCY_NBR,
								 MAP_TXN_INSURER_ACCT.TRANSACTION_INSURER_CODE,
							--	 RS_Direct_Account.TRANS_REF1,
								 T1.UW_NAME,
								  MAP_TRANSACTION_TYPE.TXN_TYPE_CD,
								 T1.ASSRD_LEGAL_NM,
								 T1.BRKR_LEGAL_NM,
								 T1.INCEPT__1,
								 T1.EXP__1,
								 MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD,
								 RS_Direct_Account.MBU,
								 RS_Direct_Account.L01, 
								 MAP_PAYEE.PAYEE_NAME,
								 MAP_PAYEE.PAYEE_CD,
								 T1.RISK_LOC_ST_NAME,
								 RS_Direct_Account.SettlementDue_DT,
							--	 RS_Direct_Account.AuditNumber,
								  MAP_GROSS_RI.GROSS_RI_NAME,
								 ((MAP_TIME_ACCOUNTINGPERIOD.YEAR_CODE + '/') + CASE 
																				WHEN (LEN(MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) = 2) 
																				THEN MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE ELSE ('0' + MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) END ),
								 MAP_ACCOUNT_MASTER.ACCT_CD,
								 MAP_ACCOUNT_MASTER.ACCT_MSTR_NAME,
								 MAP_ACCOUNT_MASTER.MJR_AC_TYPE_NAME,
								 MAP_TIME_ENTRYDATE.K2PERIOD_OF_TIME,
								 MAP_PARTICIPANT.PART_CD,
								 MAP_PARTICIPANT.PART_NAME,
								 MAP_ACCOUNT_MASTER.ACCT_BRCH_NAME,
								 T1.Product_Department_Name,
								 T1.SIF_OIF_Flag,
								 T1.UnderwritingYear,
								 T1.AFFILIATE_BRANCH_NAME,
								 T1.AffliliateFlag,
								 TXN_BRANCH.TXN_BRCH_NAME,
								  RS_Direct_Account.GD1,
								  RS_Direct_Account.GD8,
								  RS_Direct_Account.L02,
								  RS_Direct_Account.L03,
								  RS_Direct_Account.L04,
								  RS_Direct_Account.L05,
								  RS_Direct_Account.L06,
								  RS_Direct_Account.L07,
								  RS_Direct_Account.L08,
								  RS_Direct_Account.L09,
								  RS_Direct_Account.L10,
							--	  RS_Direct_Account.TRANSACTION_REFERENCE,
							--	  RS_Direct_Account.TRANS_REF2,
							--	  RS_Direct_Account.AuditNumber,
								  RS_Direct_Account.PYMNT_TYP_ID,
								  RS_Direct_Account.accounting_period_date,
								  t1.AffiliateGLT1Code,
								  t1.US_BusinessType,
								  t1.US_BusinessTypeflag,
								  RI.PLCY_TYPE_NAME
			

	)Union1

)accounts
WHERE accounts.Transaction_Type_Code IN ('CLM','LAE','CED','WP','DEDTAX')  ----added DEDTAX
 GROUP BY
		accounts.Account_Code  ,
		accounts.Account_Master_Name  ,
		accounts.Insurer_Code ,
	--	accounts.Transaction_Reference_1  ,
		accounts.SIF_OIF_Flag,
		accounts.UnderwritingYear,
		accounts.Payee_Name  ,
		accounts.Product_Department_Name  ,
		accounts.Risk_Location_State,
		accounts.Participant_Code  ,
		accounts.Participant_Name ,
		accounts.Transaction_Type_Code  ,
		accounts.Original_Currency_Code  ,
		accounts.MBU,
		accounts.L01,
		[Days O/Due],
		Branch,
		Policy_Number,
		accounts.Assured_Legal_Name,
		IssuingBranch,
		GD1,
		GD8,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		MonTHENDDate,
	--	TRANSACTION_REFERENCE,
	--	TRANS_REF2,
	--	AuditNumber,
		PYMNT_TYP_ID,
		accounting_period_date,
		US_BusinessType,
		US_BusinessTypeflag,
		AffliliateFlag,
		AffiliateGLT1Code,
		Payee_Code,
		Settlement_Due_Date,
		Underwriter_Name,
		Inception_Date,
		Expiry_Date,
		--Gross_RI,
		Major_A_C_Type
		--[FAC/Treaty]
)Aged

GROUP BY
		Assured_Legal_Name,
		Account_Code,
		Account_Master_Name,
		Insurer_Code,
	--	Our_Ref,
		Branch,
		Payee_Name,
		Product_Department_Name,
		Participant_Name,
		Risk_Location_State,
		Policy_Number,
		[Transaction Type Code],
		Original_Currency_Code,
		MBU,
		L01,
		[OD days group],
		IssuingBranch,
		GD1,
		GD8,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		MonTHENDDate,
	--	TRANSACTION_REFERENCE,
	--	TRANS_REF2,
	--	AuditNumber,
		PYMNT_TYP_ID,
		accounting_period_date,
		US_BusinessType,
		US_BusinessTypeflag,
		AffliliateFlag,
		AffiliateGLT1Code,
		Payee_Code,
		Underwriting_Year,
		Settlement_Due_Date
		,Underwriter_Name
		,Inception_Date
		,Expiry_Date
		--,Gross_RI
		,Major_A_C_Type
		,Participant_Code
		--,[FAC/Treaty]
HAVING SUM([Calculated Unallocated Amount (USD)]) <> 0 OR SUM([Calculated Unallocated Amount (Original)]) <> 0
	   
)DebtOut
GROUP BY
		Policy_Number,
			Assured_Legal_Name,
		Account_Code,
		Account_Master_Name,
		Insurer_Code,
	--	Our_Ref,
		Branch,
		Payee_Name,
		Product_Department_Name,
		Participant_Name,
		Risk_Location_State,
		[Transaction Type Code],
		Original_Currency_Code,
		MBU,L01,
		IssuingBranch,
		GD1,
		GD8,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		MonTHENDDate,
	--	TRANSACTION_REFERENCE,
	--	TRANS_REF2,
	--	AuditNumber,
		PYMNT_TYP_ID,
		accounting_period_date,US_BusinessType,US_BusinessTypeflag,AffliliateFlag,AffiliateGLT1Code, payee_code, Underwriting_Year,Settlement_Due_Date
		,Underwriter_Name
		,Inception_Date
		,Expiry_Date
		--,Gross_RI
		--,[OD days group]
		,Major_A_C_Type
		,Participant_Code
		--,[FAC/Treaty]
    ), 
"main" AS 
    (
    SELECT

        "D1"."C0" AS "MBU", 
        "D1"."C1" AS "L01", 
        "D1"."C2" AS "Policy_Number", 
        "D1"."C3" AS "Account_Code", 
        "D1"."C4" AS "Assured_Legal_Name", 
        "D1"."Account_Master_Name" AS "Account_Master_Name", 
        "D1"."C6" AS "Insurer_Code", 
    --    "D1"."C7" AS "Our_Ref", 
        "D1"."C8" AS "Branch", 
        "D1"."Product_Department_Name" AS "Product_Department_Name", 
        "D1"."C10" AS "Payee_Name", 
        "D1"."C11" AS "Participant_Name", 
        "D1"."C12" AS "Transaction Type Code", 
        "D1"."C13" AS "Risk_Location_State", 
        "D1"."C14" AS "IssuingBranch", 
        "D1"."C15" AS "C16", 
        SUM("D1"."unallocated_USD") AS "unallocated_USD", 
        SUM("D1"."C20") AS "C18", 
        SUM("D1"."C21") AS "allocAmountOrig", 
        SUM("D1"."C22") AS "AllocAmountUSD", 
        SUM("D1"."Calculated Unallocated Amount (Original)") AS "Calculated Unallocated Amount (Original)", 
        SUM("D1"."C24") AS "Aged_0_30_Days", 
        SUM("D1"."C25") AS "Aged_31_60_Days", 
        SUM("D1"."C26") AS "Aged_61_90_Days", 
        SUM("D1"."C27") AS "Aged_91_120_Days", 
        SUM("D1"."C28") AS "Aged_121_150_Days", 
        SUM("D1"."C29") AS "Aged_151_180_Days", 
        SUM("D1"."C30") AS "Aged_181_365_Days", 
        SUM("D1"."365 - ****** Days") AS "365 - ****** Days", 
        "D1"."C16" AS "Period_End_Date", 
        "D1"."C17" AS "Year0", 
        "D1"."C18" AS "Month0",
		"D1"."C41" AS GD1,
		"D1"."C42" AS GD8,
		"D1"."C43" AS L02,
		"D1"."C44" AS L03,
		"D1"."C45" AS L04,
		"D1"."C46" AS L05,
		"D1"."C47" AS L06,
		"D1"."C48" AS L07,
		"D1"."C49" AS L08,
		"D1"."C50" AS L09,
		"D1"."C51" AS L10,
		"D1"."C52" AS MonTHENDDate,
	--	"D1"."C71" AS TRANSACTION_REFERENCE,
	--	"D1"."C72" AS TRANS_REF2,
	--	"D1"."C73" AS AuditNumber,
		"D1"."C74" AS PYMNT_TYP_ID,
		"D1"."C75" AS accounting_period_date,
		"D1"."C76" AS US_BusinessType,
		"D1"."C77" AS US_BusinessTypeflag,
		"D1"."C78" AS AffliliateFlag,
		"D1"."C79" AS AffiliateGLT1Code,
		"D1"."C80" AS payee_code,
		"D1"."C81" AS Underwriting_Year,
		"D1"."C82" AS Settlement_Due_Date
		,"D1"."C83" AS Underwriter_Name
		,"D1"."C84" AS Inception_Date
		,"D1"."C85" AS Expiry_Date
		--,"D1"."C86" AS Gross_RI
		--,"D1"."C87" AS [OD days group]
		,"D1"."C88" AS Major_A_C_Type
		,"D1"."C89" AS Participant_Code
		--,"D1"."C90" AS [FAC/Treaty]
    FROM
        (
        SELECT

           "SQL1"."MBU" AS "C0", 
            "SQL1"."L01" AS "C1", 
            "SQL1"."Policy_Number" AS "C2", 
            "SQL1"."Account_Code" AS "C3", 
            "SQL1"."Assured_Legal_Name" AS "C4", 
            "SQL1"."Account_Master_Name" AS "Account_Master_Name", 
            "SQL1"."Insurer_Code" AS "C6", 
        --    "SQL1"."Our_Ref" AS "C7", 
            "SQL1"."Branch" AS "C8", 
            "SQL1"."Product_Department_Name" AS "Product_Department_Name", 
            "SQL1"."Payee_Name" AS "C10", 
            "SQL1"."Participant_Name" AS "C11", 
            "SQL1"."Transaction Type Code" AS "C12", 
            "SQL1"."Risk_Location_State" AS "C13", 
            "SQL1"."IssuingBranch" AS "C14", 
            "SQL1"."Original_Currency_Code" AS "C15", 
            DATEADD(DAY, -1, DATEADD(MONTH, 1, DATEADD(DAY, -DAY(CAST(((CAST(LEFT(@PERIOD3, 4) AS VARCHAR(4)) + CAST(Right(@PERIOD3, 2) AS VARCHAR(2))) + '01') AS DATE)) + 1, CAST(((CAST(LEFT(@PERIOD3, 4) AS VARCHAR(4)) + CAST(Right(@PERIOD3, 2) AS VARCHAR(2))) + '01') AS DATE)))) AS "C16", 
            CAST(LEFT(@PERIOD3, 4) AS VARCHAR(4)) AS "C17", 
            CAST(Right(@PERIOD3, 2) AS VARCHAR(2)) AS "C18", 
            "SQL1"."TotalUnallocatedAmountUSD" AS "unallocated_USD", 
            "SQL1"."TotalUnallocatedTotalOrig" AS "C20", 
            "SQL1"."allocAmountOrig" AS "C21", 
            "SQL1"."AllocAmountUSD" AS "C22", 
            "SQL1"."Calculated Unallocated Amount (Original)" AS "Calculated Unallocated Amount (Original)", 
            "SQL1"."Aged 0-30 Days" AS "C24", 
            "SQL1"."Aged 31-60 Days" AS "C25", 
            "SQL1"."Aged 61-90 Days" AS "C26", 
            "SQL1"."Aged 91-120 Days" AS "C27", 
            "SQL1"."Aged 121-150 Days" AS "C28", 
            "SQL1"."Aged 151-180 Days" AS "C29", 
            "SQL1"."Aged 181-365 Days" AS "C30", 
            "SQL1"."365 - ****** Days" AS "365 - ****** Days",
			"SQL1"."GD1" AS "C41",
			"SQL1"."GD8" AS "C42",
			"SQL1"."L02" AS "C43",
			"SQL1"."L03" AS "C44",
			"SQL1"."L04" AS "C45",
			"SQL1"."L05" AS "C46",
			"SQL1"."L06" AS "C47",
			"SQL1"."L07" AS "C48",
			"SQL1"."L08" AS "C49",
			"SQL1"."L09" AS "C50",
			"SQL1"."L10" AS "C51",
			"SQL1"."MonTHENDDate" AS "C52",
		--	"SQL1"."TRANSACTION_REFERENCE" AS "C71",
		--	"SQL1"."TRANS_REF2" AS "C72",
		--	"SQL1"."AuditNumber" AS "C73",
			"SQL1"."PYMNT_TYP_ID"  AS "C74",
			"SQL1"."accounting_period_date" AS "C75",
			"SQL1"."US_BusinessType" AS "C76",
			"SQL1"."US_BusinessTypeflag" AS "C77",
			"SQL1"."AffliliateFlag" AS "C78",
			"SQL1"."AffiliateGLT1Code" AS "C79",
			"SQL1"."payee_code" AS "C80",
			"SQL1"."Underwriting_Year" AS "C81",
			"SQL1"."Settlement_Due_Date" AS "C82"
			,"SQL1".Underwriter_Name AS "C83"
			,"SQL1".Inception_Date AS "C84"
			,"SQL1".Expiry_Date AS "C85"
			--,"SQL1".Gross_RI AS "C86"
			--,"SQL1".[OD days group] AS "C87"
			,"SQL1".Major_A_C_Type AS "C88"
			,"SQL1".Participant_Code AS "C89"
			--,"SQL1".[FAC/Treaty] AS "C90"
        FROM
            "SQL1"
        ) "D1" 
    GROUP BY 
        "D1"."C0", 
        "D1"."C1", 
        "D1"."C2", 
        "D1"."C3", 
        "D1"."C4", 
        "D1"."Account_Master_Name", 
        "D1"."C6", 
    --    "D1"."C7", 
        "D1"."C8", 
        "D1"."Product_Department_Name", 
        "D1"."C10", 
        "D1"."C11", 
        "D1"."C12", 
        "D1"."C13", 
        "D1"."C14", 
        "D1"."C15", 
        "D1"."C16", 
        "D1"."C17", 
        "D1"."C18",
		"D1"."C41",
		"D1"."C42",
		"D1"."C43",
		"D1"."C44",
		"D1"."C45",
		"D1"."C46",
		"D1"."C47",
		"D1"."C48",
		"D1"."C49",
		"D1"."C50",
		"D1"."C51",
		"D1"."C52",
	--	"D1"."C71",
	--	"D1"."C72",
	--	"D1"."C73",
		"D1"."C74",
		"D1"."C75",
		"D1"."C76",
		"D1"."C77",
		"D1"."C78",
		"D1"."C79",
		"D1"."C80",
		"D1"."C81",
		"D1"."C82",
		"D1"."C83",
		"D1"."C84",
		"D1"."C85",
		--"D1"."C86",
		--"D1"."C87",
		"D1"."C88",
		"D1"."C89"
		--"D1"."C90"
    )
	,

"RSF_Display" AS 
    (
----INSERT INTO EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS  WITH (TABLOCK)
--MBU,L01,Account,Ledger_ID,Currency,Journal_Type,unallocated_USD,unallocated_OC,Period_End_Date,allocAmountOrig,AllocAmountUSD,
--[Calculated Unallocated Amount (Original)],[Aged 0-30 Days],[Aged 31-60 Days],[Aged 61-90 Days],[Aged 91-120 Days],	[Aged 121-150 Days],[Aged 151-180 Days],[Aged 181-365 Days],
--[365 - ****** Days],GD1,GD8,L02,L03,L04,L05,L06,L07,L08,L09,L10,MonthEndDate,Policy_Number,Assured_Legal_Name,Account_Master_Name,Insurer_Code,Branch,
--Product_Department_Name,Payee_Name,Participant_Name,[Transaction Type Code],Risk_Location_State,IssuingBranch,/*TRANSACTION_REFERENCE,TRANS_REF2,AuditNumber,*/
--PYMNT_TYP_ID,accounting_period_date,US_BUSINESS_TYPE,US_BUSINESS_TYPE_FLAG,AffliliateFlag,AFFILIATE_GL_T1CODE,payee_code,Underwriting_Year,
--Settlement_Due_Date,Underwriter_Name,Inception_Date,Expiry_Date,Major_A_C_Type,Participant_Code--,Gross_RI,[OD days group],Major_A_C_Type,Participant_Code,[FAC/Treaty]

--)
    SELECT
		"D1"."C67" AS "MBU", 
        "D1"."C0" AS "L01", 
        "D1"."C1" AS "Account", 
        'A' AS "Ledger_ID", 
        "D1"."C2" AS "Currency", 
        "D1"."C3" AS "Journal_Type", 
        SUM("D1"."unallocated_USD") AS "unallocated_USD", 
        SUM("D1"."C5") AS "unallocated_OC", 
        "D1"."C4" AS "Period_End_Date",
		SUM("D1"."C21") AS "allocAmountOrig",
		SUM("D1"."C22") AS "AllocAmountUSD", 
		SUM("D1"."C23") AS "Calculated Unallocated Amount (Original)", 
		SUM("D1"."C24") AS "Aged 0-30 Days", 
		SUM("D1"."C25") AS "Aged 31-60 Days", 
		SUM("D1"."C26") AS "Aged 61-90 Days", 
		SUM("D1"."C27") AS "Aged 91-120 Days", 
		SUM("D1"."C28") AS "Aged 121-150 Days", 
		SUM("D1"."C29") AS "Aged 151-180 Days", 
		SUM("D1"."C30") AS "Aged 181-365 Days", 
		SUM("D1"."365 - ****** Days") AS "365 - ****** Days",
		"D1"."C41" AS GD1,
		"D1"."C42" AS GD8,
		"D1"."C43" AS L02,
		"D1"."C44" AS L03,
		"D1"."C45" AS L04,
		"D1"."C46" AS L05,
		"D1"."C47" AS L06,
		"D1"."C48" AS L07,
		"D1"."C49" AS L08,
		"D1"."C50" AS L09,
		"D1"."C51" AS L10,
		"D1"."C52" AS MonTHENDDate,
		"D1"."C53" AS "Policy_Number", 
		"D1"."C54" AS "Assured_Legal_Name", 
		"D1"."Account_Master_Name" AS "Account_Master_Name", 
		"D1"."C56" AS "Insurer_Code", 
	--	"D1"."C57" AS "Our_Ref", 
		"D1"."C58" AS "Branch", 
		"D1"."Product_Department_Name" AS "Product_Department_Name", 
		"D1"."C60" AS "Payee_Name" , 
		"D1"."C61" AS "Participant_Name" , 
		"D1"."C62" AS "Transaction Type Code" , 
		"D1"."C63" AS "Risk_Location_State" , 
		"D1"."C64" AS "IssuingBranch",
	--	"D1"."C71" AS TRANSACTION_REFERENCE,
	--	"D1"."C72" AS TRANS_REF2,
	--	"D1"."C73" AS AuditNumber,
		"D1"."C74" AS PYMNT_TYP_ID,
		"D1"."C75" AS accounting_period_date,
		"D1"."C76" AS US_BusinessType,
		"D1"."C77" AS US_BusinessTypeflag,
		"D1"."C78" AS AffliliateFlag,
		"D1"."C79" AS AffiliateGLT1Code,
		"D1"."C80" AS payee_code,
		"D1"."C81" AS Underwriting_Year,
		"D1"."C82" AS Settlement_Due_Date,
		"D1"."C83" AS Underwriter_Name,
		"D1"."C84" AS Inception_Date,
		"D1"."C85" AS Expiry_Date,
		--"D1"."C86" AS Gross_RI,
		--"D1"."C87" AS [OD days group],
		"D1"."C88" AS Major_A_C_Type,
		"D1"."C89" AS Participant_Code
		--"D1"."C90" AS [FAC/Treaty]
		 --INTO EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS  WITH (TABLOCK)
    FROM
        (
        SELECT
            CASE "main"."L01"
                WHEN 'DCI' THEN 'USP'
                WHEN 'DCS' THEN 'USP'
                WHEN 'DPR' THEN 'USP'
                ELSE "main"."L01"
            END AS "C0", 
            CASE "main"."Transaction Type Code"
                WHEN 'LAE' THEN '14051'
                WHEN 'CLM' THEN '14003'
                WHEN 'WP' THEN '23001'
                WHEN 'CED' THEN '23001'
				WHEN 'DEDTAX' THEN '23001'----added DEDTAX
				WHEN 'JNL' THEN 'Journal'
                ELSE 'N/A'
            END AS "C1", 
            "main"."C16" AS "C2", 
            CASE 
                WHEN 
                    CASE "main"."Transaction Type Code"
                        WHEN 'LAE' THEN '14051'
                        WHEN 'CLM' THEN '14003'
                        WHEN 'WP' THEN '23001'
                        WHEN 'CED' THEN '23001'
						WHEN 'DEDTAX' THEN '23001'----added DEDTAX
						WHEN 'JNL' THEN 'Journal'
                        ELSE 'N/A'
                    END = '23001'
                    THEN
                        ''
                ELSE 'FEED'
            END AS "C3", 
		    "main"."C18" AS "C5",
			 "main"."unallocated_USD" AS "unallocated_USD",
            "main"."Period_End_Date" AS "C4", 
            "main"."allocAmountOrig" AS "C21", 
            "main"."AllocAmountUSD" AS "C22", 
            "main"."Calculated Unallocated Amount (Original)" AS "C23", 
            "main"."Aged_0_30_Days"  AS "C24", 
            "main"."Aged_31_60_Days" AS "C25", 
            "main".Aged_61_90_Days AS "C26", 
            "main".Aged_91_120_Days AS "C27", 
            "main".Aged_121_150_Days AS "C28", 
            "main".Aged_151_180_Days AS "C29", 
            "main".Aged_181_365_Days AS "C30", 
            "main"."365 - ****** Days" AS "365 - ****** Days",
			"main"."GD1" AS "C41",
			"main"."GD8" AS "C42",
			"main"."L02" AS "C43",
			"main"."L03" AS "C44",
			"main"."L04" AS "C45",
			"main"."L05" AS "C46",
			"main"."L06" AS "C47",
			"main"."L07" AS "C48",
			"main"."L08" AS "C49",
			"main"."L09" AS "C50",
			"main"."L10" AS "C51",
			"main"."MonTHENDDate" AS "C52",
			"main"."Policy_Number" AS "C53", 
            "main"."Assured_Legal_Name" AS "C54", 
            "main"."Account_Master_Name" AS "Account_Master_Name", 
            "main"."Insurer_Code" AS "C56", 
       --   "main"."Our_Ref" AS "C57", 
            "main"."Branch" AS "C58", 
            "main"."Product_Department_Name" AS "Product_Department_Name", 
            "main"."Payee_Name" AS "C60", 
            "main"."Participant_Name" AS "C61", 
            "main"."Transaction Type Code" AS "C62", 
            "main"."Risk_Location_State" AS "C63", 
            "main"."IssuingBranch" AS "C64",
			"main"."MBU" AS "C67",
		--	"main"."TRANSACTION_REFERENCE" AS "C71",
		--	"main"."TRANS_REF2" AS "C72",
		--	"main"."AuditNumber" AS "C73" ,
			"main"."PYMNT_TYP_ID" AS "C74",
			"main"."accounting_period_date" AS "C75",
			"main"."US_BusinessType" AS "C76",
			"main"."US_BusinessTypeflag" AS "C77",
			"main"."AffliliateFlag" AS "C78",
			"main"."AffiliateGLT1Code" AS "C79",
			"main"."payee_code" AS "C80",
			"main"."Underwriting_Year" AS "C81",
			"main"."Settlement_Due_Date" as "C82",
			"main".Underwriter_Name as "C83",
		    "main".Inception_Date as "C84",
			"main".Expiry_Date as "C85",
			--"main".Gross_RI as "C86",
			--"main".[OD days group] as "C87",
			"main".Major_A_C_Type as "C88",
			"main".Participant_Code as "C89"
			--"main".[FAC/Treaty] as "C90"
        FROM
            "main"
        ) "D1" 
    GROUP BY 
        "D1"."C0", 
        "D1"."C1", 
        "D1"."C2", 
        "D1"."C3", 
        "D1"."C4",
		"D1"."C41",
		"D1"."C42",
		"D1"."C43",
		"D1"."C44",
		"D1"."C45",
		"D1"."C46",
		"D1"."C47",
		"D1"."C48",
		"D1"."C49",
		"D1"."C50",
		"D1"."C51",
		"D1"."C52",
		"D1"."C53",
		"D1"."C54",
		"D1"."Account_Master_Name",
		"D1"."C56",
	--	"D1"."C57",
		"D1"."C58",
		"D1"."Product_Department_Name",
		"D1"."C60",
		"D1"."C61",
		"D1"."C62",
		"D1"."C63",
		"D1"."C64",
		"D1"."C67",
	--	"D1"."C71",
	--	"D1"."C72",
	--	"D1"."C73",
		"D1"."C74",
		"D1"."C75",
		"D1"."C76",
		"D1"."C77",
		"D1"."C78",
		"D1"."C79",
		"D1"."C80",
		"D1"."C81",
		"D1"."C82",
		"D1"."C83",
		"D1"."C84",
		"D1"."C85",
		--"D1"."C86",
		--"D1"."C87",
		"D1"."C88",
		"D1"."C89"
		--"D1"."C90"

    )
INSERT INTO EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS  WITH (TABLOCK)
SELECT 
	"RSF_Display"."Policy_Number" AS "Policy_Number", 
	"RSF_Display"."Assured_Legal_Name" AS "Assured_Legal_Name", 
	"RSF_Display"."Account_Master_Name" AS "Account_Master_Name", 
	"RSF_Display"."Insurer_Code" AS "Insurer_Code", 
	--"RSF_Display"."Our_Ref" AS "Our_Ref", 
	NULL AS "Our_Ref",
	"RSF_Display"."Branch" AS "Branch", 
	"RSF_Display"."Product_Department_Name" AS "Product_Department_Name", 
	"RSF_Display"."Payee_Name" AS "Payee_Name", 
	"RSF_Display"."Participant_Name" AS "Participant_Name", 
	"RSF_Display"."Transaction Type Code" AS "Transaction Type Code", 
	"RSF_Display"."Risk_Location_State" AS "Risk_Location_State", 
	"RSF_Display"."IssuingBranch" AS "IssuingBranch",
	"RSF_Display"."MBU" AS "MBU", 
    "RSF_Display"."L01" AS "L01", 
    "RSF_Display"."Account" AS "Account", 
    "RSF_Display"."Ledger_ID" AS "Ledger_ID", 
    "RSF_Display"."Currency" AS "Currency", 
    "RSF_Display"."Journal_Type" AS "Journal_Type", 
    "RSF_Display"."unallocated_USD" AS "unallocated_USD", 
    "RSF_Display"."unallocated_OC" AS "unallocated_OC", 
    "RSF_Display"."Period_End_Date" AS "Period_End_Date", 
	"RSF_Display"."allocAmountOrig" AS "allocAmountOrig",
	"RSF_Display"."AllocAmountUSD" AS "AllocAmountUSD", 
	"RSF_Display"."Calculated Unallocated Amount (Original)" AS "Calculated Unallocated Amount (Original)", 
	"RSF_Display"."Aged 0-30 Days" AS "Aged 0-30 Days", 
	"RSF_Display"."Aged 31-60 Days" AS "Aged 31-60 Days", 
	"RSF_Display"."Aged 61-90 Days" AS "Aged 61-90 Days", 
	"RSF_Display"."Aged 91-120 Days" AS "Aged 91-120 Days", 
	"RSF_Display"."Aged 121-150 Days" AS "Aged 121-150 Days", 
	"RSF_Display"."Aged 151-180 Days" AS "Aged 151-180 Days", 
	"RSF_Display"."Aged 181-365 Days" AS "Aged 181-365 Days", 
	"RSF_Display"."365 - ****** Days" AS "365 - ****** Days",
	"RSF_Display"."GD1" AS "GD1",
	"RSF_Display"."GD8" AS "GD8",
	"RSF_Display"."L02" AS "L02",
	"RSF_Display"."L03" AS "L03",
	"RSF_Display"."L04" AS "L04",
	"RSF_Display"."L05" AS "L05",
	"RSF_Display"."L06" AS "L06",
	"RSF_Display"."L07" AS "L07",
	"RSF_Display"."L08" AS "L08",
	"RSF_Display"."L09" AS "L09",
	"RSF_Display"."L10" AS "L10",
	"RSF_Display"."MonthEndDate" AS "MonthEndDate",
	--"RSF_Display"."TRANSACTION_REFERENCE" AS "TRANSACTION_REFERENCE",
	NULL AS "TRANSACTION_REFERENCE",
	--"RSF_Display"."TRANS_REF2" AS "TRANS_REF2",
	NULL AS "TRANS_REF2",
	--"RSF_Display"."AuditNumber" AS "AuditNumber",
	NULL AS "AuditNumber",
	"RSF_Display"."PYMNT_TYP_ID" AS "PYMNT_TYP_ID",
	"RSF_Display"."accounting_period_date" AS "accounting_period_date",
	"RSF_Display"."US_BusinessType" AS "US_BusinessType",
	"RSF_Display"."US_BusinessTypeflag" AS "US_BusinessTypeflag",
	"RSF_Display"."AffliliateFlag" AS "AffliliateFlag",
	"RSF_Display"."AffiliateGLT1Code" AS "AffiliateGLT1Code",
	"RSF_Display"."payee_code" AS "payee_code",
	"RSF_Display"."Underwriting_Year" AS "Underwriting_Year",
	"RSF_Display"."Settlement_Due_Date" as "Settlement_Due_Date",
	"RSF_Display"."Underwriter_Name" as "Underwriter_Name",
	"RSF_Display".Inception_Date as Inception_Date,
	"RSF_Display".Expiry_Date as Expiry_Date,
	--"RSF_Display".Gross_RI as Gross_RI,
	--"RSF_Display".[OD days group] as [OD days group],
	"RSF_Display".Major_A_C_Type as Major_A_C_Type,
	"RSF_Display".Participant_Code as Participant_Code
	--"RSF_Display".[FAC/Treaty] as [FAC/Treaty],
	--CASE  when DATEDIFF( DAY, EOMONTH(ACCOUNTING_PERIOD_DATE), Settlement_Due_Date ) < 0 
	--						THEN DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), Settlement_Due_Date ) * -1 
	--						ELSE DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), Settlement_Due_Date) * -1   
	--						end AS OVERDUEDAYS
	--INTO EDW_PREPROD.dbo.LOOKUP_AGEDOUT_Details_HISTORY_NEWCOLUMNS 

FROM

"RSF_Display"
--set @start=@start+1
--end

		--OPTION(RECOMPILE)
	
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

