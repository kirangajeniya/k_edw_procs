-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly_v6



CREATE  PROCEDURE   [dbo].[usp_Insert_Subledger_IBNR_Monthly_v6]
		@Period VARCHAR(07) 
AS				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Monthlyl]  for a given periods
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl
**  
**      IBNR Gross Monthly Payments					Treatment ID 33   
**      Monthly Gross ALAE IBNR Payments			Treatment ID 34  
**      Monthly CEDED IBNR Payments					Treatment ID 35 
**      Monthly ULAE IBNR						    Treatment ID 36 
**		Monthly IBNR ALEA Payments					Treatment ID 61
**      Monthly IBNR CEDED ALAE						Treatment ID 60 
**      Monthly Ceded ALAE							Treatment ID 62 

** 
** **     10/29/2015   Pavan,Ramanpreet,Srikant,Sekar	Updated the montly treatments for new l-codes,mbu,reporting amount and gd1 columns for sun6 

**********************************************************************************/

	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
BEGIN TRY 

	BEGIN TRANSACTION
	
				----------------------------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 -----------------------------------------
	/* Changes Made By Sekhar for Sun6 */

		INSERT INTO [Accounting].[dbo].[SubLedger_v6]
						   ([AccountingTreatmentID]
						   ,[Period]
						   ,[AccountCode]
						   ,[TransactionDate]
						   ,[Amount]
						   ,[DebitCredit]
						   ,[ConversionCode]
						   ,[ConversionRate]
						   ,[OtherAmount]
						   ,[JournalType]
						   ,[JournalSource]
						   ,[TransactionReference]
						   ,[Description]
						   ,[LegalEntity]						  
						   ,[SubjectToPooling] 
						   ,[DueDate]
						   ,[DateAdded]
						   ,[CATA_LOB]
						   ,[SourceSystem]
						   ,[Policy_Number],							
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
							GeneralDesc) 
					
					SELECT 
					 admn.AccountingTreatmentID
					 ,ibnr.Period
					 ,admn.AccountCode as AccountCode
					 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date	
					 ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)					 
									
					    as Amount,
					 CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit ,
					 ibnr.OrigCurCode  as CurrencyCode,
					 null		  
					   as ConverstionRate -- This will always be 1 for IBNR					  
					 ,Round(ibnr.GrossIBNRChange_Total_OrigCur  * admn.Multiplier,2)	 as OtherAmount 
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					 end as JournalType                                                                              
					 ,admn.JournalSource as JournalSource					
					  
					 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='20301'   then '20125'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='50901'   then '50125'                    
							Else   'IBNR'   
					  End as TransactionReference,  
		  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else 'Monthly Gross IBNR - IBNR'     
					  
					 End as Description
					 ,IBNR.MBU	 as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
					 --,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
					 --ELSE ibnr.ANAL_T1	 
					 --END as ANAL_T1  -- Business Type 
					 
					      
				     ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
						END	 as SubjectToPooling
				     ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
				     ,GETDATE() as DateAdded
				     ,ibnr.ANAL_T2 as CATA_LOB
				     ,admn.SourceSystem  as SourceSystem
				     ,cast(' ' as varchar(75)) as Policy_Number ,
					ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	              
						FROM (SELECT Period, 
											PolicySource, 
											legal.LegalEntityCode as LegalEntity, 
											MBU  as SourceLegalEntity,
											Description, 
											ANAL_T1, 
											ANAL_T2, 
											AccidentYear, 
											AssumedDirectFlag, 
											StateCode, 
											TransactionASLOB, 
											GrossIBNRChange_Total_OrigCur,
											 GrossIBNRChange_Total,  CededIBNRChange_Total,OrigCurCode, PolicyYear
											,RiskLocationCountry,MBU,isnull(L01,'') L01,
															isnull(L02,'') L02,
															isnull(L03,'') L03,
															isnull(L04,'') L04,
															isnull(L05,'') L05,
															isnull(L06,'') L06,
															isnull(L07,'') L07,
															isnull(L08,'') L08,
															isnull(L09,'') L09,
															isnull(L10,'') L10,
															isnull(GD1,'') GD1 
							--SUM(CEDEDPREMIUM * RPTCURR1) as RPT_AMT_3,				
							--SUM(CEDEDPREMIUM * RPTCURR2) as RPT_AMT_4			
												from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity 
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1															
										--Join 
										--	(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										--			on BM.EdwBranchCode = ANAL_T7										
										WHERE PolicySource = 'DRAGON' 
										and PERIOD = @Period

										and (GrossIBNRChange_Total <> 0 or GrossIBNRChange_total_origcur <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
							JOIN (SELECT AT.AccountingTreatmentID, 
												cnt.AccountCode, 
												cnt.Multiplier, 
												cnt.CreditDebit, 
												cnt.ContraCreditDebit,
												'USD' AS CONVERSIONCODE, 
												1.00 AS CONVERSIONRATE, 
												cus.JournalType, 
												cus.JournalTypeYE, 
												cus.JournalSource,
												cus.SourceSystem, 
												cnt.SunGardAccountCode,
												cus.LegalEntity as legalEntity
												--legal.EdwLegalEntityCode	as SourceLegalEntity
											FROM  admin.AccountingTreatmentCustomizations_v6 cus
											--inner join DM_DataStandard.SunGL.LegalEntityMap legal  -- Map Legal Entity Codes between EDW & SunGL
											--		ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													--and    cnt.LegalEntity = cus.LegalEntityCode   
											inner join  admin.AccountingTreatment_v6 at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Gross IBNR'  and SunGardAccountCode ='')  admn --  AccountingTreatmentid = 33 
										ON ibnr.MBU = admn.LegalEntity	and ibnr.SourceLegalEntity = admn.legalEntity  
										 
								LEFT OUTER JOIN
										DM_DataStandard.SunGL.StateMap st  -- Uses the Data Standard's State Mapping Tables
											ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
								LEFT OUTER JOIN
									 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
											 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
											 
								Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.ISOCode COLLATE SQL_Latin1_General_CP1_CI_AS  =IBNR.OrigCurCode  
								LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode

	

					       
				----------------------------------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 ----------------------------------------
			/* Changes Made By Srikant/Ramanpreet for Sun6 */

INSERT INTO [ACCOUNTING].[DBO].[SUBLEDGER_V6]
([ACCOUNTINGTREATMENTID]
,[PERIOD]
,[ACCOUNTCODE]
,[TRANSACTIONDATE]
,[AMOUNT]
,[DEBITCREDIT]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,[OTHERAMOUNT]
,[JOURNALTYPE]
,[JOURNALSOURCE]
,[TRANSACTIONREFERENCE]
,[DESCRIPTION]
,[LEGALENTITY]                                        
,[SUBJECTTOPOOLING] 
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,[SOURCESYSTEM]
,[POLICY_NUMBER],                                          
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
    GENERALDESC) 


 SELECT 

ADMN.ACCOUNTINGTREATMENTID
,PERIOD
,ADMN.ACCOUNTCODE AS ACCOUNTCODE
,CONVERT(VARCHAR(10), GETDATE(),112)  -- YYYYMMDD OF CURRENT DATE
,ROUND(GROSS_ALAE_AMT * ADMN.MULTIPLIER,2) AS AMOUNT
,CASE WHEN GROSS_ALAE_AMT > 0 THEN CREDITDEBIT ELSE CONTRACREDITDEBIT END AS CREDITDEBIT                      
,IBNR.ORIGCURCODE AS CURRENCYCODE -- THIS WILL ALWAYS BE USD FOR IBNR
,NULL AS CONVERSTIONRATE -- THIS WILL ALWAYS BE 1 FOR IBNR
,ROUND(CAST(GROSS_ALAE_AMT_ORIGCUR AS DECIMAL(19,2)) * ADMN.MULTIPLIER, 2) AS OTHERAMOUNT -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
,CASE WHEN SUBSTRING(IBNR.PERIOD,5,3) = '012'
THEN ADMN.JOURNALTYPEYE
ELSE  ADMN.JOURNALTYPE     
END AS JOURNALTYPE                                                                                
,ADMN.JOURNALSOURCE
                           
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN --'21125' --CATA COMPANIES
	CASE ADMN.ACCOUNTCODE
		WHEN '20352' THEN '21125'
		WHEN '50952' THEN '51125'
	END
ELSE  'IBNR'
END AS TRANSACTIONREFERENCE
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN -- 'CATA COMPANIES'
IBNR.DESCRIPTION 
ELSE  'MONTHLY IBNR ALAE - IBNR'
END AS DESCRIPTION

,IBNR.MBU    AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
                                                                  
,CASE WHEN IBNR.L01 = 'USL'  AND IBNR.POLICYYEAR < 2010 --Pooling for DSI data
THEN 1 
ELSE  0
END AS SUBJECTTOPOOLING
,NULL AS DUEDATE -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
,GETDATE() AS DATEADDED
,IBNR.ANAL_T2 AS CATA_LOB
,ADMN.SOURCESYSTEM AS SOURCESYSTEM
,CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER
, IBNR.L01,
IBNR.L02,
IBNR.L03,
IBNR.L04,
IBNR.L05,
IBNR.L06,
IBNR.L07,
IBNR.L08,
IBNR.L09,
IBNR.L10,
IBNR.GD1            

FROM  

(SELECT PERIOD, 
POLICYSOURCE, 
FINPRODGROUP AS DESCRIPTION, 
ANAL_T2, 
GROSS_ALAE_AMT, 
GROSS_ALAE_AMT_ORIGCUR,
POLICYYEAR,
RISKLOCATIONCOUNTRY,
ORIGCURCODE,
MBU,
ISNULL(L01,'') L01,
ISNULL(L02,'') L02,
ISNULL(L03,'') L03,
ISNULL(L04,'') L04,
ISNULL(L05,'') L05,
ISNULL(L06,'') L06,
ISNULL(L07,'') L07,
ISNULL(L08,'') L08,
ISNULL(L09,'') L09,
ISNULL(L10,'') L10,
ISNULL(GD1,'') GD1 
                 
FROM   IBNR.DBO.ALAE_MONTHLY_SUNGL_STAGING -- FACT TABLE

                                                                                                                                   
WHERE POLICYSOURCE = 'DRAGON' 
AND PERIOD = @PERIOD
AND (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0)) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 

JOIN (SELECT AT.ACCOUNTINGTREATMENTID, 
CNT.ACCOUNTCODE, 
CNT.MULTIPLIER, 
CNT.CREDITDEBIT, 
CNT.CONTRACREDITDEBIT,
CUS.JOURNALTYPE, 
CUS.JOURNALTYPEYE, 
CUS.JOURNALSOURCE, 
CUS.SOURCESYSTEM, 
CNT.SUNGARDACCOUNTCODE,
CUS.LEGALENTITY AS LEGALENTITY
                                                                                  
                                                                                 
FROM  ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUS
                                                                              
INNER JOIN  ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CNT -- LOAD OUR ACCOUNTING TREATMENT
ON CUS.ACCOUNTINGTREATMENTID = CNT.ACCOUNTINGTREATMENTID
                                                                                         --AND    CNT.LEGALENTITY = LEGAL.ALAELEGALENTITYCODE   
INNER JOIN  ADMIN.ACCOUNTINGTREATMENT_V6 AT -- ACCOUNTING TREATMENT
 ON   CNT.ACCOUNTINGTREATMENTID = AT.ACCOUNTINGTREATMENTID
WHERE  AT.SUBJECTAREA     = 'IBNR'
AND CUS.SOURCESYSTEM = 'DRAGON'      
AND AT.TREATMENT = 'MONTHLY GROSS IBNR ALAE' ) ADMN --  ACCOUNTINGTREATMENTID = 34 
 
ON IBNR.MBU = ADMN.LEGALENTITY     

	

				----------------------------------------  Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 ---------------------------------------
				
				/* SUN6 CHANGES MADE BY RAMANPREET */

INSERT INTO [ACCOUNTING].[DBO].[SUBLEDGER_V6]
([ACCOUNTINGTREATMENTID]
,[PERIOD]
,[ACCOUNTCODE]
,[TRANSACTIONDATE]
,[AMOUNT]
,[DEBITCREDIT]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,[OTHERAMOUNT]
,[JOURNALTYPE]
,[JOURNALSOURCE]
,[TRANSACTIONREFERENCE]
,[DESCRIPTION]
,[LEGALENTITY]
,[L_01]
,[L_02]
,[L_03]
,[L_04]
,[L_05]
,[L_06]
,[L_07]
,[L_08]
,[L_09]
,[L_10]
,[SUBJECTTOPOOLING] 
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB] 
,[SOURCESYSTEM]
,[POLICY_NUMBER] 
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC] ) 

SELECT 
ADMN.ACCOUNTINGTREATMENTID
,PERIOD
,ADMN.ACCOUNTCODE AS ACCOUNTCODE
,CONVERT(VARCHAR(10), GETDATE(),112)  -- YYYYMMDD OF CURRENT DATE
,ROUND(GROSS_ALAE_AMT * ADMN.MULTIPLIER, 2)  AS AMOUNT
,CASE WHEN GROSS_ALAE_AMT > 0 THEN CREDITDEBIT ELSE CONTRACREDITDEBIT END AS CREDITDEBIT                      
,IBNR.ORIGCURCODE AS CURRENCYCODE -- THIS WILL ALWAYS BE USD FOR IBNR
,NULL AS CONVERSTIONRATE -- THIS WILL ALWAYS BE 1 FOR IBNR
,ROUND(CAST(GROSS_ALAE_AMT_ORIGCUR AS DECIMAL(19,2)) * ADMN.MULTIPLIER, 2) AS OTHERAMOUNT -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
,CASE WHEN SUBSTRING(IBNR.PERIOD,5,3) = '012'
	THEN ADMN.JOURNALTYPEYE
	ELSE  ADMN.JOURNALTYPE	
END AS JOURNALTYPE                                                                                          
,ADMN.JOURNALSOURCE
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN
	CASE ADMN.ACCOUNTCODE
		WHEN '20301' THEN '20125'
		WHEN '50901' THEN '50125'
	END
	ELSE  'IBNR'
END AS TRANSACTIONREFERENCE
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN
	IBNR.DESCRIPTION 
	ELSE  'MONTHLY IBNR ALAE - IBNR'
END AS DESCRIPTION
,IBNR.MBU AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
,L01 AS [L_01]
,L02 AS [L_02]
,L03 AS [L_03]
,L04 AS [L_04]
,L05 AS [L_05]
,L06 AS [L_06]
,L07 AS [L_07]
,L08 AS [L_08]
,L09 AS [L_09]
,L10 AS [L_10]
,CASE WHEN IBNR.L01 = 'USL'  AND IBNR.POLICYYEAR < 2010
	THEN 1 
	ELSE  0
END AS SUBJECTTOPOOLING
,NULL AS DUEDATE  -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
,GETDATE() AS DATEADDED
,IBNR.ANAL_T2 AS CATA_LOB
,ADMN.SOURCESYSTEM AS SOURCESYSTEM
,CAST(' ' AS VARCHAR(75))AS POLICY_NUMBER 
,NULL AS [REPORTINGAMOUNT_3]  
,NULL AS [REPORTINGAMOUNT_4]   
,GD1 AS  [GENERALDESC]

FROM (

SELECT PERIOD, 
POLICYSOURCE, 
FINPRODGROUP AS DESCRIPTION, 
ANAL_T2, 
GROSS_ALAE_AMT,
GROSS_ALAE_AMT_ORIGCUR, 
POLICYYEAR,
ORIGCURCODE,
MBU,
ISNULL(L01,'') L01,
ISNULL(L02,'') L02,
ISNULL(L03,'') L03,
ISNULL(L04,'') L04,
ISNULL(L05,'') L05,
ISNULL(L06,'') L06,
ISNULL(L07,'') L07,
ISNULL(L08,'') L08,
ISNULL(L09,'') L09,
ISNULL(L10,'') L10,
ISNULL(GD1,'') GD1 

FROM   IBNR.DBO.ALAE_MONTHLY_SUNGL_STAGING -- FACT TABLE

WHERE POLICYSOURCE = 'DRAGON' 
AND PERIOD =  @PERIOD
AND (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0)
) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 

JOIN 

(SELECT AT.ACCOUNTINGTREATMENTID, 
CNT.ACCOUNTCODE, 
CNT.MULTIPLIER, 
CNT.CREDITDEBIT, 
CNT.CONTRACREDITDEBIT,
CUS.JOURNALTYPE, 
CUS.JOURNALTYPEYE, 
CUS.JOURNALSOURCE,
CUS.SOURCESYSTEM,  
CUS.LEGALENTITY AS LEGALENTITY
		
FROM  ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUS

INNER JOIN  ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CNT -- LOAD OUR ACCOUNTING TREATMENT
ON 	CUS.ACCOUNTINGTREATMENTID = CNT.ACCOUNTINGTREATMENTID


INNER JOIN  ADMIN.ACCOUNTINGTREATMENT_V6 AT -- ACCOUNTING TREATMENT
ON   CNT.ACCOUNTINGTREATMENTID = AT.ACCOUNTINGTREATMENTID

WHERE  AT.SUBJECTAREA     = 'IBNR'
AND CUS.SOURCESYSTEM = 'DRAGON'	
AND AT.TREATMENT = 'MONTHLY IBNR ALAE')  ADMN --  ACCOUNTINGTREATMENTID = 61 
ON IBNR.MBU = ADMN.LEGALENTITY  --AND IBNR.SOURCELEGALENTITY = ADMN.SOURCELEGALENTITY      
					      	      
				 
				----------------------------------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35 US Business (NO AWA Data) ---------------------------------------
		/* SUN6 CHANGES MADE BY RAMANPREET */

INSERT INTO [ACCOUNTING].[DBO].[SUBLEDGER_V6]
([ACCOUNTINGTREATMENTID]
,[PERIOD]
,[ACCOUNTCODE]
,[TRANSACTIONDATE]
,[AMOUNT]
,[DEBITCREDIT]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,[OTHERAMOUNT]
,[JOURNALTYPE]
,[JOURNALSOURCE]
,[TRANSACTIONREFERENCE]
,[DESCRIPTION]
,[LEGALENTITY]
,[L_01]
,[L_02]
,[L_03]
,[L_04]
,[L_05]
,[L_06]
,[L_07]
,[L_08]
,[L_09]
,[L_10]
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC]
,[SUBJECTTOPOOLING]  
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,[SOURCESYSTEM]
,[POLICY_NUMBER] ) 

SELECT 

ADMN.ACCOUNTINGTREATMENTID
,PERIOD
,ADMN.ACCOUNTCODE AS ACCOUNTCODE
,CONVERT(VARCHAR(10), GETDATE(),112)  -- YYYYMMDD OF CURRENT DATE
					 
,ROUND(CEDEDIBNRCHANGE_TOTAL * ADMN.MULTIPLIER, 2)  AS AMOUNT
,CASE WHEN CEDEDIBNRCHANGE_TOTAL > 0 THEN CREDITDEBIT ELSE CONTRACREDITDEBIT END AS CREDITDEBIT                      
,IBNR.ORIGCURCODE AS CURRENCYCODE -- THIS WILL ALWAYS BE USD FOR IBNR
,NULL AS CONVERSTIONRATE -- THIS WILL ALWAYS BE 1 FOR IBNR IF NOT CANADA DATA
,ROUND(CAST(CEDEDIBNRCHANGE_TOTAL_ORIGCUR AS DECIMAL(19,2)) * ADMN.MULTIPLIER, 2) AS OTHERAMOUNT -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
,CASE WHEN SUBSTRING(IBNR.PERIOD,5,3) = '012'
THEN ADMN.JOURNALTYPEYE
ELSE  ADMN.JOURNALTYPE	
END AS JOURNALTYPE                                                                              
,ADMN.JOURNALSOURCE

,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN '20335'
ELSE  'IBNR'
END AS TRANSACTIONREFERENCE
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN
IBNR.DESCRIPTION 
ELSE  'MONTHLY CEDED - IBNR '

END AS DESCRIPTION
		  
,IBNR.MBU AS LEGALENTITY             
,L01 AS [L_01]
,L02 AS [L_02]
,L03 AS [L_03]
,L04 AS [L_04]
,L05 AS [L_05]
,L06 AS [L_06]
,L07 AS [L_07]
,L08 AS [L_08]
,L09 AS [L_09]
,L10 AS [L_10] 
,NULL AS [REPORTINGAMOUNT_3]
,NULL AS [REPORTINGAMOUNT_4]
,GD1 AS [GENERALDESC]    
,CASE WHEN IBNR.L01 = 'USL'  AND IBNR.POLICYYEAR < 2010
THEN 1 
ELSE  0
END AS SUBJECTTOPOOLING
,NULL AS DUEDATE -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
,GETDATE() AS DATEADDED
,IBNR.ANAL_T2 AS CATA_LOB
,ADMN.SOURCESYSTEM AS SOURCESYSTEM
,CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER              

FROM (SELECT PERIOD, 
POLICYSOURCE, 
DESCRIPTION, 
ANAL_T2, 
CEDEDIBNRCHANGE_TOTAL,
CEDEDIBNRCHANGE_TOTAL_ORIGCUR, 
POLICYYEAR,
RISKLOCATIONCOUNTRY,
ORIGCURCODE,
IBNR.DBO.IBNR_MONTHLY_SUNGL_STAGING .MBU,
ISNULL(L01,'') L01,
ISNULL(L02,'') L02,
ISNULL(L03,'') L03,
ISNULL(L04,'') L04,
ISNULL(L05,'') L05,
ISNULL(L06,'') L06,
ISNULL(L07,'') L07,
ISNULL(L08,'') L08,
ISNULL(L09,'') L09,
ISNULL(L10,'') L10,
ISNULL(GD1,'') GD1 

FROM  IBNR.DBO.IBNR_MONTHLY_SUNGL_STAGING -- FACT TABLE
					
WHERE POLICYSOURCE = 'DRAGON' 
AND PERIOD = @PERIOD
--AND ANAL_T1 <> 'I'   -- ONLY INCLUDE US BUSUINESS (I == INTERNATIONAL)
AND (CEDEDIBNRCHANGE_TOTAL <> 0 OR CEDEDIBNRCHANGE_TOTAL_ORIGCUR <> 0)) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 

JOIN 
(SELECT AT.ACCOUNTINGTREATMENTID, 
CNT.ACCOUNTCODE, 
CNT.MULTIPLIER, 
CNT.CREDITDEBIT, 
CNT.CONTRACREDITDEBIT,
CUS.JOURNALTYPE, 
CUS.JOURNALTYPEYE, 
CUS.JOURNALSOURCE, 
CUS.SOURCESYSTEM, 
CUS.LEGALENTITY AS LEGALENTITY		

FROM  ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUS
	
INNER JOIN  ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CNT -- LOAD OUR ACCOUNTING TREATMENT

ON 	CUS.ACCOUNTINGTREATMENTID = CNT.ACCOUNTINGTREATMENTID
   
INNER JOIN  ADMIN.ACCOUNTINGTREATMENT_V6 AT -- ACCOUNTING TREATMENT
ON   CNT.ACCOUNTINGTREATMENTID = AT.ACCOUNTINGTREATMENTID

WHERE  AT.SUBJECTAREA     = 'IBNR'
AND CUS.SOURCESYSTEM = 'DRAGON'	
AND AT.TREATMENT = 'MONTHLY CEDED IBNR') ADMN
--AND CUS.LEGALENTITY <> 'AWA' )  ADMN --  ACCOUNTINGTREATMENTID = 35 
ON IBNR.MBU = ADMN.LEGALENTITY 

					      
				 ----------------------------------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 ------------------------------------------

				 /* SUN6 CHANGES MADE BY PAWAN */

				 INSERT INTO [Accounting].[dbo].[SubLedger_V6]
						   ([AccountingTreatmentID]
						   ,[Period]
						   ,[AccountCode]
						   ,[TransactionDate]
						   ,[Amount]
						   ,[DebitCredit]
						   ,[ConversionCode]
						   ,[ConversionRate]
						   ,[OtherAmount]
						   ,[JournalType]
						   ,[JournalSource]
						   ,[TransactionReference]
						   ,[Description]
						   ,[LegalEntity]
						   ,[L_01]
						   ,[L_02]
						   ,[L_03]
						   ,[L_04]
						   ,[L_05]
						   ,[L_06]
						   ,[L_07]
						   ,[L_08]
						   ,[L_09]
						   ,[L_10]
						   ,[SubjectToPooling] 
						   ,[DueDate]
						   ,[DateAdded]
						   ,[CATA_LOB] 
						   ,[SourceSystem]
						   ,[Policy_Number] 
						   ,[ReportingAmount_3]
						   ,[ReportingAmount_4]
						   ,[GeneralDesc] ) 
				 SELECT 
					 admn.AccountingTreatmentID
					 ,Period
					 ,admn.AccountCode as AccountCode
					 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
					 ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2) as Amount
					 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,ibnr.origcurcode as CurrencyCode -- This will always be USD for IBNR
					 ,null as ConverstionRate -- This will always be 1 for IBNR
/*
					 ,Case when RiskLocationCountry = 'CANADA' Then Round(CEDED_ALAE_AMT/Gc.ExchangeRate * admn.Multiplier, 2)
					 Else Round(CEDED_ALAE_AMT * admn.Multiplier, 2) 
					 End as OtherAmount
*/					 
					 ,Round(Cast(CEDED_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					 end as JournalType                                                                        
					 ,admn.JournalSource
					 ,'IBNR' as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
							Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					 ,ibnr.MBU as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,L01 as [L_01]
					 ,L02 as [L_02]
					 ,L03 as [L_03]
					 ,L04 as [L_04]
					 ,L05 as [L_05]
					 ,L06 as [L_06]
					 ,L07 as [L_07]
					 ,L08 as [L_08]
					 ,L09 as [L_09]
					 ,L10 as [L_10]
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					 END as SubjectToPooling
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
					 ,NULL as [ReportingAmount_3]  
					 ,NULL as [ReportingAmount_4]   
					 ,GD1 as  [GeneralDesc]
				FROM (SELECT Period, 
											PolicySource, 
											legal.ALAELegalEntityCode as LegalEntity, 
											LegalEntity  as SourceLegalEntity,
											FinProdGroup as Description, 
											ANAL_T1, 
											ANAL_T2, 
											AccidentYear, 
											AssumedDirectFlag, 
											StateCode, 
											TransactionASLOB, 
											BM.BranchCode as ANAL_T7,CEDED_ALAE_AMT,CEDED_ALAE_AMT_origcur, PolicyYear
											,RiskLocationCountry
											,origcurcode
											,MBU
											,L01
											,L02
											,L03
											,L04
											,L05
											,L06
											,L07
											,L08
											,L09
											,L10,
											GD1
										from   IBNR.dbo.ALAE_Monthly_SunGL_Staging  -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1															
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
							WHERE PolicySource = 'DRAGON' 
								  and PERIOD = @PERIOD
								  and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_origcur <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
							JOIN (SELECT AT.AccountingTreatmentID, 
												cnt.AccountCode, 
												cnt.Multiplier, 
												cnt.CreditDebit, 
												cnt.ContraCreditDebit,
												'USD' AS CONVERSIONCODE, 
												1.00 AS CONVERSIONRATE, 
												cus.JournalType, 
												cus.JournalTypeYE, 
												cus.JournalSource, 
												cus.SourceSystem, 
												cnt.SunGardAccountCode,
												cus.LegalEntity as LegalEntity,
												cus.LegalEntity	as SourceLegalEntity		
											FROM  admin.AccountingTreatmentCustomizations_V6 cus
											Inner Join  admin.AccountingTreatmentControl_V6 cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
											inner join  admin.AccountingTreatment_V6 at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'
												AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
												AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
										ON ibnr.MBU = admn.LegalEntity -- and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
						    
						    --Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								  --     on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								  --     and GC.CurrencyCode ='CAD'      
						    
							LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode    


				        
				----------------------------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 -------------------------------------------
				/*SUN6 CHANGES MADE BY RAMANPREET */


INSERT INTO [ACCOUNTING].[DBO].[SUBLEDGER_V6]
([ACCOUNTINGTREATMENTID]
,[PERIOD]
,[ACCOUNTCODE]
,[TRANSACTIONDATE]
,[AMOUNT]
,[DEBITCREDIT]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,[OTHERAMOUNT]
,[JOURNALTYPE]
,[JOURNALSOURCE]
,[TRANSACTIONREFERENCE]
,[DESCRIPTION]
,[LEGALENTITY]
,[L_01]
,[L_02]
,[L_03]
,[L_04]
,[L_05]
,[L_06]
,[L_07]
,[L_08]
,[L_09]
,[L_10]
,[SUBJECTTOPOOLING] 
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB] 
,[SOURCESYSTEM]
,[POLICY_NUMBER] 
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC] ) 

SELECT 

ADMN.ACCOUNTINGTREATMENTID
,IBNR.PERIOD
,ADMN.ACCOUNTCODE AS ACCOUNTCODE
,CONVERT(VARCHAR(10), GETDATE(),112)  -- YYYYMMDD OF CURRENT DATE
					 
,ROUND(CEDED_ALAE_AMT * ADMN.MULTIPLIER, 2)  AS AMOUNT
,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CREDITDEBIT ELSE CONTRACREDITDEBIT END AS CREDITDEBIT                      
,ORIGCURCODE AS CURRENCYCODE -- THIS WILL ALWAYS BE USD FOR IBNR
,NULL AS CONVERSTIONRATE -- THIS WILL ALWAYS BE 1 FOR IBNR
,ROUND(CAST(CEDED_ALAE_AMT_ORIGCUR AS DECIMAL(19,2)) * ADMN.MULTIPLIER, 2) AS OTHERAMOUNT -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
,CASE WHEN SUBSTRING(IBNR.PERIOD,5,3) = '012'
THEN ADMN.JOURNALTYPEYE
ELSE  ADMN.JOURNALTYPE	
END AS JOURNALTYPE                                                                       
,ADMN.JOURNALSOURCE

,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN
CASE ADMN.ACCOUNTCODE
WHEN '14851' THEN '21325'
WHEN '51151' THEN '51325'
END
ELSE  'IBNR'
END AS TRANSACTIONREFERENCE
,CASE WHEN IBNR.L01	IN ('DCI', 'DCS', 'DPR') THEN
IBNR.DESCRIPTION 
ELSE  'MONTHLY CEDED ALAE - IBNR '
END AS DESCRIPTION
--,ADMN.LEGALENTITY AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
					
,IBNR.MBU AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
,L01 AS [L_01]
,L02 AS [L_02]
,L03 AS [L_03]
,L04 AS [L_04]
,L05 AS [L_05]
,L06 AS [L_06]
,L07 AS [L_07]
,L08 AS [L_08]
,L09 AS [L_09]
,L10 AS [L_10],
CASE WHEN IBNR.L01 = 'USL'  AND IBNR.POLICYYEAR < 2010
THEN 1 
ELSE  0
END AS SUBJECTTOPOOLING
,NULL AS DUEDATE  -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
,GETDATE() AS DATEADDED
,IBNR.ANAL_T2  AS CATA_LOB
,ADMN.SOURCESYSTEM AS SOURCESYSTEM
,CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER 
,NULL AS [REPORTINGAMOUNT_3],
NULL AS [REPORTINGAMOUNT_4],
GD1 AS [GENERALDESC]          

FROM

 (SELECT PERIOD, 
POLICYSOURCE, 
FINPRODGROUP AS DESCRIPTION, 
ANAL_T2, 
CEDED_ALAE_AMT,
CEDED_ALAE_AMT_ORIGCUR, 
POLICYYEAR
,RISKLOCATIONCOUNTRY
,ORIGCURCODE
,MBU
,L01
,L02
,L03
,L04
,L05
,L06
,L07
,L08
,L09
,L10,
GD1

FROM   IBNR.DBO.ALAE_MONTHLY_SUNGL_STAGING -- FACT TABLE
												  		
JOIN 
(SELECT DISTINCT BRANCHCODE,EDWBRANCHCODE FROM DM_DATASTANDARD.SUNGL.BRANCHMAP) BM
ON BM.EDWBRANCHCODE = ANAL_T7											

WHERE POLICYSOURCE = 'DRAGON' 
AND PERIOD = @PERIOD
AND (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0 )) IBNR           -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 

JOIN (SELECT AT.ACCOUNTINGTREATMENTID, 
CNT.ACCOUNTCODE, 
CNT.MULTIPLIER, 
CNT.CREDITDEBIT, 
CNT.CONTRACREDITDEBIT,
CUS.JOURNALTYPE, 
CUS.JOURNALTYPEYE, 
CUS.JOURNALSOURCE,
CUS.SOURCESYSTEM,  
CUS.LEGALENTITY AS LEGALENTITY
	
FROM  ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUS
	
INNER JOIN  ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CNT -- LOAD OUR ACCOUNTING TREATMENT
ON 	CUS.ACCOUNTINGTREATMENTID = CNT.ACCOUNTINGTREATMENTID

   
INNER JOIN  ADMIN.ACCOUNTINGTREATMENT_V6 AT -- ACCOUNTING TREATMENT
ON   CNT.ACCOUNTINGTREATMENTID = AT.ACCOUNTINGTREATMENTID
WHERE  AT.SUBJECTAREA     = 'IBNR'
AND CUS.SOURCESYSTEM = 'DRAGON'	
AND CNT.ACTIVE = 1 -- ONLY GET ACTIVE ENTRIES. DISABLED THE ZSTAT ENTRIES FOR CATA ENTITIES IN THE CONTROL TABLE. ADDING THIS ACTIVE FLAG FOR PROCEDURE TO TAKE CARE.
AND AT.TREATMENT = 'MONTHLY CEDED ALAE')  ADMN --  ACCOUNTINGTREATMENTID = 62 
ON IBNR.MBU = ADMN.LEGALENTITY --AND IBNR.SOURCELEGALENTITY = ADMN.SOURCELEGALENTITY      



----------------------------------------  INSERT MONTHLY ULAE IBNR -- TREATMENT ID 36 -----------------------------------------
/*SUN6 CHANGES MADE BY RAMANPREET */

INSERT INTO [ACCOUNTING].[DBO].[SUBLEDGER_V6]
([ACCOUNTINGTREATMENTID]
,[PERIOD]
,[ACCOUNTCODE]
,[TRANSACTIONDATE]
,[AMOUNT]
,[DEBITCREDIT]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,[OTHERAMOUNT]
,[JOURNALTYPE]
,[JOURNALSOURCE]
,[TRANSACTIONREFERENCE]
,[DESCRIPTION]
,[LEGALENTITY]						  
,[SUBJECTTOPOOLING] 
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,[SOURCESYSTEM]
,[POLICY_NUMBER],							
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
GENERALDESC) 
SELECT 
ADMN.ACCOUNTINGTREATMENTID
,PERIOD
,ADMN.ACCOUNTCODE AS ACCOUNTCODE
,CONVERT(VARCHAR(10), GETDATE(),112)  -- YYYYMMDD OF CURRENT DATE
,ROUND([ULAE_AMT] * ADMN.MULTIPLIER, 2) AS AMOUNT
,CASE WHEN [ULAE_AMT] > 0 THEN CREDITDEBIT ELSE CONTRACREDITDEBIT END AS CREDITDEBIT                      
,IBNR.ORIGCURCODE  AS CURRENCYCODE
,NULL AS CONVERSTIONRATE -- THIS WILL ALWAYS BE 1 FOR IBNR
,ROUND([ULAE_AMT_ORIGCUR] * ADMN.MULTIPLIER, 2)  AS OTHERAMOUNT -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
,ADMN.JOURNALTYPE	AS JOURNALTYPE                                                                              
,ADMN.JOURNALSOURCE
,CASE WHEN IBNR.L01 IN ('DPR','DCI','DCS') AND ADMN.ACCOUNTCODE='20351'   THEN '21415'   
WHEN IBNR.L01 IN ('DPR','DCI','DCS') AND ADMN.ACCOUNTCODE='50951'   THEN '51415'                    
ELSE   'IBNR'   
END AS TRANSACTIONREFERENCE,  
		  
CASE WHEN IBNR.L01 IN ('DPR','DCI','DCS')    THEN   IBNR.DESCRIPTION                   
ELSE 'MONTHLY ULAE - IBNR'     
					  
END AS DESCRIPTION
,IBNR.MBU AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME

,CASE WHEN IBNR.L01 = 'USL'  AND IBNR.POLICYYEAR < 2010
THEN 1 
ELSE  0
END	 AS SUBJECTTOPOOLING
,NULL AS DUEDATE -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
,GETDATE() AS DATEADDED
,IBNR.ANAL_T2 AS CATA_LOB
,ADMN.SOURCESYSTEM  AS SOURCESYSTEM
,CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER ,
IBNR.L01,
IBNR.L02,
IBNR.L03,
IBNR.L04,
IBNR.L05,
IBNR.L06,
IBNR.L07,
IBNR.L08,
IBNR.L09,
IBNR.L10,
IBNR.GD1	              
					          
FROM (SELECT PERIOD, 
POLICYSOURCE, 
FINPRODGROUP AS DESCRIPTION, 
ANAL_T2,
ACCIDENTYEAR, 
[ULAE_AMT],
ORIGCURCODE,
[ULAE_AMT_ORIGCUR],
POLICYYEAR,
RISKLOCATIONCOUNTRY
,MBU,ISNULL(L01,'') L01,
ISNULL(L02,'') L02,
ISNULL(L03,'') L03,
ISNULL(L04,'') L04,
ISNULL(L05,'') L05,
ISNULL(L06,'') L06,
ISNULL(L07,'') L07,
ISNULL(L08,'') L08,
ISNULL(L09,'') L09,
ISNULL(L10,'') L10,
ISNULL(GD1,'') GD1 
FROM   IBNR.DBO.ULAE_MONTHLY_SUNGL_STAGING -- FACT TABLE
												  		
--JOIN 
--(SELECT DISTINCT BRANCHCODE,EDWBRANCHCODE FROM DM_DATASTANDARD.SUNGL.BRANCHMAP) BM
--ON BM.EDWBRANCHCODE = ANAL_T7											
WHERE POLICYSOURCE = 'DRAGON' 
AND PERIOD = @PERIOD
AND ([ULAE_AMT] <> 0 OR [ULAE_AMT_ORIGCUR] <> 0)) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 
JOIN (SELECT AT.ACCOUNTINGTREATMENTID, 
CNT.ACCOUNTCODE, 
CNT.MULTIPLIER, 
CNT.CREDITDEBIT, 
CNT.CONTRACREDITDEBIT,
CUS.JOURNALTYPE, 
CUS.JOURNALTYPEYE, 
CUS.JOURNALSOURCE, 
CUS.SOURCESYSTEM, 
CUS.LEGALENTITY AS LEGALENTITY
														
FROM  ADMIN.ACCOUNTINGTREATMENTCUSTOMIZATIONS_V6 CUS
												
INNER JOIN  ADMIN.ACCOUNTINGTREATMENTCONTROL_V6 CNT -- LOAD OUR ACCOUNTING TREATMENT
ON 	CUS.ACCOUNTINGTREATMENTID = CNT.ACCOUNTINGTREATMENTID

											
INNER JOIN  ADMIN.ACCOUNTINGTREATMENT_V6 AT  -- ACCOUNTING TREATMENT
ON   CNT.ACCOUNTINGTREATMENTID = AT.ACCOUNTINGTREATMENTID
											
WHERE  AT.SUBJECTAREA     = 'IBNR'
AND CUS.SOURCESYSTEM = 'DRAGON'	
AND AT.TREATMENT = 'MONTHLY ULAE IBNR')  ADMN --  ACCOUNTINGTREATMENTID = 36
ON IBNR.MBU = ADMN.LEGALENTITY     

			
-----------------------------------------------------------------------------------------------------------------------------------------
			      
				                      

			      
SET @VN_ROWS_PROCESSED = ROWCOUNT_BIG()
SET @VN_LAST_PROCESSED_EVENT_ID = SCOPE_IDENTITY()
SET @VDT_PROCESS_END_DATETIME = CURRENT_TIMESTAMP
SELECT  @VN_MAX_EVENT_ID = ISNULL(@VN_LAST_PROCESSED_EVENT_ID,
@VN_MAX_EVENT_ID)
                                         
SELECT @VDT_DATA_DATETIME = (SELECT SQL_DATE FROM ETL.DBO.DAY WHERE TODAY = 1)    

/*UPDATE ETL_CONTROLLER:*/
                       
EXEC ETL.DBO.UPDATE_ETL_CONTROLLER @PS_PROCESS_NAME = @VS_PROCESS_NAME,
@PN_ROWS_PROCESSED = @VN_ROWS_PROCESSED,
@PDT_DATA_DATETIME = @VDT_DATA_DATETIME,
@PDT_PROCESS_START_DATETIME = @VDT_PROCESS_START_DATETIME,
@PDT_PROCESS_END_DATETIME = @VDT_PROCESS_END_DATETIME,
@PN_ERROR_NUMBER = @VN_ERROR, @PS_COMMENT = NULL,
@PN_MAX_PROCESSED_EVENT_ID = @VN_MAX_EVENT_ID						
						
COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
IF @@TRANCOUNT > 0 
BEGIN
ROLLBACK TRANSACTION ;
END

SET @VDT_PROCESS_END_DATETIME = CURRENT_TIMESTAMP

SET @VS_USER_MESSAGE = 'ERROR: LOADING DESTINATION_TABLE_NAME BETWEEN '
+ CAST(@VN_LAST_PROCESSED_EVENT_ID + 1 AS VARCHAR) + ' AND '
+ CAST(@VN_MAX_EVENT_ID AS VARCHAR) + '.'

/*UPDATE ETL_CONTROLLER:*/

EXEC ETL.DBO.UPDATE_ETL_CONTROLLER @PS_PROCESS_NAME = @VS_PROCESS_NAME,
@PN_ROWS_PROCESSED = @VN_ROWS_PROCESSED,
@PDT_PROCESS_START_DATETIME = @VDT_PROCESS_START_DATETIME,
@PDT_DATA_DATETIME = @VDT_DATA_DATETIME,
@PDT_PROCESS_END_DATETIME = @VDT_PROCESS_END_DATETIME,
@PN_ERROR_NUMBER = @VN_ERROR, @PS_COMMENT = @VS_USER_MESSAGE,
@PN_MAX_PROCESSED_EVENT_ID = @VN_MAX_EVENT_ID
            
/*LOG ERROR IN ERROR_LOG TABLE */

EXEC ETL.DBO.INSERT_ERROR_LOG @PROCESS_NAME = @VS_PROCESS_NAME,
@OBJECT_NAME = @VS_OBJECT_NAME, @USER_MESSAGE = @VS_USER_MESSAGE,
@STATUS = 0, @REMEDY = 'CONTACT EDW TEAM'

/*RAISE ERROR TO SQL AGENT*/

SET @VS_USER_MESSAGE = ERROR_MESSAGE() ;
SET @VN_ERROR_SEVERITY = ERROR_SEVERITY() ;
SET @VN_ERROR_STATE = ERROR_STATE() ;

RAISERROR ( @VS_USER_MESSAGE, @VN_ERROR_SEVERITY, @VN_ERROR_STATE )

END CATCH





















