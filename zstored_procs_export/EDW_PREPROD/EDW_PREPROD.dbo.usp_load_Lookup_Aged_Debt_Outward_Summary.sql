-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_Lookup_Aged_Debt_Outward_Summary

CREATE PROC dbo.[usp_load_Lookup_Aged_Debt_Outward_Summary]
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
		@AccountingPeriod VARCHAR(7)
	
    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	--Get MontEnd Close Date and set @AccountingPeriod
	 ;WITH ClsDT AS (
		SELECT *, row_number() OVER( ORDER BY reportingmonth) counter, 
		DATEADD(hh,-52,getdate()) dateadder 
		FROM  [EDW_PREPROD].dbo.LOOKUP_MONTH_END
		WHERE closedate BETWEEN dateadd(dd,-64,getdate()) and  dateadd(dd,64,getdate())
		)
		SELECT 
		@AccountingPeriod = EarlierDate.reportingmonth 
		--EarlierDate.reportingmonth 
		FROM ClsDT LaterDate 
		INNER JOIN ClsDT EarlierDate ON LaterDate.counter=EarlierDate.counter+1 
		WHERE  dateadd(hh,-28,getdate()) BETWEEN EarlierDate.CloseDate AND laterDate.CloseDate

		--Check if AccountingPeriod exists
		--IF NOT EXISTS (SELECT TOP 1 * FROM dbo.Lookup_Aged_Debt_Outward_Summary WHERE Accoutning_Period=@AccountingPeriod)

BEGIN
    BEGIN TRY 
		BEGIN TRANSACTION 

MERGE INTO [EDW_PREPROD].[dbo].[Lookup_Aged_Debt_Outward_Summary] AS Target
USING	
(SELECT 
	Policy_Number,
	Account_Code,
	Account_Master_Name,
	Insurer_Code,
	Our_Ref,
	Branch,
	--   SIF_OIF,
	--   Underwriting_Year,
	--   Product_Department_Name,
	--   Participant_Name_Code,
	Participant_Name,
	[Transaction Type Code],
	IssuingBranch,
	-- Original_Currency_Code,
	report_date, 
	Accounting_Period_Month,
	Transaction_Audit_Number,
	--Settlement_Due_Date,
	SUM(ISNULL(TotalUnallocatedAmountUSD,0))  as  TotalUnallocatedAmountUSD,
	SUM(ISNULL(TotalUnallocatedTotalOrig,0))  as  TotalUnallocatedTotalOrig,
	SUM([Calculated Unallocated Amount (Original)]) AS [Calculated Unallocated Amount (Original)],
	SUM([Calculated Unallocated Amount (USD)]) AS [Calculated Unallocated Amount (USD)],
	SUM([Aged 0-30 Days]) AS [Aged 0-30 Days],
	SUM([Aged 31-60 Days]) AS [Aged 31-60 Days],
	SUM([Aged 61-90 Days]) AS [Aged 61-90 Days],
	SUM([Aged 91-120 Days]) AS  [Aged 91-120 Days],
	SUM([Aged 121-150 Days]) AS [Aged 121-150 Days],
	SUM([150 - ****** Days ]) AS [150 - ****** Days ]
From
(SELECT 
	Policy_Number,
	Account_Code,
	Account_Master_Name,
	Insurer_Code,
	Our_Ref,
	Branch,
	--   SIF_OIF,
	--   Underwriting_Year,
	--   Product_Department_Name,
	--   Participant_Name_Code,
	Participant_Name,
	[Transaction Type Code],
	-- Original_Currency_Code,
	[OD days group],
	IssuingBranch,
	report_date, 
	Accounting_Period_Month,
	Transaction_Audit_Number,
	--Settlement_Due_Date,
	SUM(ISNULL(TotalUnallocatedAmountUSD,0))  as  TotalUnallocatedAmountUSD,
	SUM(ISNULL(TotalUnallocatedTotalOrig,0))  as  TotalUnallocatedTotalOrig,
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
	SUM (CASE WHEN ([OD days group] = '151+' and [Transaction Type Code] not in ('CSH','JNL'))
				THEN ([Calculated Unallocated Amount (USD)])
				ELSE  ( 0 ) END) AS [150 - ****** Days ]
FROM
(SELECT 
	   Policy_Number,
       accounts.Account_Code  as  Account_Code,
       accounts.Account_Master_Name  as  Account_Master_Name,
       accounts.Insurer_Code  as  Insurer_Code,
       accounts.Transaction_Reference_1  as  Our_Ref,
       accounts.Participant_Name  as  Participant_Name,
       accounts.Transaction_Type_Code  as  [Transaction Type Code],
       accounts.Original_Currency_Code  as  Original_Currency_Code,
	   accounts.IssuingBranch,
	   accounts.report_date, 
	   Accounting_Period_Month,
	   Transaction_Audit_Number,
	    Branch,
	   --accounts.Settlement_Due_Date,
	   CASE 
			WHEN ([Days O/Due] IS null) THEN ('0') 
			WHEN ([Days O/Due] <=30) then ('0 - 30') 
			WHEN ([Days O/Due] >=31 and [Days O/Due] <=60) THEN ('31 - 60') 
			WHEN([Days O/Due] >=61 and [Days O/Due] <=90) then ('61 - 90') 
			WHEN([Days O/Due] >=91 and [Days O/Due] <=120) then ('91 - 120') 
			WHEN([Days O/Due] >=121 and [Days O/Due] <=150) then ('121 - 150') 
			WHEN([Days O/Due] <=0) then ('0') 
			ELSE ('151+') END AS [OD days group],
	   ISNULL(SUM(accounts.TotalUnallocatedTotalUSD),0)  as  TotalUnallocatedAmountUSD,
	   SUM(ISNULL(accounts.TotalUnallocatedTotalOrig,0))  as  TotalUnallocatedTotalOrig,
	   SUM([Calculated Unallocated Amount (Original)]) AS [Calculated Unallocated Amount (Original)],
	   ISNULL(SUM([Calculated Unallocated Amount (USD)]),0) AS [Calculated Unallocated Amount (USD)]

 from 
       (select distinct 
              RSAccounts.Policy_Number  as  Policy_Number,
			  Account_Master_Name,
			  Account_Code,
              RSAccounts.Insurer_Code  as  Insurer_Code,
              RSAccounts.Our_Ref  as  Transaction_Reference_1,
              RSAccounts.Transaction_Type_Code  as  Transaction_Type_Code,
			  Branch,
			  IssuingBranch,
              RSAccounts.Original_Currency_Code  as  Original_Currency_Code,
              RSAccounts.Gross_RI  as  Gross_RI,
              RSAccounts.Participant_Name  as  Participant_Name,
              UnallocOrig as  UnallocOrig,
              case when ( RSAccounts.Transaction_Type_Code NOT IN ('CSH','JNL')) then (RSAccounts.UnallocOrig) else 0 end   as TotalUnallocatedTotalOrig,
              case when ( RSAccounts.Transaction_Type_Code NOT IN ('CSH','JNL')) then (RSAccounts.[Total_Unallocated_AmountUSD] ) else 0 end   as  TotalUnallocatedTotalUSD,
              ([UnallocOrig])  as  [Calculated Unallocated Amount (Original)],
              ([Total_Unallocated_AmountUSD])  as  [Calculated Unallocated Amount (USD)],
              RSAccounts.Settlement_Due_Date  as  Settlement_Due_Date,
              RSAccounts.Transaction_Audit_Number  as  Transaction_Audit_Number,
              RSAccounts.Accounting_Period_Month  as  Accounting_Period_Month,
              RSAccounts.report_date  as  report_date,
			  DATEDIFF(day,RSAccounts.Settlement_Due_Date,RSAccounts.report_date)  as  Date_Calc,
			  CASE  
					WHEN DATEDIFF( DAY, RSAccounts.report_date, RSAccounts.Settlement_Due_Date ) < 0 
					 THEN DATEDIFF( DAY, RSAccounts.report_date, RSAccounts.Settlement_Due_Date ) * -1 
					 ELSE DATEDIFF( DAY, RSAccounts.report_date, RSAccounts.Settlement_Due_Date ) * -1 end  AS [Days O/Due]	 
        from 
              (select 
						T1.PLCY_NBR  AS  Policy_Number,
						MAP_ACCOUNT_MASTER.ACCT_CD  as  Account_Code,
						MAP_ACCOUNT_MASTER.ACCT_MSTR_NAME  as  Account_Master_Name,
						MAP_TXN_INSURER_ACCT.TRANSACTION_INSURER_CODE  as   Insurer_Code,
						RS_Direct_Account.TRANS_REF1  as Our_Ref,
						MAP_ACCOUNT_MASTER.ACCT_BRCH_NAME  as  Branch,
						MAP_PARTICIPANT.PART_NAME  as  Participant_Name,
						MAP_TRANSACTION_TYPE.TXN_TYPE_CD  as  Transaction_Type_Code,
						IIF(AffliliateFlag = 'A',AFFILIATE_BRANCH_NAME,TXN_BRCH_NAME) AS IssuingBranch,
						MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD  as  Original_Currency_Code,
						MAP_GROSS_RI.GROSS_RI_NAME  as  Gross_RI,
						((MAP_TIME_ACCOUNTINGPERIOD.YEAR_CODE + '/') + case 
														WHEN (LEN(MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) = 2) 
														THEN MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE 
														ELSE ('0' + MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) end )   as  Accounting_Period_Month,
						EOMONTH(SUBSTRING(@AccountingPeriod ,1 , 4)+'-'+(substring(@AccountingPeriod, 6 , 2))+'-'+'01')  as  report_date,
						case 
							WHEN (RS_Direct_Account.SettlementDue_DT between '01/01/1900' and '01/01/1900') 
							THEN MAP_TIME_ENTRYDATE.K2PERIOD_OF_TIME 
							ELSE RS_Direct_Account.SettlementDue_DT 
						end   as  Settlement_Due_Date,
						RS_Direct_Account.AuditNumber  as  Transaction_Audit_Number,
						SUM(RS_Direct_Account.TOT_UNALLOCATED_ORIG  )  as  [UnallocOrig],
						SUM(RS_Direct_Account.TOT_UNALLOCATED_USD  )  as  [Total_Unallocated_AmountUSD]
               from EDW_PREPROD.WHSUSR.RS_Direct_Account RS_Direct_Account LEFT OUTER JOIN
                     (SELECT 
                            MAP_POLICY_DIRECT.BE_ID  as  BE_ID,
							INSRD_CD,
                            --MAP_POLICY_DIRECT.RISK_LOC_ST_NAME  as  RISK_LOC_ST_NAME,
                            --MAP_POLICY_DIRECT.UW_NAME  as  UW_NAME,
                            --MAP_POLICY_DIRECT.BRKR_LEGAL_NM  as  BRKR_LEGAL_NM,
                            --MAP_POLICY_DIRECT.ASSRD_LEGAL_NM  as  ASSRD_LEGAL_NM,
                            MAP_POLICY_DIRECT.PLCY_NBR  as  PLCY_NBR,
                            --MAP_POLICY_DIRECT.INCEPT__1  as  INCEPT__1,
                            --MAP_POLICY_DIRECT.EXP__1  as  EXP__1,
							--MAP_POLICY_DIRECT.PLCY_PROD_DEPT_NAME  as  Product_Department_Name,
							--ATT_PLCY_DIRECT.SIF_OIF  as  SIF_OIF_Flag,
							MAP_POLICY_DIRECT.UW__1 AS UnderwritingYear,
							ISNULL(ATT_PLCY_DIRECT.MasterAffiliateFlag, 'X') AS AffliliateFlag,
							 ATT_PLCY_AFFILIATE_EDW.AFFILIATE_BRANCH_NAME
	from 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW 
		ON ATT_PLCY_AFFILIATE_EDW.PLCY_NBR = MAP_POLICY_DIRECT.PLCY_NBR,
		(Select MSTR_PLCY_CD,SIF_OIF,MasterAffiliateFlag  
			FROM  [EDW_PREPROD].dbo.ATT_PLCY_EDW as ATT_PLCY WHERE ICP IS NOT NULL
		)ATT_PLCY_DIRECT
		WHERE (ATT_PLCY_DIRECT.MSTR_PLCY_CD = MAP_POLICY_DIRECT.MSTR_PLCY_CD)
		) T1 ON (T1.BE_ID = RS_Direct_Account.DIRECT_MSTR_PLCY_OID)
	LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_TRANSACTION_INSURER" "MAP_TXN_INSURER_ACCT"
	ON (MAP_TXN_INSURER_ACCT.BE_ID = RS_Direct_Account.TRANSACTION_INSURER_OID)
	AND  "MAP_TXN_INSURER_ACCT"."END_DATE" = '9999-12-31'
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MAP_TRANSACTION_TYPE
	ON (MAP_TRANSACTION_TYPE.BE_ID = RS_Direct_Account.TXN_TYPE_OID)  and MAP_TRANSACTION_TYPE.END_DATE = '9999-12-31'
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
	LEFT OUTER JOIN (SELECT DISTINCT BE_ID,TXN_BRCH_NAME
					FROM [EDW_PREPROD].DBO.MAP_TRX_BRCH BRANCH_TRANSACTION 
					WHERE TXN_BRCH_NAME NOT IN ('Not classified at this LEVEL', 'Uncoded') 
					AND BRANCH_TRANSACTION.END_DATE = '9999-12-31') TXN_BRANCH
	on (TXN_BRANCH.BE_ID = RS_Direct_Account.TXN_BRCH_OID) 

where 
		(MAP_ACCOUNT_MASTER.MJR_AC_TYPE_NAME <> 'Profit and Loss') and 
		(MAP_ACCOUNT_MASTER.ACCT_CD NOT IN ('AWACONAW','LEXN0001','WOFF')) and 
		(((MAP_TIME_ACCOUNTINGPERIOD.YEAR_CODE + '/') + case 
														WHEN (LEN(MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) = 2) 
														THEN MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE 
														ELSE ('0' + MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) end ) <= @AccountingPeriod) and --We will need to change <= after initial load to =
		(RS_Direct_Account.TOT_UNALLOCATED_USD <> 0) and 
		(MAP_ACCOUNT_MASTER.MNR_AC_TYPE_NAME = 'Reinsurer') and 
		(RS_Direct_Account.AuditNumber like 'TRI%') AND 
		 MAP_TRANSACTION_TYPE.TXN_TYPE_CD IN ('CLM','WP','CED','LAE')
		 --AND T1.INSRD_CD = 'DSI'
					
group by 
	T1.PLCY_NBR  ,
	MAP_ACCOUNT_MASTER.ACCT_CD  ,
	MAP_ACCOUNT_MASTER.ACCT_MSTR_NAME  ,
	MAP_TXN_INSURER_ACCT.TRANSACTION_INSURER_CODE  ,
	RS_Direct_Account.TRANS_REF1  ,
	MAP_ACCOUNT_MASTER.ACCT_BRCH_NAME  ,
	MAP_PARTICIPANT.PART_NAME  ,
	MAP_TRANSACTION_TYPE.TXN_TYPE_CD  ,
	IIF(AffliliateFlag = 'A',AFFILIATE_BRANCH_NAME,TXN_BRCH_NAME) ,
	MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD  ,
	MAP_GROSS_RI.GROSS_RI_NAME  ,
	((MAP_TIME_ACCOUNTINGPERIOD.YEAR_CODE + '/') + case 
														WHEN (LEN(MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) = 2) 
														THEN MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE 
														ELSE ('0' + MAP_TIME_ACCOUNTINGPERIOD.MONTH_OF_YEAR_CODE) end )  ,--  Accounting_Period_Month
	--EOMONTH(SUBSTRING(@AccountingPeriod ,1 , 4)+'-'+(substring(@AccountingPeriod, 6 , 2))+'-'+'01')  ,--  report_date,
	case 
		WHEN (RS_Direct_Account.SettlementDue_DT between '01/01/1900' and '01/01/1900') 
		THEN MAP_TIME_ENTRYDATE.K2PERIOD_OF_TIME 
		ELSE RS_Direct_Account.SettlementDue_DT 
	end   ,--Settlement_Due_Date
	RS_Direct_Account.AuditNumber 
)RSAccounts

)accounts

 GROUP BY
	   accounts.Account_Code  ,
       accounts.Account_Master_Name  ,
       accounts.Insurer_Code ,
       accounts.Transaction_Reference_1  ,
       accounts.Participant_Name ,
       accounts.Transaction_Type_Code  ,
       accounts.Original_Currency_Code  ,
	   [Days O/Due],
	   Branch,
	   Policy_Number,
	   IssuingBranch,
	   accounts.report_date, 
	   Transaction_Audit_Number,
	   Accounting_Period_Month
	   --accounts.Settlement_Due_Date
	  -- OD_days_group
)Aged
GROUP BY
	   Account_Code,
       Account_Master_Name,
       Insurer_Code,
       Our_Ref,
	   Branch,
       Participant_Name,
	   Policy_Number,
       [Transaction Type Code],
	   [OD days group],
	   IssuingBranch,
	   Transaction_Audit_Number,
	   report_date,
	   Accounting_Period_Month
	   
HAVING SUM([Calculated Unallocated Amount (USD)]) <> 0
)DebtOut
GROUP BY
	Policy_Number,
	Account_Code,
	Account_Master_Name,
	Insurer_Code,
	Our_Ref,
	Branch,
	--   SIF_OIF,
	--   Underwriting_Year,
	--   Product_Department_Name,
	--   Participant_Name_Code,
	Participant_Name,
	[Transaction Type Code],
	IssuingBranch,
	Transaction_Audit_Number,
	report_date,
	Accounting_Period_Month
) AS Source
ON Target.Transaction_Audit_Number = Source.Transaction_Audit_Number
WHEN NOT MATCHED BY TARGET THEN
		INSERT 
		(	Policy_Number,
			Account_Code,
			Account_Master_Name,
			Insurer_Code,
			Our_Ref,
			Branch,
			Participant_Name,
			[Transaction Type Code],
			IssuingBranch,
			report_date, 
			Accoutning_Period,
			Transaction_Audit_Number,
			TotalUnallocatedAmountUSD,
			TotalUnallocatedTotalOrig,
			[Calculated Unallocated Amount (Original)],
			[Calculated Unallocated Amount (USD)],
			[Aged 0-30 Days],
			[Aged 31-60 Days],
			[Aged 61-90 Days],
			[Aged 91-120 Days],
			[Aged 121-150 Days],
			[150 - ****** Days ]
		)
		VALUES
		(
			Source.Policy_Number,
			Source.Account_Code,
			Source.Account_Master_Name,
			Source.Insurer_Code,
			Source.Our_Ref,
			Source.Branch,
			Source.Participant_Name,
			Source.[Transaction Type Code],
			Source.IssuingBranch,
			Source.report_date, 
			Source.Accounting_Period_Month,
			Source.Transaction_Audit_Number,
			Source.TotalUnallocatedAmountUSD,
			Source.TotalUnallocatedTotalOrig,
			Source.[Calculated Unallocated Amount (Original)],
			Source.[Calculated Unallocated Amount (USD)],
			Source.[Aged 0-30 Days],
			Source.[Aged 31-60 Days],
			Source.[Aged 61-90 Days],
			Source.[Aged 91-120 Days],
			Source.[Aged 121-150 Days],
			Source.[150 - ****** Days ]
		
		);


	/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
       END TRY

	   BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading dbo.Lookup_Aged_Debt tables failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	



