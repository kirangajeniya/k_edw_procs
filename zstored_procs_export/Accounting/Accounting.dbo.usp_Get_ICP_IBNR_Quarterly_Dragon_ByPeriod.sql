-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_Quarterly_Dragon_ByPeriod


CREATE PROCEDURE [dbo].[usp_Get_ICP_IBNR_Quarterly_Dragon_ByPeriod] @Period VARCHAR(7) 
AS 
/**********************************************************************************
**     Name:    usp_Get_ICP_IBNR_Quarterly_Dragon_ByPeriod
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
**		06/26/2012	Vikram Bade		Added AWRE (AUR) to the AWU and NUI Query
**	    10/08/2012	Vikram Bade		Added a Join to DM_DataStandard.SunGL.BranchMap specially to handle LONDON for DNA and pick LON for T7
**	    06/13/2013	Vikram Bade		Added AWAE to the last two select statements for SME (AWL)
**
**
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
		/*
		* Step 1 - Calculate ICP QUARTERLY IBNR Gross for DNA and all the Legal Entities it assumes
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
				CASE WHEN (s.GrossIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				z.JournalTypeYE AS JournalType, -- Quarterly Should always be DWR as they should not reverse. Picking the YE Journal Type as its DWR
				z.JournalSource,
				s.[Description],   	
				'DNA' AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End as ANAL_T4,     -- Accident Year
				'' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,       
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode					
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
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
		* Step 2 - Calculate ICP Quarterly IBNR Ceded for DNA and all the Legal Entities it assumes with Quarterly Adjustments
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
				CASE WHEN (s.CededIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				z.JournalTypeYE AS JournalType, -- Quarterly Should always be DWR as they should not reverse. Picking the YE Journal Type as its DWR
				z.JournalSource,
				s.[Description],   	
				'DNA' AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End as ANAL_T4,     -- Accident Year
				'' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,       
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode					
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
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
		* Step 3 - Calculate ICP Quarterly IBNR Gross for DSI with it's time specific rules with Quartlery Adjustments (see section 2.3.7 for details)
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
				CASE WHEN (s.GrossIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				z.JournalTypeYE AS JournalType, -- Quarterly Should always be DWR as they should not reverse. Picking the YE Journal Type as its DWR
				z.JournalSource,
				s.[Description],
				CASE TransactionICP
					WHEN .63 THEN 'DNA' -- When .63 or .43, means trans occured Between the dates Oct 20th, 2008 - Dec 31st, 2009, force to DNA
					WHEN .45 THEN 'DNA' 
					ELSE s.LegalEntity -- Else use LegalEntity which will always be 'DSI' due to where clause
				END AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				 End as ANAL_T4,     -- Accident Year
				'' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
					and z.sourcesystem ='Dragon'
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode					
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity = 'DSI' -- DSI has special rules, only pull for this legal entity
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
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
		* Step 4 - Calculate ICP IBNR Quarterly CEDED for DSI with it's time specific rules with Quartlery Adjustments (see section 2.3.7 for details)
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
				CASE WHEN (s.CededIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				z.JournalTypeYE AS JournalType, -- Quarterly Should always be DWR as they should not reverse. Picking the YE Journal Type as its DWR
				z.JournalSource,
				s.[Description],
				CASE TransactionICP
					WHEN .63 THEN 'DNA' -- When .63 or .43, means trans occured Between the dates Oct 20th, 2008 - Dec 31st, 2009, force to DNA
					WHEN .45 THEN 'DNA' 
					ELSE s.LegalEntity -- Else use LegalEntity which will always be 'DSI' due to where clause
				END AS LegalEntity,
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End as ANAL_T4,     -- Accident Year
				 '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
					and z.sourcesystem ='Dragon'
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode					
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity = 'DSI' -- DSI has special rules, only pull for this legal entity
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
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
		* Step 5 - Calculate ICP IBNR Quarterly GROSS for AWU and NUI with it's time specific rules with Quartlery Adjustments (see section 2.3.7 for details)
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
				CASE WHEN (s.GrossIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.GrossIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				'DWR' AS JournalType, -- Hardcoding as quaterly (adj) should never reverse the next month
				z.JournalSource,
				s.[Description],
				m.LegalEntityCode AS LegalEntity, -- Else use LegalEntity which will always be 'DSI' due to where clause
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End as ANAL_T4,     -- Accident Year
				 '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 46 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
			INNER JOIN
				DM_DataStandard.SunGL.LegalEntityMap m
					ON s.LegalEntity = m.EdwLegalEntityCode	
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.PolicySource = z.SourceSystem -- Only pull from the proper source system
					and z.LegalEntity = m.LegalEntityCode
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode					
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity IN ('AWAU','NUIC','AWRE','AWAE') -- AWU, NUI and AUR only, standard rules set
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
								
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
		* Step 6 - Calculate ICP IBNR Quarterly CEDED for AWU and NUI with it's time specific rules with Quartlery Adjustments (see section 2.3.7 for details)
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
				CASE WHEN (s.CededIBNRChange_Total) > 0 -- Note this is minus not plus, Qtrl Adj have an opposite sign
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((s.CededIBNRChange_Total) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				'DWR' AS JournalType, -- Hardcoding as quaterly (adj) should never reverse the next month
				z.JournalSource,
				s.[Description],
				m.LegalEntityCode AS LegalEntity, -- Else use LegalEntity which will always be 'DSI' due to where clause
				'' AS ANAL_T0, -- Leave blank per spec
				s.ANAL_T1, 
				s.ANAL_T2, 
				'' AS ANAL_T3,
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End as ANAL_T4,     -- Accident Year
				 '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
				--ANAL_T7,
				BM.BranchCode ANAL_T7,
				'' AS ANAL_T8,
				'' AS ANAL_T9,  -- Leave blank per spec
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem
			FROM 
				IBNR.dbo.IBNR_Quarterly_SunGL_Staging s -- While it looks identical, this table has quartlery adjustments
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 47 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
			INNER JOIN
				DM_DataStandard.SunGL.LegalEntityMap m
					ON s.LegalEntity = m.EdwLegalEntityCode	
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.PolicySource = z.SourceSystem -- Only pull from the proper source system
					and z.LegalEntity = m.LegalEntityCode
			INNER JOIN DM_DataStandard.SunGL.BranchMap BM
				on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
					and s.ANAL_T7 = BM.EdwBranchCode														
			WHERE
				s.Period = @PERIOD -- Accrual treatment, pull MTD
				AND s.LegalEntity IN ('AWAU','NUIC','AWRE','AWAE') -- AWU,NUI and AUR only, standard rules set
				AND s.PolicySource = 'DRAGON' -- Limit to ONLY Dragon policies
								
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

