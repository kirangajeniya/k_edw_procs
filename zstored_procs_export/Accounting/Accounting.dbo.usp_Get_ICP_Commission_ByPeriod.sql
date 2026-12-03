-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_Commission_ByPeriod




/**********************************************************************************
**     Name:    usp_Get_ICP_Commission_ByPeriod
**     Desc:    Loads ICP Commission for DSI, DNA, AWU & NUI from Section 2.3.7 of the spec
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
**		Date:       Author:         Description:
**		----------  ------------    -------------------------------------
**		02/11/2011	Jeff Devine     Initial Version
**		07/08/2011	Jeff Devine		Removed CREATE & GRANT statements
**		07/15/2011	Jeff Devine		Removed ANAL_T0/State and Aggregated on Amount
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**		04/24/2012	Vikram Bade		Updated the Journal Source as per Procede Changes
**		06/26/2012	Vikram Bade		Added AUR to Exclusion List
**      07/09/2014	Darshan Patel	ICP Automation logic added
**
**********************************************************************************/
CREATE	PROCEDURE [dbo].[usp_Get_ICP_Commission_ByPeriod] @Period VARCHAR(7) AS 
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
		* Step 1 - Calculate ICP Commission for AWAC/Darwin companies on Direct Premium
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem
		FROM (		
			
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				z.AccountCode,
				s.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (((s.Amount * .9) * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE (((s.Amount *.9) * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.Amount * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE ((s.Amount * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--		END
				--	END as Amount,
				CASE WHEN s.Amount > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as CreditDebit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * z.Multiplier) * ICPPercentage* s.CommissionICPPercent, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (((s.OtherAmount *.9) * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE (((s.OtherAmount *.9) * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.OtherAmount * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE ((s.OtherAmount * z.Multiplier) *.7) *.25 -- All other multiply by 70%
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
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem
			FROM 
				dbo.SubLedger s
			INNER JOIN
				admin.AccountingTreatment t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity
				 FROM
					admin.AccountingTreatmentControl c
				INNER JOIN
					admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				WHERE 
					c.AccountingTreatmentID = 13 -- Hard coding to the ICP Treatments for Commission
				) z
					ON z.LegalEntity = s.LegalEntity
			WHERE
				s.Period = @Period
				AND s.JournalSource IN ('PREM') -- Limit to Direct Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '6' -- Limit SubLeder source to one side of the C/D transaction
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and z.LegalEntity IN ('DNA','DSI')
				and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem
		HAVING 
			SUM(Amount) <> 0	
			
					
		UNION

		/*
		* Step 2 - Calculate ICP Commission for AWAC/Darwin companies on Ceded Premium
		*/
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity, '' AS ANAL_T0, -- Blanking State per Jennifer, not needed
			ANAL_T1, ANAL_T2, ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem
		FROM (
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				z.AccountCode,
				s.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * z.Multiplier) * ICPPercentage* s.CommissionICPPercent, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (((s.Amount * .9) * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE (((s.Amount *.9) * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.Amount * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--		ELSE ((s.Amount * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--	END
				--END as Amount,      
				CASE WHEN s.Amount > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as CreditDebit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * z.Multiplier) * ICPPercentage* s.CommissionICPPercent, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN (((s.OtherAmount *.9) * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE (((s.OtherAmount *.9) * z.Multiplier) *.7) *.25 -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ((s.OtherAmount  * z.Multiplier) *.5) *.25  -- When Florida, muliply by 50%
				--			ELSE ((s.OtherAmount * z.Multiplier) *.7) *.25 -- All other multiply by 70%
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
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem
			FROM 
				dbo.SubLedger s
			INNER JOIN
				admin.AccountingTreatment t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity
				 FROM
					admin.AccountingTreatmentControl c
				INNER JOIN
					admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				WHERE 
					c.AccountingTreatmentID = 195 -- Hard coding to the ICP Treatment for Commission Ceded
				) z
					ON z.LegalEntity = s.LegalEntity
			WHERE
				s.Period = @Period
				AND s.JournalSource IN ('PROPM') -- Limit to Ceded Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '6' -- Limit SubLeder source to one side of the C/D transaction
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				and z.LegalEntity IN ('DNA','DSI')
				and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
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


