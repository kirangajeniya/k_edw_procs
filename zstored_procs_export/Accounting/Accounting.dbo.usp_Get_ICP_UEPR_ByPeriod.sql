-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_UEPR_ByPeriod




/**********************************************************************************
**     Name:    usp_Get_ICP_UEPR_ByPeriod
**     Desc:    Loads ICP Unearned Premium for DSI and DNA from Section 2.3.7 of the spec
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
**     Date:        Author:             Description:
**     ----------   ------------        -------------------------------------
**     02/11/2011   Jeff Devine         Initial Version
**	   02/25/2011	Jeff Devine			Removed ANAL_T0 & T9, fixed aggregation
**	   03/1/2011	Jeff Devine			Source is alredy ITD, removed <= @period
**	   07/08/2011	Jeff Devine			Removed filter on Legal Entity
**	   09/27/2011	Vikram Bade			Exclude ICP for AWU and NUI
**	   04/24/2012	Vikram Bade			Updated the Journal Source as per Procede Changes
**	   06/26/2012	Vikram Bade			Added AUR to Exclusion list
**     07/09/2014	Darshan Patel	    ICP Automation logic added
**
**********************************************************************************/
CREATE	PROCEDURE [dbo].[usp_Get_ICP_UEPR_ByPeriod] @Period VARCHAR(7) AS 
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
		* Step 1 - Calculate ICP UEPR for all policies that SubjectToICP on Unearned Premium
		*/	
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,'' AS ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,
				c.AccountCode,
				s.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * c.Multiplier) * ICPPercentage, 3) as Amount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ROUND(((s.Amount * .9) * c.Multiplier) *.5, 3)  -- When Florida, muliply by 50%
				--			ELSE ROUND(((s.Amount *.9) * c.Multiplier) *.7, 3) -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ROUND((s.Amount * c.Multiplier) *.5, 3)  -- When Florida, muliply by 50%
				--		ELSE ROUND((s.Amount * c.Multiplier) *.7, 3) -- All other multiply by 70%
				--	END
				--END as Amount,      
				CASE WHEN s.Amount > 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as CreditDebit,
				s.ConversionCode,    
				s.ConversionRate,
				ROUND(((s.OtherAmount) * c.Multiplier) * ICPPercentage, 3) as OtherAmount,
				--CASE SubjectToICPAssumption -- If this is assummed, we must multiply by 90% first
				--	WHEN 1 THEN
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ROUND((s.OtherAmount *.9) * c.Multiplier *.5, 3)  -- When Florida, muliply by 50%
				--			ELSE ROUND((s.OtherAmount *.9) * c.Multiplier *.7, 3) -- All other multiply by 70%
				--		END
				--	ELSE
				--		CASE ANAL_T0 -- Check State
				--			WHEN 'FL' THEN ROUND(s.OtherAmount * c.Multiplier *.5, 3)  -- When Florida, muliply by 50%
				--			ELSE ROUND(s.OtherAmount * c.Multiplier *.7, 3) -- All other multiply by 70%
				--		END
				--	END as OtherAmount,      
				CASE RIGHT(@PERIOD,2) 
					WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
					ELSE z.JournalType -- Otherwise do th standard
				END AS JournalType,
				z.JournalSource,
				s.[Description], 
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'DNA'
					ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				END AS LegalEntity,  	
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'DNA'  -- If subject to assumpmtion, set to DNA
				--	ELSE s.LegalEntity -- Else use the base LegalEntity which will be either DNA or DSI
				--END AS LegalEntity,
				'' AS ANAL_T0, -- State not needed
				s.ANAL_T1, s.ANAL_T2, s.ANAL_T3,s.ANAL_T4,s.ANAL_T5,s.ANAL_T6,s.ANAL_T7,
				CASE WHEN S.LEGALENTITY = 'DSI' AND S.ICPPERCENTAGE = '0.63' THEN 'A'
					ELSE s.ANAL_T8	-- Else take the default from source data
				END AS ANAL_T8,       
				--CASE s.SubjectToICPAssumption -- Check for DSI policies between Oct 20th, 2008 and Dec 31st, 2009
				--	WHEN 1 THEN 'A' -- If subject to assumpmtion, set to "A" for assumed
				--	ELSE s.ANAL_T8	-- Else take the default from source data
				--END AS ANAL_T8,
				'' AS ANAL_T9, -- ASLOB not needed   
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
				admin.AccountingTreatmentControl c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
			WHERE
				s.Period = @PERIOD
				AND s.JournalSource IN ('UEPR','PROCU') -- Limit to Direct and Ceded Premium to calc Premiumn ICP
				AND LEFT(s.AccountCode,1) = '6' -- Limit SubLeder source to one side of the C/D transaction
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				AND s.Amount <> 0 -- Don't need any 0 transactions (which shouldn't exist in the first place)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU,AUR and NUI -- 27-Sep-2011
				AND S.ICPPercentage IS NOT NULL
				AND z.LegalEntity IN ('DNA','DSI')
				and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,ANAL_T0, ANAL_T1, ANAL_T2, ANAL_T3,
			ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T8,ANAL_T9,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem
			
		--	
		-- Logic Complete
		--
		
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH


