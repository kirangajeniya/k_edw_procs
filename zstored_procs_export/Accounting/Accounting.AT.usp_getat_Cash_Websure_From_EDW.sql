-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_Cash_Websure_From_EDW


CREATE  PROCEDURE  [AT].[usp_getat_Cash_Websure_From_EDW]
@SrcSystem VARCHAR(25)
AS 


	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
    @Period datetime = at.get_accounting_period(),
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21),
	@Period_AT VARCHAR(8)

	SELECT @Period_AT = CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period, 112),5,2)AS  VARCHAR(10))
	 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#BankResults') )
      DROP TABLE #BankResults;
	 
	 
SELECT --AM.AccountingTreatmentID ,
900524 AS AccountingTreatmentID,
CAST(DATEPART(YEAR,RDA.accounting_period_date) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),RDA.accounting_period_date, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  --atc.ACCT_CD  AS AccountCode ,
                      ATC.acct_CD AS AccountCode ,
                            CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,
                            --RDA.CLSD_AMT_USD * AM.Multiplier Amount ,
							RDA.CLSD_AMT_USD AS Amount ,
                            --AM.CreditDebit AS DebitCredit ,
                            --AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDA.CLSD_AMT_orig * AM.Multiplier otheramount ,
							RDA.CLSD_AMT_orig AS otheramount ,
                            --CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            --AM.JournalSource ,
                            --AM.TransactionReference ,
                            --AM.[Description]   AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,
                            ISNULL(RDA.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            --AM.PolicySource AS SourceSystem ,
                            MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
                            --( (RDA.CLSD_AMT_orig * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
							( (RDA.CLSD_AMT_orig ) * CASE WHEN RPTCURR1 = 0 THEN 1 ELSE RPTCURR1 END ) AS ReportingAmount_3 ,
                            --( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                           
							( (RDA.CLSD_AMT_orig) * RPTCURR2 ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            RDA.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8 ,
                            NULL AS GD9  
							,ATC.MNR_AC_TYPE
							, rda.TRANSACTION_REFERENCE
							, rda.TRANS_REF1
							, rda.TRANS_REF2
							, rda.TransDesc
							, rda.voucher_reference
							, rda.cheque_number
							,RDA.RPTCURR1_CD
							,NULL  AS  ACCT_MSTR_CD
							--, RDA.ACCT_MSTR_OID 
INTO #BankResults
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA  WITH (NOLOCK) --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA --CHECKd
--FROM      sandbox.WHSUSR.RS_DIRECT_ACCOUNT_Pre4975 RDA
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID                            
                            inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = RDA.TXN_TYPE_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW  ATC ON ATC.BE_ID = RDA.ACCT_MSTR_OID  
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID                            
							--this join creates our duplicates. I don't think we need this now as we the cash AT for websure is very source specific.
                           --INNER JOIN at.UTF_Get_AT_Meta(900524, 'websure') AM ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE    
WHERE 1 = 1
--AND  RDA.CLSD_AMT_orig       <> 0  --this is hidding 
 AND mt1.TXN_TYPE_CD IN ('CSH')
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.MNR_AC_TYPE IN ('BNK' ) --our write-offs are assigned to BRK, is that good?
  --and ATC.MNR_AC_TYPE IN ('BNK') --MNR_AC_TYPE set to WOF for write-offs in EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW
AND RDA.TransDesc <> 'BANK' 
 AND RDA.accounting_period_date = @PERIOD
 AND RDA.source_key = 11
  AND  rda.CashTransactionType  IN
(
'BANK')

--ORDER BY rda.TRANSACTION_REFERENCE
Union 

--get the 'parent' values from RSDA -- bank side 
SELECT --AM.AccountingTreatmentID ,
900524 AS AccountingTreatmentID,
CAST(DATEPART(YEAR,RDA.accounting_period_date) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),RDA.accounting_period_date, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  --atc.ACCT_CD  AS AccountCode ,
                        ATC.acct_CD AS AccountCode ,
                            CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,
                            --RDA.CLSD_AMT_USD * AM.Multiplier Amount ,
							RDA.CLSD_AMT_USD  AS Amount ,
                            --AM.CreditDebit AS DebitCredit ,
                            --AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDA.CLSD_AMT_orig * AM.Multiplier otheramount ,
							RDA.CLSD_AMT_orig  AS otheramount ,
                            --CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            --AM.JournalSource ,
                            --AM.TransactionReference ,
                            --AM.[Description]   AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,
                            ISNULL(RDA.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            --AM.PolicySource AS SourceSystem ,
                            MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
                            --( (RDA.CLSD_AMT_orig * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
							( (RDA.CLSD_AMT_orig ) * CASE WHEN RPTCURR1 = 0 THEN 1 ELSE RPTCURR1 END ) AS ReportingAmount_3 ,
                            --( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                           
							( (RDA.CLSD_AMT_orig) * RPTCURR2 ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            RDA.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8 ,
                            NULL AS GD9  
							,ATC.MNR_AC_TYPE
							, rda.TRANSACTION_REFERENCE
							, rda.TRANS_REF1
							, rda.TRANS_REF2
							, rda.TransDesc
							, rda.voucher_reference
							, rda.cheque_number
							,RDA.RPTCURR1_CD
							,NULL  AS  ACCT_MSTR_CD
							--, RDA.ACCT_MSTR_OID 
--INTO #BankAllocResults
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA  WITH (NOLOCK) --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA --CHECKd
--FROM      sandbox.WHSUSR.RS_DIRECT_ACCOUNT_Pre4975 RDA
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID                            
                            inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = RDA.TXN_TYPE_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW  ATC ON ATC.BE_ID = RDA.ACCT_MSTR_OID  
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID                            
							--this join creates our duplicates. I don't think we need this now as we the cash AT for websure is very source specific.
                           --INNER JOIN at.UTF_Get_AT_Meta(900524, 'websure') AM ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE    
WHERE 1 = 1
--AND  RDA.CLSD_AMT_orig       <> 0  --this is hidding 
/*
 AND mt1.TXN_TYPE_CD IN ('CSH')
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.MNR_AC_TYPE IN ('BNK' ) --our write-offs are assigned to BRK, is that good?
  --and ATC.MNR_AC_TYPE IN ('BNK') --MNR_AC_TYPE set to WOF for write-offs in EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW
AND RDA.TransDesc <> 'BANK' 
*/
 AND RDA.accounting_period_date = @PERIOD
 AND RDA.source_key = 11
  AND  rda.CashTransactionType  IN
(
'BANK_Aloc')

--ORDER BY rda.TRANSACTION_REFERENCE

Union


--get the 'parent' values from RSDA -- bank side 
SELECT --AM.AccountingTreatmentID ,
900522 AS AccountingTreatmentID,
CAST(DATEPART(YEAR,RDA.accounting_period_date) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),RDA.accounting_period_date, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  --atc.ACCT_CD  AS AccountCode ,
                        ATC.acct_CD AS AccountCode ,
                            CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,
                            --RDA.CLSD_AMT_USD * AM.Multiplier Amount ,
							RDA.CLSD_AMT_USD  AS Amount ,
                            --AM.CreditDebit AS DebitCredit ,
                            --AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDA.CLSD_AMT_orig * AM.Multiplier otheramount ,
							RDA.CLSD_AMT_orig  AS otheramount ,
                            --CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            --AM.JournalSource ,
                            --AM.TransactionReference ,
                            --AM.[Description]   AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,
                            ISNULL(RDA.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            --AM.PolicySource AS SourceSystem ,
                            MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
                            --( (RDA.CLSD_AMT_orig * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
							( (RDA.CLSD_AMT_orig ) * CASE WHEN RPTCURR1 = 0 THEN 1 ELSE RPTCURR1 END ) AS ReportingAmount_3 ,
                            --( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                           
							( (RDA.CLSD_AMT_orig) * RPTCURR2 ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            RDA.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8 ,
                            NULL AS GD9  
							,ATC.MNR_AC_TYPE
							, rda.TRANSACTION_REFERENCE
							, rda.TRANS_REF1
							, rda.TRANS_REF2
							, rda.TransDesc
							, rda.voucher_reference
							, rda.cheque_number
							,RDA.RPTCURR1_CD
							--, RDA.ACCT_MSTR_OID 
							,ATC.ACCT_MSTR_CD

--INTO #BankAllocResults
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA  WITH (NOLOCK) --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA --CHECKd
--FROM      sandbox.WHSUSR.RS_DIRECT_ACCOUNT_Pre4975 RDA
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID                            
                            inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = RDA.TXN_TYPE_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW  ATC ON ATC.BE_ID = RDA.ACCT_MSTR_OID  
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID                            
							--this join creates our duplicates. I don't think we need this now as we the cash AT for websure is very source specific.
                           --INNER JOIN at.UTF_Get_AT_Meta(900524, 'websure') AM ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE    
WHERE 1 = 1
--AND  RDA.CLSD_AMT_orig       <> 0  --this is hidding 
/*
 AND mt1.TXN_TYPE_CD IN ('CSH')
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.MNR_AC_TYPE IN ('BNK' ) --our write-offs are assigned to BRK, is that good?
  --and ATC.MNR_AC_TYPE IN ('BNK') --MNR_AC_TYPE set to WOF for write-offs in EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW
AND RDA.TransDesc <> 'BANK' 
*/
 AND RDA.accounting_period_date = @PERIOD
 AND RDA.source_key = 11
  AND  rda.CashTransactionType  IN
(
'AbbyAgro_Alloc')

--ORDER BY rda.TRANSACTION_REFERENCE



Union


--get the 'parent' values from RSDA -- bank side 
SELECT --AM.AccountingTreatmentID ,
900522 AS AccountingTreatmentID,
CAST(DATEPART(YEAR,RDA.accounting_period_date) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),RDA.accounting_period_date, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  --atc.ACCT_CD  AS AccountCode ,
                        ATC.acct_CD AS AccountCode ,
                            CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,
                            --RDA.CLSD_AMT_USD * AM.Multiplier Amount ,
							RDA.CLSD_AMT_USD  AS Amount ,
                            --AM.CreditDebit AS DebitCredit ,
                            --AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDA.CLSD_AMT_orig * AM.Multiplier otheramount ,
							RDA.CLSD_AMT_orig  AS otheramount ,
                            --CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            --AM.JournalSource ,
                            --AM.TransactionReference ,
                            --AM.[Description]   AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,
                            ISNULL(RDA.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            --AM.PolicySource AS SourceSystem ,
                            MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
                            --( (RDA.CLSD_AMT_orig * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
							( (RDA.CLSD_AMT_orig ) * CASE WHEN RPTCURR1 = 0 THEN 1 ELSE RPTCURR1 END ) AS ReportingAmount_3 ,
                            --( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                           
							( (RDA.CLSD_AMT_orig) * RPTCURR2 ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            RDA.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8 ,
                            NULL AS GD9  
							,ATC.MNR_AC_TYPE
							, rda.TRANSACTION_REFERENCE
							, rda.TRANS_REF1
							, rda.TRANS_REF2
							, rda.TransDesc
							, rda.voucher_reference
							, rda.cheque_number
							,RDA.RPTCURR1_CD
							,ATC.ACCT_MSTR_CD AS  ACCT_MSTR_CD 
							--, RDA.ACCT_MSTR_OID 
--INTO #BankAllocResults
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA WITH (NOLOCK)--CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA --CHECKd 
--FROM      sandbox.WHSUSR.RS_DIRECT_ACCOUNT_Pre4975 RDA
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID                            
                            inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = RDA.TXN_TYPE_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW  ATC ON ATC.BE_ID = RDA.ACCT_MSTR_OID  
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID                            
							--this join creates our duplicates. I don't think we need this now as we the cash AT for websure is very source specific.
                           --INNER JOIN at.UTF_Get_AT_Meta(900524, 'websure') AM ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE    
WHERE 1 = 1
--AND  RDA.CLSD_AMT_orig       <> 0  --this is hidding 
/*
 AND mt1.TXN_TYPE_CD IN ('CSH')
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.MNR_AC_TYPE IN ('BNK' ) --our write-offs are assigned to BRK, is that good?
  --and ATC.MNR_AC_TYPE IN ('BNK') --MNR_AC_TYPE set to WOF for write-offs in EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW
AND RDA.TransDesc <> 'BANK' 
*/
 AND RDA.accounting_period_date = @PERIOD
 AND RDA.source_key = 11
  AND  rda.CashTransactionType  IN
(
'BANK_AbbyAgro')

ORDER BY rda.TRANSACTION_REFERENCE

 


 --SELECT  AccountingTreatmentID, Period,   TransactionDate,   ConversionCode, SUM(otheramount)    otheramount, LegalEntity, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,  
 --       RPTCURR1_CD ,SUM(CAST(RTOCUSD.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2)))        ,SUM(CAST( RT1.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2)))   
          
 -- FROM  AT.BankResults_websure SUB
 --   LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
 --   ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
 --  AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
 
 -- LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
 --   ON RT1.ISOCode COLLATE DATABASE_DEFAULT     =  RPTCURR1_CD
 --  AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')
 -- GROUP BY 
 --   AccountingTreatmentID, Period,  TransactionDate,     ConversionCode,   LegalEntity, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,  
     
 --   RPTCURR1_CD   HAVING SUM(otheramount) <>0



   
--SELECT * into    AT.BankResults_websure FROM #BankResults 


-------------------------------------------------------------
---
---  FINAL SELECT                                      ------
---
-------------------------------------------------------------

 INSERT INTO at.SubLedger_Details
              ( AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                Amount ,
                DebitCredit ,
                ConversionCode ,
                ConversionRate ,
                OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                Description ,
                LegalEntity ,
                L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                --DueDate ,
                DateAdded ,
               -- CATA_LOB ,
                SourceSystem ,
                Policy_Number ,
               -- PaymentMethod ,
                ICPPercentage ,
                CommissionICPPercent ,
                FETICPPercent ,
                ReportingAmount_3 ,
                ReportingAmount_4 ,
                GeneralDesc ,			   
                AUDIT_NBR ,
                AT_RECON_ID ,
                GD9,GD8
              )

			  
--
select  
AccountingTreatmentID,Period,AccountCode,TransactionDate,Amount,

  CASE
           WHEN (sub.Amount) > 0 THEN
               'D'
           WHEN (sub.Amount) = 0 THEN
               CASE
                   WHEN (sub.OtherAmount) > 0 THEN
                       'D'
                   ELSE
                       'C'
               END
           ELSE
               'C'
       END AS DebitCredit ,ConversionCode,ConversionRate,otheramount,
'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, CASE 
WHEN sub.AccountingTreatmentID  ='900522' THEN 'ACCOUNT RECEIVABLE - WEBSURE - ' + sub.ACCT_MSTR_CD ELSE   'ACCOUNT RECEIVABLE - WEBSURE' END  AS DESCRIPTION,
LegalEntity,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,
dateadded,'WEBSURE' SourceSystem,voucher_reference as	PLCY_NBR,TRANSACTIONICP,CommissionICP,FetICP,ReportingAmount_3,ReportingAmount_4,GeneralDesc,AUDIT_NBR,
'WEBCASH01' as AT_RECON_ID,GD8,GD9
FROM #BankResults sub


UNION 


 SELECT  AccountingTreatmentID, Period,'14001' AccountCode ,   TransactionDate,  SUM(CAST(RTOCUSD.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2))) *-1 Amount     ,
   CASE
           WHEN SUM(CAST(RTOCUSD.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2))) *-1> 0 THEN
               'D'
           WHEN (SUM(CAST(RTOCUSD.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2)))) = 0 THEN
               CASE
                   WHEN (SUM(CAST(RTOCUSD.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2))))*-1 > 0 THEN
                       'D'
                   ELSE
                       'C'
               END
           ELSE
               'C'
       END AS DebitCredit ,
  ConversionCode,ConversionRate, SUM(otheramount) *-1   otheramount, 
  'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, 
CASE WHEN sub.AccountingTreatmentID  ='900522' THEN 'ACCOUNT RECEIVABLE - WEBSURE - ' + sub.ACCT_MSTR_CD ELSE   'ACCOUNT RECEIVABLE - WEBSURE' END  AS DESCRIPTION,
  LegalEntity,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,
  dateadded,'WEBSURE' SourceSystem, 'UNALLOC Amount'  as	PLCY_NBR,TRANSACTIONICP,CommissionICP,FetICP,SUM(CAST( RT1.ExchangeRate * Sub.otheramount AS DECIMAL(15, 2)))*-1 as ReportingAmount_3,NULL as ReportingAmount_4,GeneralDesc,AUDIT_NBR,
'WEBCASH01' as AT_RECON_ID,GD8,GD9
          
  FROM #BankResults  SUB--  AT.BankResults_websure SUB
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
    ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
 
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
    ON RT1.ISOCode COLLATE DATABASE_DEFAULT     =  RPTCURR1_CD
   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')
  GROUP BY 
    AccountingTreatmentID, Period,  TransactionDate,     ConversionCode,ConversionRate,    
CASE WHEN sub.AccountingTreatmentID  ='900522' THEN 'ACCOUNT RECEIVABLE - WEBSURE - ' + sub.ACCT_MSTR_CD ELSE   'ACCOUNT RECEIVABLE - WEBSURE' END,
LegalEntity,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption, 
	dateadded,TRANSACTIONICP,CommissionICP,FetICP,GeneralDesc,AUDIT_NBR,GD8,GD9
     
        HAVING SUM(otheramount) <>0

 
 
	INSERT INTO AT.SubLedger_Details(--OrigSubLedgerID,
									   AccountingTreatmentID,
									   Period,
									   AccountCode,
									   TransactionDate,
									   Amount,
									   DebitCredit,
									   ConversionCode,
									   ConversionRate,
									   OtherAmount,
									   JournalType,
									   JournalSource,
									   TransactionReference,
									   Description,
									   LegalEntity,
									   L_01,
									   L_02,
									   L_03,
									   L_04,
									   L_05,
									   L_06,
									   L_07,
									   L_08,
									   L_09,
									   L_10,
									   SubjectToPooling,
									   SubjectToICP,
									   SubjectToICPAssumption,
									   DueDate,
									   DateAdded,
									   CATA_LOB,
									   SourceSystem,
									   Policy_Number,
									   PaymentMethod,
									   ICPPercentage,
									   CommissionICPPercent,
									   FETICPPercent,
									   ReportingAmount_3,
									   ReportingAmount_4,
									   GeneralDesc,
									   GD9,[GD8],
									   AT_RECON_ID
									   ,AUDIT_NBR)
	SELECT --99999999 AS SubLedgerID2,
		   AccountingTreatmentID,
		   Period,
		   70301 AS AccountCode,
		   TransactionDate,
	--       SUM(Amount) * -1,,
		   0.01 * SIGN(SUM(ReportingAmount_3) * -1)  AS amount ,
	--		.01 as Amount, 
		   CASE
				WHEN SUM(ReportingAmount_3) * -1 > 0 THEN 'D'
				ELSE 'C' END AS DebitCredit,
		   'USD' ConversionCode,
		   ConversionRate,
		   0.01 * SIGN(SUM(ReportingAmount_3) * -1) AS otheramount,
		   JournalType,
		   JournalSource,
		   TransactionReference,
		   Description,
		   LegalEntity,
		   L_01,
		   L_02,
		   L_03,
		   L_04,
		   L_05,
		   L_06,
		   L_07,
		   L_08,
		   L_09,
		   L_10,
		   SubjectToPooling,
		   SubjectToICP,
		   SubjectToICPAssumption,
		   DueDate,
		   GETDATE() DateAdded,
		   CATA_LOB,
		   SourceSystem,
		   Policy_Number,
		   PaymentMethod,
		   ICPPercentage,
		   CommissionICPPercent,
		   FETICPPercent,
		   Sum(ReportingAmount_3) *  -1 AS ReportingAmount_3,
		   Sum(ReportingAmount_4) *  -1  AS ReportingAmount_4,
		   GeneralDesc,
		   GD9,[GD8],
		     0 as AT_RECON_ID,
			 AUDIT_NBR
	  FROM at.SubLedger_Details
	 WHERE SourceSystem  = 'WEBSURE' -- doing only for TIRS 
	 --AND SourceSystem =@SourceSystem
--	 AND Frequency=@Frequency
	   AND Period        = @Period_AT
	   AND JournalSource = 'cashr'
	   AND LegalEntity IN ('LYC','EUC','SWC')
	   and AccountingTreatmentID in (900522,900524)
	 GROUP BY AccountingTreatmentID,
			  Period,
			  TransactionDate,
			  ConversionRate,
			  JournalType,
			  JournalSource,
			  TransactionReference,
			  Description,
			  LegalEntity,
			  L_01,
			  L_02,
			  L_03,
			  L_04,
			  L_05,
			  L_06,
			  L_07,
			  L_08,
			  L_09,
			  L_10,
			  SubjectToPooling,
			  SubjectToICP,
			  SubjectToICPAssumption,
			  DueDate,
			  CATA_LOB,
			  SourceSystem,
			  Policy_Number,
			  PaymentMethod,
			  ICPPercentage,
			  CommissionICPPercent,
			  FETICPPercent,
			  GeneralDesc,
			  GD9,[GD8],AUDIT_NBR
			   
	HAVING (SUM(ReportingAmount_3) <> 0 or SUM(ReportingAmount_3) <> 0)


		INSERT INTO AT.SubLedger_Details(--OrigSubLedgerID,
									   AccountingTreatmentID,
									   Period,
									   AccountCode,
									   TransactionDate,
									   Amount,
									   DebitCredit,
									   ConversionCode,
									   ConversionRate,
									   OtherAmount,
									   JournalType,
									   JournalSource,
									   TransactionReference,
									   Description,
									   LegalEntity,
									   L_01,
									   L_02,
									   L_03,
									   L_04,
									   L_05,
									   L_06,
									   L_07,
									   L_08,
									   L_09,
									   L_10,
									   SubjectToPooling,
									   SubjectToICP,
									   SubjectToICPAssumption,
									   DueDate,
									   DateAdded,
									   CATA_LOB,
									   SourceSystem,
									   Policy_Number,
									   PaymentMethod,
									   ICPPercentage,
									   CommissionICPPercent,
									   FETICPPercent,
									   ReportingAmount_3,
									   ReportingAmount_4,
									   GeneralDesc,
									   GD9,[GD8],
									   AT_RECON_ID
									   ,AUDIT_NBR)

	   	SELECT --99999999 AS SubLedgerID2,
		   AccountingTreatmentID,
		   Period,
		   70301 AS AccountCode,
		   TransactionDate,
	--       SUM(Amount) * -1,
		   Sum(Amount) *  -1  AS amount ,
	--		.01 as Amount, 
		   CASE
				WHEN SUM(Amount) * -1 > 0 THEN 'D'
				ELSE 'C' END AS DebitCredit,
		   'USD' ConversionCode,
		   ConversionRate,
		   0.01 * SIGN(SUM(Amount) * -1) AS otheramount,
		   JournalType,
		   JournalSource,
		   TransactionReference,
		   Description,
		   LegalEntity,
		   L_01,
		   L_02,
		   L_03,
		   L_04,
		   L_05,
		   L_06,
		   L_07,
		   L_08,
		   L_09,
		   L_10,
		   SubjectToPooling,
		   SubjectToICP,
		   SubjectToICPAssumption,
		   DueDate,
		   GETDATE() DateAdded,
		   CATA_LOB,
		   SourceSystem,
		   Policy_Number,
		   PaymentMethod,
		   ICPPercentage,
		   CommissionICPPercent,
		   FETICPPercent,
		  0.01 * SIGN(SUM(AMOUNT) * -1)  AS ReportingAmount_3,
		   NULL  AS ReportingAmount_4,
		   GeneralDesc,
		   GD9,[GD8],
		     0 as AT_RECON_ID,
			 AUDIT_NBR
	  FROM at.SubLedger_Details
	 WHERE SourceSystem  = 'WEBSURE' -- doing only for TIRS 
	 --AND SourceSystem =@SourceSystem
--	 AND Frequency=@Frequency
	   AND Period        = @Period_AT
	   AND JournalSource = 'cashr'
	   AND LegalEntity IN ('LYC','EUC','SWC')
		AND AccountingTreatmentID in (900522,900524)
	 GROUP BY AccountingTreatmentID,
			  Period,
			  TransactionDate,
			  ConversionRate,
			  JournalType,
			  JournalSource,
			  TransactionReference,
			  Description,
			  LegalEntity,
			  L_01,
			  L_02,
			  L_03,
			  L_04,
			  L_05,
			  L_06,
			  L_07,
			  L_08,
			  L_09,
			  L_10,
			  SubjectToPooling,
			  SubjectToICP,
			  SubjectToICPAssumption,
			  DueDate,
			  CATA_LOB,
			  SourceSystem,
			  Policy_Number,
			  PaymentMethod,
			  ICPPercentage,
			  CommissionICPPercent,
			  FETICPPercent,
			  GeneralDesc,
			  GD9,[GD8],AUDIT_NBR
			   
	HAVING (SUM(Amount) <> 0 )



	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=@SrcSystem

END TRY

BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='Websure'
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH

