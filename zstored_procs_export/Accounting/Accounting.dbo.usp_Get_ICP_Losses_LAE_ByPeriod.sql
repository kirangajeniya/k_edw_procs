-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_Losses_LAE_ByPeriod




/**********************************************************************************
**     Name:    usp_Get_ICP_Losses_LAE_ByPeriod
**     Desc:    Loads ICP Losses LAE for DSI and DNA from Section 2.3.7 of the spec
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
**
**		Date:		Author:         Description:
**		----------	------------    ------------------------------------
**		02/11/2011	Jeff Devine     Initial Version
**		07/08/2011	Jeff Devine		Switched to ALTER, removed GRANT
**		07/15/2011	Jeff Devine		Removed ANAL_T0/State and Aggregated on Amount
**		07/26/2011	Vikram Bade		Put in a ROUND function for Amount Columns to fix issue for ICPLS where two 2 series treatments map to 1 7 Series treatment
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**      07/09/2014	Darshan Patel	ICP Automation logic added
**
**********************************************************************************/
CREATE PROCEDURE [dbo].[usp_Get_ICP_Losses_LAE_ByPeriod] @Period VARCHAR(7) AS 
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
		* Step 1 - Calculate ICP Direct Losses LAE for DSI and DNA
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--ROUND(CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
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
				--END,2) as Amount,      
				CASE WHEN s.Amount > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--ROUND(CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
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
				--END,2) as OtherAmount,      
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
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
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
				AND s.JournalSource = 'LOSSP' -- Limit to Direct and Ceded Losses to calc Losses ICP
				AND s.AccountCode = '72111' -- Limit SubLedger source to the LAE 7xxxx side of the C/D transaction, account code used as accounting treatment control for ID 5 having two 7xxxx entries
				AND c.AccountingTreatmentControlID IN (432,433) -- The developer created four entries in control, should have used a seperate ATID. Have to hard code
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				AND S.ICPPercentage IS NOT NULL
				AND z.LegalEntity IN ('DNA','DSI')
				AND s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
		) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem
		HAVING 
			SUM(Amount) <> 0
				
		UNION
			
		/*
		* Step 2 - Calculate ICP Ceded Losses LAE for DSI and DNA
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--ROUND(CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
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
				--END,2) as Amount,      
				CASE WHEN (s.Amount * c.Multiplier) > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--ROUND(CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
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
				--END,2) as OtherAmount,      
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
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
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
				--AND s.JournalSource IN ('CELAE') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND s.JournalSource IN ('PROLA') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND LEFT(s.AccountCode,1) = '7' -- Limit source to one side of the transation
				AND S.ICPPercentage IS NOT NULL
				AND z.LegalEntity IN ('DNA','DSI')
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem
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


