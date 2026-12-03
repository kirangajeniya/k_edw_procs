-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_WriteOFF_ICP


CREATE PROCEDURE [AT].[usp_getat_WriteOFF_ICP] @SrcSystem VARCHAR(25)
AS
/***************************************************************************************************************************************************
	**		Name:	[AT].[usp_getat_WriteOFF_ICP]
	**		Desc:	SF-200: Created table #Subledger_V6_Writeoff to get data for account codes 50303, 50352 (AT-100254).
                    This SP will create data as per subledger_v6 and store in table #SubledgerV6_WriteOFF. This table will get used to calculate ICPs(EUC and BDA).
	**				
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  -----------------------------------------
	**		2024-10-01	SnGaikwad		    Initial version	
	**
	****************************************************************************************************************************************************/
/* 
[Accounting].[AT].[usp_getat_WriteOFF_ICP] 'Websure'--'Genius'
Execution time for one Month - around 1:37 Min
*/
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
	@Period datetime = at.get_accounting_period(), --'2024-04-01 00:00:00.000' 
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) ,
	@Accountingperiod VARCHAR(8)

	SET @Accountingperiod=Convert(Varchar(4),Year(@Period)) + Right('00' + Convert(Varchar(2),Month(@Period)),3)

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
	BEGIN TRANSACTION

	/* 
	-------------------------------------------------------
	Below code is from package PKG_ETL_SUNGL_Procede_Cash_LOSS_WIRE_V6.dtsx (DFT Generate Ceded Losses - TRMT 254 WRITE OFF) 
	-------------------------------------------------------
	*/
	Select 
		--RDA.TRANS_REF2,RDA.AuditNumber,ROW_NUMBER() OVER(ORDER BY PYMNT_TYP_CD) AS RowNumber,		 
		Convert(Varchar(4),Year(accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(accounting_period_date)),3) AccountingPeriod
	 	,SUM(RDA.TOT_ALLOC_AMT_USD)  AmountUSD
		,SUM(RDA.TOT_ALLOC_AMT_ORIG)  AmountOrig
		,Convert(Numeric(10,6),SETTLE_EXC_DIFF_USD) ConversionRate 
		,Convert(Varchar(3),ORGCUR.ORIG_CURR_CD) OriginalCurrencyCode
		,Convert(Varchar(25),ATP.Policy_Source) PolicySource 
		,SubString(MPRI.PLCY_NBR,1,25) ContractLayer
		,SubString(SubString(MPRI.PLCY_NBR,1,LEN(MPRI.PLCY_NBR)-3),1,10) ContractCode
		,MPRI.PLCY_TYPE_CD PLCYTYPE
		,Convert(int,(Convert(Varchar(08),MT_ED.K2PERIOD_OF_TIME,112))	)		as TransactionDate
		,Convert(Varchar(255),Replace(SubString(RDA.TRANSACTION_REFERENCE,CHARINDEX('~',RDA.TRANSACTION_REFERENCE),25),'~','')) PAYEE_CD
		,PTE.PYMNT_TYP_CD,RDA.BANK_ACCT_DESC 
		,Convert(Varchar(3),SETCUR.ORIG_CURR_CD) SettlementCurrencyCode
		,SUM(Round(CLSD_AMT_SETT * (1/RDA.SETTLEMENT_FXRATE),2)) SettlementAmount_USD
		,SUM(CLSD_AMT_SETT) SettlementAmount_ORIG 
		,CONVERT(Varchar(100),CASE 
		When CHARINDEX('LAE',RDA.TRANS_REF2,1) > 0 Then 'RECOVERABLE - PAID LAE DIRECT' 
		When CHARINDEX('IND',RDA.TRANS_REF2,1) > 0 Then 'RECOVERABLE - PAID LOSSES DIRECT'
		ELSE 'OTH' END
		) TransactionType
		,Convert(Varchar(15),SubString(RDA.AuditNumber,6,CHARINDEX('-RI',RDA.AuditNumber)-6)) SessionUID  
		,Case 
			When RDA.TRANS_REF2 like '%SWO%' Then 
			CONVERT(Varchar(100),
			CASE 
				When CHARINDEX('LAE',RDA.TRANS_REF2,1) > 0 Then 'PAID LAE WRITE OFF - CEDED' 
				When CHARINDEX('IND',RDA.TRANS_REF2,1) > 0 Then 'PAID LOSSES WRITE OFF - CEDED'
				ELSE 'OTH' 
			END
			)
		 Else 'NA' 
		End as WriteOff
		,Case When RDA.TRANS_REF2 like '%-R' Then 'Receipt' Else 'Disbursement' End as ScreenType
		,Case When RDA.TRANS_REF2 like '%LAE%' Then 'PAID LAE WRITE OFF - CEDED'  When RDA.TRANS_REF2 like '%IND%' Then 'PAID LOSSES WRITE OFF - CEDED' Else 'NA' End as TranType
		--,RDA.MBU  
		--,RDA.L01 TransactionInsurerCode
		,Case when RDA.L01 IN ('DPR','DCS','DCI') THEN 'USC' Else RDA.MBU End as MBU
		,Case when RDA.L01 IN ('DPR','DCS','DCI') THEN 'USP' Else RDA.L01 End as TransactionInsurerCode
		,Cast(FROM_USD_RPTCURR1 as decimal(15, 6))  FROM_USD_RPTCURR1
		,Cast(FROM_USD_RPTCURR2 as decimal(15, 6))  FROM_USD_RPTCURR2
		,ISNULL(RDA.L02, '') as L02
		,ISNULL(RDA.L03, '') as L03 
		,ISNULL(RDA.L04, '') as L04
		,ISNULL(RDA.L05, '') as L05
		,ISNULL(RDA.L06, '') as L06
		,ISNULL(RDA.L07, '') as L07
		,ISNULL(RDA.L08, '') as L08
		,ISNULL(RDA.L09, '') as L09
		,ISNULL(RDA.L10, '') as L10
		,RDA.GD1
		-- ,RDA.RPTCURR1
		-- ,RDA.RPTCURR2
		-- ,RDA.SETTL_RPTCURR1
		-- ,RDA.SETTL_RPTCURR2 
		,RDA.GD8
		,RDA.TRANSACTIONICP
	INTO #RSDAdata
	From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
	Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT  RDA
	on RDA.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
	Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
	on MT.BE_ID = RDA.ACCOUNTING_DAY__OID
	LEFT Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
	on ATB.BE_ID = RDA.TXN_BRCH_OID
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
	on ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID
	Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_ED
	ON RDA.ENTRY_DATE_DAY__OID=MT_ED.BE_ID 
	Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP
	ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
	Left outer JOin EDW_PREPROD.dbo.MAP_POLICY_RI MPRI
	on MPRI.BE_ID = RDA.CEDED_MSTR_PLCY_OID
	Left Outer Join EDW_PREPROD.dbo.ATT_PYMNT_TYP_EDW PTE
	on PTE.BE_ID = RDA.PYMNT_TYP_ID      
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY SETCUR
	on SETCUR.BE_ID = RDA.SETTLEMENT_ORIG_CURR_OID
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
	on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI 
	Where --MT_ED.K2PERIOD_OF_TIME > '01-Sep-2012' And MT_ED.K2PERIOD_OF_TIME<='18-Sep-2012' And
    Convert(Varchar(4),Year(accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(accounting_period_date)),3) = @Accountingperiod  And
    --MT_ED.K2PERIOD_OF_TIME > ? And MT_ED.K2PERIOD_OF_TIME<= ? And
	RDA.TRANS_REF2 -- PICK Both Premium Payable and Comm all WIRES
			IN
			(
			'TL-PROCEDE-LAE-SWO-D',
			'TL-PROCEDE-LAE-SWO-R',
			'TL-PROCEDE-IND-SWO-R',
			'TL-PROCEDE-IND-SWO-D',
			'TL-PROCEDE-IND-WRITE',
			'TL-PROCEDE-LAE-WRITE'
			) 
		And RDA.TOT_ALLOC_AMT_USD <> 0
		And PTE.PYMNT_TYP_CD !='C' -- PICK ONLY WIRE Transactions
		--and rda.AuditNumber not like '%1774%'
        And CHARINDEX('-RI_',RDA.AuditNumber,1) > 0
	Group by 
		PTE.PYMNT_TYP_CD,MT_ED.K2PERIOD_OF_TIME,Convert(Varchar(4),Year(accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(accounting_period_date)),3) 
 		,Convert(Numeric(10,6),SETTLE_EXC_DIFF_USD) 
		,Convert(Varchar(3),ORGCUR.ORIG_CURR_CD)  
		--,UPPER(ATP.US_BUSINESS_TYPE)
		,SubString(MPRI.PLCY_NBR,1,25) 
		,SubString(SubString(MPRI.PLCY_NBR,1,LEN(MPRI.PLCY_NBR)-3),1,10) 
		,MPRI.PLCY_TYPE_CD 
		,MT_ED.K2PERIOD_OF_TIME 
        ,RDA.TRANS_REF2
		,Convert(Varchar(255),Replace(SubString(RDA.TRANSACTION_REFERENCE,CHARINDEX('~',RDA.TRANSACTION_REFERENCE),25),'~','')) 
		,RDA.BANK_ACCT_DESC 
		,ATP.Policy_Source 
		,Convert(Varchar(3),SETCUR.ORIG_CURR_CD) 
		,RDA.AuditNumber
		,RDA.MBU  
		,RDA.L01
		,ISNULL(RDA.L02, '') 
		,ISNULL(RDA.L03, '')  
		,ISNULL(RDA.L04, '')  
		,ISNULL(RDA.L05, '')  
		,ISNULL(RDA.L06, '')  
		,ISNULL(RDA.L07, '')  
		,ISNULL(RDA.L08, '')  
		,ISNULL(RDA.L09, '')  
		,ISNULL(RDA.L10, '') 
		,RDA.GD1 
		,RDA.GD8
		-- ,RDA.RPTCURR1
		-- ,RDA.RPTCURR2
		-- ,RDA.SETTL_RPTCURR1
		-- ,RDA.SETTL_RPTCURR2
		,FROM_USD_RPTCURR1
        ,FROM_USD_RPTCURR2
		,RDA.TRANSACTIONICP
		--,Convert(Varchar(15),SubString(RDA.AuditNumber,6,CHARINDEX('-RI',RDA.AuditNumber)-6)) 
		HAVING SUM(RDA.TOT_ALLOC_AMT_USD) <> 0 OR  SUM(RDA.TOT_ALLOC_AMT_ORIG) <> 0
		--Order by Convert(Varchar(10),ATI.TRANSACTION_INSURER_CODE)

	/* SELECT * FROM #RSDAdata */

	/*
	-------------------------------------------------------
	Accounting code 
	-------------------------------------------------------
	*/
	Select 
		3 as CartRow, 
		acct.AccountingTreatmentID,
		cont.AccountingTreatmentControlID, 
        cont.AccountCode, 
        --cont.SunGardAccountCode,
		cont.CreditDebit, 
		cont.ContraCreditDebit, 
		cont.Multiplier,
		cust.LegalEntity, 
		upper(cust.SourceSystem) PolicySource, 
		cust.JournalType, 
		cust.JournalSource, 
		cust.TransactionReference,
		cont.AccountDescription
	INTO #ATData
	From 
		admin.AccountingTreatmentCustomizations_V6 cust					-- This table controls any Legal Entity specfic customizations	
		INNER JOIN admin.AccountingTreatment_V6 acct									-- Primary Table that describes an Accounting Treatment
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
		INNER JOIN admin.AccountingTreatmentControl_V6 cont							-- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	Where 	
		acct.Treatment ='Inco Wire - Loss'	-- This makes sure we are running the Premium Booking Accounting Treatment
		AND acct.SubjectArea = 'Cash'
		AND	cont.Active = 1
		And cont.AccountDescription  in ('PAID LOSSES WRITE OFF - CEDED','PAID LAE WRITE OFF - CEDED')
	Order by upper(cust.SourceSystem),cust.LegalEntity,cont.AccountDescription

	/* SELECT * FROM #ATData */

	/* 
	-------------------------------------------------------
	Merging Earnings and accounting Data 
	-------------------------------------------------------
	*/
	SELECT 
		OriginalCurrencyCode
		,AccountingPeriod
		,ConversionRate
		,AmountUSD
		,AmountOrig
		,PLCYTYPE
		,PAYEE_CD
		,ContractLayer
		,ContractCode
		,PYMNT_TYP_CD
		,BANK_ACCT_DESC
		,SettlementCurrencyCode
		,SettlementAmount_USD
		,TransactionDate
		,TransactionType
		,SessionUID
		,ScreenType
		,CartRow
		,AccountingTreatmentID
		,AccountingTreatmentControlID
		,AccountCode
		,CreditDebit
		,ContraCreditDebit
		,Multiplier
		,LegalEntity
		,JournalType
		,JournalSource
		,TransactionReference
		,AccountDescription
		,SettlementAmount_ORIG
		,MBU
		,L02
		,L03
		,L04
		,L05
		,L06
		,L07
		,L08
		,L09
		,L10
		,GD1
		,TransactionInsurerCode
		,A.PolicySource
		,TranType
		,FROM_USD_RPTCURR1
		,FROM_USD_RPTCURR2
		,GD8
		,TRANSACTIONICP
	INTO #Rawdata
	FROM #RSDAdata T
	INNER JOIN #ATData A
	ON T.PolicySource = A.PolicySource COLLATE DATABASE_DEFAULT 
	AND T.TransactionInsurerCode = A.LegalEntity COLLATE DATABASE_DEFAULT 
	AND T.TranType = A.AccountDescription COLLATE DATABASE_DEFAULT 
	WHERE AccountingTreatmentID IS NOT NULL --ISNULL(AccountingTreatmentID) ==  FALSE 
	AND CartRow <> 1

	/* SELECT * FROM #Rawdata */
	
	/* 
	-------------------------------------------------------
	Entering Data in #SubledgerV6_WriteOFF 
	-------------------------------------------------------
	*/
	SELECT
		--ingore		SubLedgerID
		AccountingTreatmentID						AS AccountingTreatmentID
		,AccountingPeriod							AS Period
		,AccountCode								AS AccountCode
		,TransactionDate							AS TransactionDate	
		,AmountUSD * -1								AS Amount
		,CASE 
			WHEN AmountUSD > 0 THEN CreditDebit
			ELSE ContraCreditDebit 
		 END										AS DebitCredit
		 --(AmountUSD > 0 ? CreditDebit : ContraCreditDebit)		DebitCredit
		,OriginalCurrencyCode						AS ConversionCode
		--ingore		ConversionRate
		,AmountOrig * -1							AS OtherAmount
		,JournalType								AS JournalType
		,JournalSource								AS JournalSource
		,TransactionReference						AS TransactionReference
		,AccountDescription 						AS Description
		,MBU										AS LegalEntity
		,TransactionInsurerCode						AS L_01
		,L02										AS L_02
		,L03										AS L_03
		,L04										AS L_04
		,L05										AS L_05
		,L06										AS L_06
		,L07										AS L_07
		,L08										AS L_08
		,L09										AS L_09
		,L10										AS L_10
		--ignore		SubjectToPooling
		--ignore		SubjectToICP
		--ignore		SubjectToICPAssumption
		--ignore		DueDate
		--ignore		DateAdded
		,SessionUID									AS CATA_LOB
		,PolicySource								AS SourceSystem
		--ignore		Policy_Number
		--ignore		PaymentMethod
		,TRANSACTIONICP								AS ICPPercentage
		--ignore		CommissionICPPercent
		--ignoore		FETICPPercent
		,AmountUSD * -1 * FROM_USD_RPTCURR1			AS ReportingAmount_3		
		,AmountUSD * -1 * FROM_USD_RPTCURR2			AS ReportingAmount_4
		,GD1										AS GeneralDesc
		--ignore		GD9
		,GD8										AS GD8
	INTO #SubledgerV6_WriteOFF
	FROM #rawdata

	/* SELECT * FROM #SubledgerV6_WriteOFF */

	/* 
	-------------------------------------------------------
	Below code used to calculate ICP for Accountcode 50303
	ICP Code and AT : 57201 ICP - Losses Paid Ceded  900199 
	Other Side - 14003
	-------------------------------------------------------
	*/	
	INSERT INTO at.SubLedger_Details --Sandbox.dbo.SubLedger_DetailsICPSF200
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
	SELECT  AccountingTreatmentID ,
               Period ,
               AccountCode ,
               TransactionDate ,               
                SUM(sub.amount)
                 AS Amount , CASE
          WHEN SUM(sub.Amount) > 0 THEN
              'D'
          WHEN SUM(sub.Amount) = 0 THEN
              CASE
                  WHEN SUM(sub.OtherAmount) > 0 THEN
                      'D'
                  WHEN SUM(sub.OtherAmount) = 0 THEN
                      CASE
                          WHEN SUM(ReportingAmount_3) > 0 THEN
                              'D'
                          WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                              CASE
                                  WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                      'D'
                                  ELSE
                                      'C'
                              END
                          ELSE
                              'C'
                      END
                  ELSE
                      'C'
              END
          ELSE
              'C'
      END AS DebitCredit ,  ConversionCode AS ConversionCode ,
               NULL AS ConversionRate ,                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.CATA_LOB,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
    FROM (
			SELECT  c.AccountingTreatmentID , /* This is the ICP AccountTreatmentID, not the source */
			s.Period ,
			CASE WHEN c.AccountCode = '290XX'
			     THEN ICP.AccountCode COLLATE SQL_Latin1_General_CP1_CI_AS
			     ELSE c.AccountCode
			END AS ACCOUNTCODE ,
			z.TRANSACTIONREFERENCE ,
			s.TRANSACTIONDATE , 
			      ROUND(( ( s.AMOUNT ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,3 )        AS AMOUNT ,
			CASE WHEN s.AMOUNT * -1 > 0 THEN c.CREDITDEBIT
			               ELSE c.CONTRACREDITDEBIT
			          END
			      AS DEBITCREDIT ,
			1 AS CONVERSIONRATE ,
			'USD' AS CONVERSIONCODE , 
			      ROUND(( ( s.AMOUNT ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,          3)
			     OTHERAMOUNT ,
			z.JOURNALTYPE ,
			z.JournalSource ,
			z.[Description] + ' - ' + z.SourceSystem AS Description ,
			CASE WHEN c.LegalEntity = '' 
			     THEN CASE WHEN s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
			                    AND s.ICPPercentage = 0.70 THEN 'USC'
			               ELSE s.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
			          END
			     ELSE c.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
			END AS LegalEntity ,
			0 AS SubjectToPooling , /* Because this is ICP, we hard code to 0, can't ever be subject to */
			0 AS SubjectToICP , /* Because this is ICP, we hard code to 0, can't ever be subject to */
			0 AS SubjectToICPAssumption , /* Because this is ICP, we hard code to 0, can't ever be subject to */
			NULL AS DueDate ,
			z.SourceSystem ,
			CASE WHEN c.LEGALENTITY = ''
			     THEN CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
			                        AND ( s.L_01 IN ( 'USL' )
			                              AND s.ICPPercentage = 0.63
			                            )
			                      )
			                      OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
			                           AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
			                                 AND s.ICPPercentage = 0.70
			                               )
			                         )
			                    ) THEN 'USP'
			               ELSE ISNULL(s.L_01, '')
			          END
			     ELSE c.LEGALENTITY COLLATE SQL_Latin1_General_CP1_CI_AS
			END AS L01 ,
			ISNULL(L_02, '') L02 ,
			ISNULL(L_03, '') L03 ,
			ISNULL(L_04, '') L04 ,
			ISNULL(L_05, '') L05 ,
			CASE WHEN c.LegalEntity = '' THEN ISNULL(s.L_06, '')
			     ELSE 'BBDA'
			END AS L06  ,
			ISNULL(L_07, '') L07 ,
			ISNULL(L_08, '') L08 ,
			ISNULL(L_09, '') L09 ,
			ISNULL(L_10, '') L10 ,
			GeneralDesc ,
			GD8 as GD8 ,
			CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
			              AND ( s.L_01 IN ( 'USL' )
			                    AND s.ICPPercentage = 0.63
			                  )
			            )
			            OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
			                 AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
			                       AND s.ICPPercentage = 0.70
			                     )
			               )
			          ) THEN 'USP'
			     ELSE ISNULL(s.L_01, '')
			END AS GD9 ,
			s.CATA_LOB ,
			NULL as PLCY_NBR ,null as ContraCreditDebit,
			NULL as GD3, 
		    ROUND(( ( s.ReportingAmount_3 ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,
                        3)
               ReportingAmount_3,  ROUND(( ( s.ReportingAmount_4 ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,
                        3)
             as ReportingAmount_4,
			S.ICPPercentage as TRANSACTIONICP,null as CommissionICP, null as FetICP, getdate() as dateadded
		FROM   #SubledgerV6_WriteOFF s
        INNER JOIN admin.AccountingTreatment_v6 t /* Match based on the ICP treatment assocated with the Source Treatment					  */
        ON s.AccountingTreatmentID = t.AccountingTreatmentID AND S.Accountcode = '50303' /* Match on ID of SubLedger */
        INNER JOIN at.AccountingTreatmentControl c /* Account Codes */
        ON c.AccountingTreatmentID ='900199' /* Match based on the ICP treatment assocated with the Source Treatment */
        INNER JOIN at.AccountingTreatmentCustomizations z /* Journal Entry Customizations */
        ON c.AccountingTreatmentID = z.AccountingTreatmentID /* Match on ICP Treatment's IDs */ 
        AND s.LegalEntity = z.LegalEntity  COLLATE SQL_Latin1_General_CP1_CI_AS 
        AND s.SourceSystem = z.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS
        INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP ON s.LegalEntity = ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
        AND s.L_01 COLLATE DATABASE_DEFAULT = ICP.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
		WHERE   s.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))/* 2014012 Sent in from Package, Period YYYY0MM */
        AND s.SourceSystem = @SrcSystem       
        AND s.L_01 IN ( 'ELO' )
        AND AMOUNT <> 0
	 ) AS sub 
     GROUP BY   AccountingTreatmentID ,
                Period ,
                AccountCode,
                TransactionReference ,
                TransactionDate ,
                DebitCredit , 
                ConversionCode ,
                ConversionRate ,
                JournalType ,
                JournalSource ,
                [DESCRIPTION] ,
                LegalEntity ,
                SubjectToPooling ,
                SubjectToICP ,
                SourceSystem ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GeneralDesc ,
                sub.GD9 ,
                sub.CATA_LOB  ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                
                sub.ContraCreditDebit ,
                SubjectToICPAssumption,
				sub.dateadded, sub.GD8  HAVING  SUM(sub.Amount) <> 0;

	/* 
	-------------------------------------------------------
	Below code used to calculate ICP for Accountcode 50352
	ICP Code and AT : 57251 - ICP LAE Paid Ceded 900200 
	Other Side - 14051
	-------------------------------------------------------
	*/
	INSERT INTO at.SubLedger_Details --Sandbox.dbo.SubLedger_DetailsICPSF200
    (   AccountingTreatmentID ,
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
	SELECT  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,                
                 SUM(sub.amount)
                  AS Amount , CASE
           WHEN SUM(sub.Amount) > 0 THEN
               'D'
           WHEN SUM(sub.Amount) = 0 THEN
               CASE
                   WHEN SUM(sub.OtherAmount) > 0 THEN
                       'D'
                   WHEN SUM(sub.OtherAmount) = 0 THEN
                       CASE
                           WHEN SUM(ReportingAmount_3) > 0 THEN
                               'D'
                           WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                               CASE
                                   WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                       'D'
                                   ELSE
                                       'C'
                               END
                           ELSE
                               'C'
                       END
                   ELSE
                       'C'
               END
           ELSE
               'C'
       END AS DebitCredit ,  ConversionCode AS ConversionCode ,
                NULL AS ConversionRate ,                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.CATA_LOB ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
        FROM(
				SELECT  c.AccountingTreatmentID , /* This is the ICP AccountTreatmentID, not the source */
				        s.Period ,
				        CASE WHEN c.AccountCode = '290XX'
				             THEN ICP.AccountCode COLLATE SQL_Latin1_General_CP1_CI_AS
				             ELSE c.AccountCode
				        END AS ACCOUNTCODE ,
				        z.TRANSACTIONREFERENCE ,
				        s.TRANSACTIONDATE , 
				              ROUND(( ( s.AMOUNT ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,3 )        AS AMOUNT ,
				        CASE WHEN s.AMOUNT * -1 > 0 THEN c.CREDITDEBIT
				                       ELSE c.CONTRACREDITDEBIT
				                  END
				              AS DEBITCREDIT ,
				        1 AS CONVERSIONRATE ,
				        'USD' AS CONVERSIONCODE , 
				              ROUND(( ( s.AMOUNT ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,          3)
				             OTHERAMOUNT ,
				        z.JOURNALTYPE ,
				        z.JournalSource ,
				        z.[Description] + ' - ' + z.SourceSystem AS Description ,
				        CASE WHEN c.LegalEntity = ''
				             THEN CASE WHEN s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
				                            AND s.ICPPercentage = 0.70 THEN 'USC'
				                       ELSE s.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
				                  END
				             ELSE c.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
				        END AS LegalEntity ,
				        0 AS SubjectToPooling , /* Because this is ICP, we hard code to 0, can't ever be subject to */
				        0 AS SubjectToICP , /* Because this is ICP, we hard code to 0, can't ever be subject to */
				        0 AS SubjectToICPAssumption , /* Because this is ICP, we hard code to 0, can't ever be subject to */
				        NULL AS DueDate ,
				        z.SourceSystem ,
				        CASE WHEN c.LEGALENTITY = ''
				             THEN CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
				                                AND ( s.L_01 IN ( 'USL' )
				                                      AND s.ICPPercentage = 0.63
				                                    )
				                              )
				                              OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
				                                   AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
				                                         AND s.ICPPercentage = 0.70
				                                       )
				                                 )
				                            ) THEN 'USP'
				                       ELSE ISNULL(s.L_01, '')
				                  END
				             ELSE c.LEGALENTITY COLLATE SQL_Latin1_General_CP1_CI_AS
				        END AS L01 ,
				        ISNULL(L_02, '') L02 ,
				        ISNULL(L_03, '') L03 ,
				        ISNULL(L_04, '') L04 ,
				        ISNULL(L_05, '') L05 ,
				        CASE WHEN c.LegalEntity = '' THEN ISNULL(s.L_06, '')
				             ELSE 'BBDA'
				        END AS L06 ,
				        ISNULL(L_07, '') L07 ,
				        ISNULL(L_08, '') L08 ,
				        ISNULL(L_09, '') L09 ,
				        ISNULL(L_10, '') L10 ,
				        GeneralDesc ,
				        GD8 as GD8 ,
				        CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
				                      AND ( s.L_01 IN ( 'USL' )
				                            AND s.ICPPercentage = 0.63
				                          )
				                    )
				                    OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
				                         AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
				                               AND s.ICPPercentage = 0.70
				                             )
				                       )
				                  ) THEN 'USP'
				             ELSE ISNULL(s.L_01, '')
				        END AS GD9 ,
				        s.CATA_LOB ,
				        NULL as PLCY_NBR ,null as ContraCreditDebit,
				        NULL as GD3, 
						    ROUND(( ( s.ReportingAmount_3 ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,
				                        3)
				               ReportingAmount_3,  ROUND(( ( s.ReportingAmount_4 ) * c.MULTIPLIER * -1 ) * ICPPERCENTAGE,
				                        3)
				             as ReportingAmount_4,
						S.ICPPercentage as TRANSACTIONICP,null as CommissionICP, null as FetICP, getdate() as dateadded
				FROM   #SubledgerV6_WriteOFF s
				        INNER JOIN admin.AccountingTreatment_v6 t /* Match based on the ICP treatment assocated with the Source Treatment					  */
				        ON s.AccountingTreatmentID = t.AccountingTreatmentID  and S.Accountcode = '50352' /* Match on ID of SubLedger */
				        INNER JOIN at.AccountingTreatmentControl c /* Account Codes */
				        ON c.AccountingTreatmentID = '900200' /* Match based on the ICP treatment assocated with the Source Treatment */
				        INNER JOIN at.AccountingTreatmentCustomizations z /* Journal Entry Customizations */
				        ON c.AccountingTreatmentID = z.AccountingTreatmentID /* Match on ICP Treatment's IDs */ 
				        AND s.LegalEntity = z.LegalEntity  COLLATE SQL_Latin1_General_CP1_CI_AS
				        AND s.SourceSystem = z.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS
				        INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP ON s.LegalEntity = ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				        AND s.L_01 COLLATE DATABASE_DEFAULT = ICP.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
				WHERE   s.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
				        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))/* 2014012 Sent in from Package, Period YYYY0MM */
				        AND s.SourceSystem = @SrcSystem			       
				        AND s.L_01 IN ( 'ELO' )
				        AND AMOUNT <> 0
			) AS sub 
			GROUP BY AccountingTreatmentID ,
			         Period ,
			         AccountCode,
			         TransactionReference ,
			         TransactionDate ,
			         DebitCredit , 
			         ConversionCode ,
			         ConversionRate ,
			         JournalType ,
			         JournalSource ,
			         [DESCRIPTION] ,
			         LegalEntity ,
			         SubjectToPooling ,
			         SubjectToICP ,
			         SourceSystem ,
			         sub.L01 ,
			         L02 ,
			         L03 ,
			         L04 ,
			         L05 ,
			         L06 ,
			         L07 ,
			         L08 ,
			         L09 ,
			         L10 ,
			         GeneralDesc ,
			         sub.GD9 ,
			         sub.CATA_LOB ,
			         sub.PLCY_NBR ,
			         sub.TRANSACTIONICP ,
			         sub.CommissionICP ,
			         sub.FetICP ,                
			         sub.ContraCreditDebit ,
			         SubjectToICPAssumption,
					 sub.dateadded, sub.GD8  HAVING  SUM(sub.Amount) <> 0;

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

	COMMIT TRANSACTION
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
	@ps_parameter=@SrcSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
