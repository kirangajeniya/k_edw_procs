-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_CaseReserves_LAE_ByPeriod






/**********************************************************************************
**     Name:    usp_Get_ICP_CaseReserves_LAE_ByPeriod
**     Desc:    Loads ICP LAE for DSI and DNA from Section 2.3.7 of the spec
**     Tables:  
**
** 		dbo.SubLedger
** 			Source Fact table of all direct and ceded premium subject to ICP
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
**	Accounting Treatments:
**		1. 19 - ICP > Case Reserve LAE
**		2. 202 - ICP > Ceded Reserves – LAE
**		3. 20 - ICP > Case Reserves OSLR -- ONLY CATA
**
**      Date:       Author:         Description:
**      ----------  ------------    -------------------------------------
**      02/11/2011  Jeff Devine     Initial Version
**	    03/21/2011	Jeff Devine		Added CATA Logic
**		07/08/2011	Jeff Devine		Removed Legal Entity Filter
**		07/15/2011	Jeff Devine		Removed ANAL_T0/State and Aggregated on Amount
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**		02/23/2011	Vikram Bade		Seperated out the Query for 202 into its own query. Query 1 will get data for 19 and Query 2 will do so for 202
**		04/24/2012	Vikram Bade		Updated the Journal Source and Account Code as per Procede Changes
**	    06/26/2012	Vikram Bade		Added AUR to Exclusion list
**      07/09/2014	Darshan Patel	ICP Automation logic added
**
**********************************************************************************/
CREATE	PROCEDURE [dbo].[usp_Get_ICP_CaseReserves_LAE_ByPeriod] @Period VARCHAR(7) AS 
BEGIN TRY
	
	-- Storage area for error messages
	DECLARE @vsPrintMessage varchar(255)

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Make sure Period is set, if not throw an error
	IF @Period is null or @Period = ' ' 
		BEGIN
			SET @vsPrintMessage = 'Period Parameter Not Set Correctly '  
			EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
		END
	ELSE
	BEGIN			
		/*
		* Step 1 - Calculate ICP OSLR for DSI and DNA -- TRMT 19
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumptoion,	DueDate,SourceSystem
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.Amount * .9) * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE ((s.Amount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.Amount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--		ELSE (s.Amount * c.Multiplier) *.7 -- All other multiply by 70%
				--	END
				--END as Amount,      
				CASE WHEN s.Amount > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.OtherAmount *.9) * c.Multiplier) *.5 -- When Florida, muliply by 50%
				--			ELSE ((s.OtherAmount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.OtherAmount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE (s.OtherAmount * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--END as OtherAmount,      
				z.JournalType,    
				z.JournalSource,
				s.[Description], 
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'DNA'
				     ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				END AS LegalEntity,				  	
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'DNA'  -- If subject to assumpmtion, set to DNA
				--	ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				--END AS LegalEntity,
				s.ANAL_T0, s.ANAL_T1, s.ANAL_T2, s.ANAL_T3,s.ANAL_T4,s.ANAL_T5,s.ANAL_T6,s.ANAL_T7, 
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'A'
				     ELSE s.ANAL_T8	-- Else take the default from source data
				END AS ANAL_T8,				      
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'A' -- If subject to assumpmtion, set to "A" for assumed
				--	ELSE s.ANAL_T8	-- Else take the default from source data
				--END AS ANAL_T8,
				s.ANAL_T9,    
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumptoion, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem
			FROM 
				dbo.SubLedger s
			INNER JOIN
				admin.AccountingTreatment t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
			WHERE
				s.Period = @Period -- Sent in from Package, Period YYYY0MM
				AND s.JournalSource IN ('RESRV','PRORL') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('7521','75111') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and z.LegalEntity IN ('DNA','DSI')
				And c.AccountingTreatmentID = 19
				and s.ANAL_T0 NOT IN (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
		) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling,SubjectToICP,
			SubjectToICPAssumptoion,DueDate,SourceSystem
		HAVING 
			SUM(Amount) <> 0	
		UNION
		/*
		* Step 2 - Calculate Ceded Reserves – LAE for DSI and DNA -- TRMT 202 -- 
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumptoion,	DueDate,SourceSystem
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.Amount * .9) * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE ((s.Amount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.Amount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--		ELSE (s.Amount * c.Multiplier) *.7 -- All other multiply by 70%
				--	END
				--END as Amount,      
				CASE WHEN s.Amount > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.OtherAmount *.9) * c.Multiplier) *.5 -- When Florida, muliply by 50%
				--			ELSE ((s.OtherAmount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.OtherAmount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE (s.OtherAmount * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--END as OtherAmount,      
				z.JournalType,    
				z.JournalSource,
				s.[Description], 
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'DNA'
				     ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				END AS LegalEntity,	  	
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'DNA'  -- If subject to assumpmtion, set to DNA
				--	ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				--END AS LegalEntity,
				s.ANAL_T0, s.ANAL_T1, s.ANAL_T2, s.ANAL_T3,s.ANAL_T4,s.ANAL_T5,s.ANAL_T6,s.ANAL_T7, 
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'A'
				     ELSE s.ANAL_T8	-- Else take the default from source data
				END AS ANAL_T8,      
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'A' -- If subject to assumpmtion, set to "A" for assumed
				--	ELSE s.ANAL_T8	-- Else take the default from source data
				--END AS ANAL_T8,
				s.ANAL_T9,    
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumptoion, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem
			FROM 
				dbo.SubLedger s
			INNER JOIN
				admin.AccountingTreatment t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
			WHERE
				s.Period = @Period -- Sent in from Package, Period YYYY0MM
				AND s.JournalSource IN ('RESRV','PRORL') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('7521','75111') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and z.LegalEntity IN ('DNA','DSI')
				And c.AccountingTreatmentID = 202
				and s.ANAL_T0 NOT IN (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
		) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling,SubjectToICP,
			SubjectToICPAssumptoion,DueDate,SourceSystem
		HAVING 
			SUM(Amount) <> 0
		UNION
		
		/*
		* Step 3 - Calculate ICP OSLR for CATA Companies -- TRMT 20 - ONLY CATA.
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumptoion,DueDate,SourceSystem
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.Amount * .9) * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE ((s.Amount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.Amount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--		ELSE (s.Amount * c.Multiplier) *.7 -- All other multiply by 70%
				--	END
				--END as Amount,      
				CASE WHEN s.Amount > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.OtherAmount *.9) * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE ((s.OtherAmount *.9) * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (s.OtherAmount * c.Multiplier) *.5  -- When Florida, muliply by 50%
				--			ELSE (s.OtherAmount * c.Multiplier) *.7 -- All other multiply by 70%
				--		END
				--END as OtherAmount,      
				z.JournalType,    
				z.JournalSource,
				s.[Description],   	
				'DNA' AS LegalEntity, -- This is ALL CATA, must be assumed in DNA
				s.ANAL_T0, s.ANAL_T1, 
				CATA_LOB AS ANAL_T2, -- Because this is CATA, we must ignore hte ANAL_T2 and use CATA_LOB
				s.ANAL_T3,s.ANAL_T4,s.ANAL_T5,s.ANAL_T6,s.ANAL_T7,       
				'A' AS ANAL_T8,	 -- This is ALL CATA, must be assumed in DNA
				s.ANAL_T9,        
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumptoion, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem
			FROM 
				dbo.SubLedger s
			INNER JOIN
				admin.AccountingTreatment t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = 20 -- Hardcoded as the original developer didn't split Case Reserves into 2 treatmetns so our ICPTreatmentID field doesn't work
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND z.LegalEntity = 'DNA' -- All is hardcoded to CATA
			WHERE
				s.Period = @Period -- Sent in from Package, Period YYYY0MM
				AND s.JournalSource IN ('RESRV','PRORL') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('7521','75111') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND s.LegalEntity IN ('DCI','DCS','DPR')
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and s.ANAL_T0 NOT IN (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumptoion,DueDate,SourceSystem
		HAVING 
			SUM(Amount) <> 0	

		--	
		-- Logic Complete
		--
		
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH




