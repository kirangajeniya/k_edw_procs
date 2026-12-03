-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_Quarterly_Genius_ByPeriod



 

CREATE PROCEDURE [dbo].[usp_Get_ICP_IBNR_Quarterly_Genius_ByPeriod] @Period VARCHAR(7) 
AS 
/**********************************************************************************
**     Name:    usp_Get_ICP_IBNR_Quarterly_Genius_ByPeriod
**     Desc:    Loads ICP IBNR Gross for DSI and DNA from Section 2.3.7 of the spec
**     Tables:  
**
** 		IBNR.dbo.IBNR_Monthly_SunGL_Staging 
** 			Source Fact table of all direct and ceded Gross IBNR on a monthly basis
**
** 		IBNR.dbo.IBNR_Quarterly_SunGL_Staging 
** 			Source Fact table of all direct and ceded Gross IBNR adjustments
**
**		admin.AccountingTreatment
**			Contains definition of all accounting treatments
**
**		admin.AccountingTreatmentControl
**			Contains Account Codes for all accounting treatments
**
**		admin.AccountingTreatmentCustomizations
**			Contains Journal Customizations for SunGL entires for all treatments
**
**
**		Date:       Author:         Description:
**		----------  ------------    -------------------------------------
**		02/11/2011	Jeff Devine		Initial Version
**		03/02/2011	Jeff Devine		Added in Quarterly table
**		03/03/2011	Jeff Devine		Change Quarterly Calc
**		05/13/2011	Jeff Devine		Fixed issue with Quarterly's Journal Type
**		07/08/2011	Jeff Devine		Added AWU & NUI Section, fixed rounding issues
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**		01/20/2012	Vikram Bade		Overhaul of Treatment 17. Renamed the Procedure from usp_Get_ICP_IBNRGross_ByPeriod
**									to 	usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod
**		02/14/2012	Vikram Bade		Formatted Procedure as per Template
**		03/28/2012	Vikram Bade		Removed all sorts of Rounding and Conversions
**		04/26/2012	Vikram Bade		Temporarily disable ICP IBNR for GENIUS International Legal Entities
**		05/23/2012	Vikram Bade		Enable ICP IBNR for GENIUS International Legal Entities
**      04/07/2013	Darshan Patel	Added Genius International for Lloyd's Data LSS
**      04/07/2013	David Zhou  	Added Genius International for Lloyd's Data LSL
**      09/29/2015  David Zhou      Added AAO Logic. only ASG has ICP, AHO dose not have ICP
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

	declare @ex_hkd varchar(255)
	declare @ex_sgd varchar(255)

	Select @ex_hkd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='HKD' and REPLACE(JoinMonth, '/', '0' )= @Period
	Select @ex_sgd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='SGD' and REPLACE(JoinMonth, '/', '0' )= @Period
    
BEGIN TRY
	
	BEGIN TRANSACTION
	
		/*
		* Step 1 - Calculate ICP IBNR Gross for International GENIUS (NOT IN ('AWAS','NUIC','AWAU')) -- QUARTERLY GROSS
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.SourceSystem AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				--((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,

				case when m.SunGLLegalEntityCode ='ASG' then ((s.GrossIBNRChange_Total/@ex_sgd) * s.TransactionICP) * c.Multiplier
				 Else ((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier End as Amount ,

				CASE WHEN (s.GrossIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				CASE WHEN m.SunGLLegalEntityCode ='ASG' Then Null Else '1.0' End AS ConversionRate,   -- INBR Is always in USD, hard code
				
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource,
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
				'' AS ANAL_T0
				--, '' AS ANAL_T1,  -- Leave blank per spec
			,CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1 ,
							
				s.ANAL_T2, -- Line of Business
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4
				, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				'' AS ANAL_T7, 
				CASE WHEN m.SunGLLegalEntityCode NOT IN ('ALB' , 'ASP','ASG') THEN ''
				     WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
					 WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
					 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
					 WHEN OnShoreFlag = 'Uncoded' THEN ''
					 ELSE COALESCE(OnShoreFlag ,'')
				END AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity NOT IN ('AWAS','NUIC','AWAU','AWRE','AWLL','DSI' ) -- Do not process, US Genius Companies or Hong Kong (AWAS)
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0
		UNION
		/*
		* Step 2 - Calculate ICP IBNR CEDED for International GENIUS (NOT IN ('AWAS','NUIC','AWAU')) -- QUARTERLY CEDED
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.SourceSystem AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				-- ((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,

				case when m.SunGLLegalEntityCode ='ASG' then ((s.CededIBNRChange_Total/@ex_sgd) * s.TransactionICP) * c.Multiplier
				 Else ((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier End as Amount ,

				CASE WHEN (s.CededIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				CASE WHEN m.SunGLLegalEntityCode ='ASG' Then NULL Else '1.0' END AS ConversionRate,   -- INBR Is always in USD, hard code
				
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource,
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
				'' AS ANAL_T0
				--, '' AS ANAL_T1,  -- Leave blank per spec
			,CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1 ,				
				s.ANAL_T2, -- Line of Business
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4
				, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				'' AS ANAL_T7, 
				CASE WHEN m.SunGLLegalEntityCode NOT IN ('ALB' , 'ASP', 'ASG') THEN ''
				     WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP', 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
					 WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP', 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
					 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
					 WHEN OnShoreFlag = 'Uncoded' THEN ''
					 ELSE COALESCE(OnShoreFlag ,'')
				END AS ANAL_T8, 
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity NOT IN ('AWAS','NUIC','AWAU','AWRE','AWLL','DSI') -- Do not process, US Genius Companies or Hong Kong (AWAS)
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0
		
		UNION
			
		/*
		* Step 3 - Calculate ICP IBNR Gross for International GENIUS (Only Lloyds Data for legalentity LSS and LSL) -- QUARTERLY GROSS
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				'GEN' AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.GrossIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource,
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
				cast(PolicyYear as varchar(15)) as ANAL_T0,	
				
			 CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1 ,
							
				s.ANAL_T2, -- Line of Business
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4,
				CASE WHEN CATCODE IS NULL THEN '' ELSE cast(CATCODE as varchar(15)) END AS ANAL_T5,
				'' AS ANAL_T6, -- Leave blank per spec

		   case when m.SunGLLegalEntityCode = 'LSL' then m.Branchcode
				Else cast('' as varchar(15))
				End as ANAL_T7,	  --Branch, 

				CASE WHEN m.SunGLLegalEntityCode NOT IN ('LSS' , 'ASP') THEN ''
				     WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
					 WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
					 WHEN OnShoreFlag = 'Uncoded' THEN ''  
					 ELSE COALESCE(OnShoreFlag ,'')
				END AS ANAL_T8, 
				cast(PropCasFlag as varchar(15)) AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity IN ('AWLL') -- Do not process, US Genius Companies or Hong Kong (AWAS)
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
				 
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0
		UNION
		/*
		* Step 4 - Calculate ICP IBNR CEDED for International GENIUS (Only Lloyds Data for legalentity LSS and LSL ) -- QUARTERLY CEDED
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				'GEN' AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.CededIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource,
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
			    cast(PolicyYear as varchar(15)) as ANAL_T0,	
			CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1 ,				
				s.ANAL_T2, -- Line of Business
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4
				,CASE WHEN CATCODE IS NULL THEN '' ELSE cast(CATCODE as varchar(15)) END AS ANAL_T5
				, '' AS ANAL_T6, -- Leave blank per spec

			case when m.SunGLLegalEntityCode = 'LSL' then m.Branchcode
				Else cast('' as varchar(15))
				End as ANAL_T7,	  --Branch, 

				CASE WHEN m.SunGLLegalEntityCode NOT IN ('LSS' , 'ASP') THEN ''
				     WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
					 WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
					 WHEN OnShoreFlag = 'Uncoded' THEN ''  
					 ELSE COALESCE(OnShoreFlag ,'')
				END AS ANAL_T8, 
				cast(PropCasFlag as varchar(15)) AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity IN ('AWLL')  -- Do not process, US Genius Companies or Hong Kong (AWAS)
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
				 
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0
			
		UNION
		
		/*
		* Step 5 - Calculate ICP IBNR Gross for US Legal Entities (IN ('NUIC','AWAU')) -- QUARTERLY GROSS
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (				
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.SourceSystem AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.GrossIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource, 
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1,
				s.ANAL_T2, 
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4
				, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				s.ANAL_T7, 
				'' AS ANAL_T8, '' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity  IN ('NUIC','AWAU','AWRE','DSI') -- Only process US Genius Companies 
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0			
		
		UNION
		
		/*
		* Step 6 - Calculate ICP IBNR CEDED for US Legal Entities (IN ('NUIC','AWAU')) -- QUARTERLY CEDED
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,	ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,
			ANAL_T9,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem 
		FROM (				
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.SourceSystem AS TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.CededIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				-- The Journal Type should ALWAYS be GJ for Quarterly Adjustments, so hard coding it.			
				z.JournalTypeYE as JournalType, -- Quarterly should never Reverse. So picking up the YE Journal type as its GJ instead of ACC on monthly
				-- The Journal Source should ALWAYS be ICPQB for Quarterly Adjustments, so hard coding it.
				z.JournalSource, 
				--Fixed it to have as per SPEC MM.YY ICP IBNR QR ADJ
				RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP IBNR QR ADJ' AS [Description], 
				m.SunGLLegalEntityCode AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1,
				s.ANAL_T2, 
				'' AS ANAL_T3
				,CASE
					When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ''
					Else Convert(Varchar(15),AccidentYear)
				END AS ANAL_T4
				, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				s.ANAL_T7, 
				'' AS ANAL_T8, '' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
					ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
					AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
			INNER JOIN
				Accounting.admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				Accounting.admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource = z.SourceSystem -- Make sure we are ONLY loading for the current source system (NUI & AWA live in Genius & Dragon)
			WHERE
				s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
				AND s.LegalEntity  IN ('NUIC','AWAU','AWRE','DSI') -- Only process US Genius Companies 
				AND s.PolicySource = 'GENIUS' -- Limit to only Genius
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem		
		HAVING 
			SUM(Amount) <> 0	
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH



