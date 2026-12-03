-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_ULAE_ByPeriod


/**********************************************************************************
**     Name:    usp_Get_ICP_ULAE_ByPeriod
**     Desc:    Loads ICP ULAE for DSI and DNA from Section 2.3.7 of the spec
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
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     02/16/2011    Jeff Devine          Initial Version
**
**
**********************************************************************************/
CREATE	PROCEDURE [dbo].[usp_Get_ICP_ULAE_ByPeriod] @Period VARCHAR(7) AS 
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
		* Step 1 - Calculate ICP ULAE for DSI and DNA
		*/
		SELECT 
			c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
			s.Period,     
			c.AccountCode,
			z.SourceSystem AS TransactionReference,
			CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			ROUND(SUM(s.ULAE_AMT) * s.TransactionICP * c.Multiplier,3) AS Amount,
			CASE WHEN SUM(s.ULAE_AMT) > 0 
				THEN c.CreditDebit 
				ELSE c.ContraCreditDebit 
			END as CreditDebit,
			'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
			'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
			ROUND(SUM(s.ULAE_AMT) * s.TransactionICP * c.Multiplier,3) AS OtherAmount,
			CASE RIGHT(s.Period,2) 
				WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
				ELSE z.JournalType -- Otherwise do th standard
			END AS JournalType,
			z.JournalSource,
			s.FinProdGroup AS [Description],
			'DNA' AS LegalEntity,
			'' AS ANAL_T0, -- Leave blank per spec
			s.ANAL_T1, 
			s.ANAL_T2, 
			'' AS ANAL_T3,'' AS ANAL_T4, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
			ANAL_T7,       
			CASE s.LegalEntity    
				WHEN 'DNA' THEN 'D' -- When DNA, transaction is Direct
				ELSE 'A' -- All others are assumed under DNA (note LegalEntity is hardcoded and where clause limits source)
			END AS ANAL_T8,
			'' AS ANAL_T9,  -- Leave blank per spec
			0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICPAssumptoion, -- Because this is ICP, we hard code to 0, can't ever be subject to
			NULL AS DueDate,
			z.SourceSystem
		FROM 
			IBNR.dbo.ULAE_Monthly_SunGL_Staging s 
		INNER JOIN
			admin.AccountingTreatmentControl c -- Account Codes
				ON c.AccountingTreatmentID = 204 -- Hard coding to ICP Treatments for ULAE. Can't use self-ref table as this isn't using SubLedger
		INNER JOIN
			admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
				ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
		WHERE
			s.Period = @PERIOD -- Accrual treatment, pull ITD
			AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
		GROUP BY
			c.AccountingTreatmentID,s.Period,c.AccountCode,z.TransactionReference,s.TransactionICP,
			c.CreditDebit,c.ContraCreditDebit,z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
			s.FinProdGroup,s.LegalEntity,z.LegalEntity,s.ANAL_T1,s.ANAL_T2,s.ANAL_T7,z.SourceSystem		
		HAVING 
			SUM(s.ULAE_AMT) * s.TransactionICP <> 0
			
		UNION
		
		/*
		* Step 2 - Calculate ICP ULAE for DSI with it's time specific rules (see section 2.3.7 for details)
		*/
		SELECT 
			c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
			s.Period,
			c.AccountCode,
			z.SourceSystem AS TransactionReference,
			CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			ROUND(SUM(s.ULAE_AMT) * s.TransactionICP * c.Multiplier,3) AS Amount,
			CASE WHEN SUM(s.ULAE_AMT) > 0 
				THEN c.CreditDebit 
				ELSE c.ContraCreditDebit 
			END as CreditDebit,
			'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
			'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
			ROUND(SUM(s.ULAE_AMT) * s.TransactionICP * c.Multiplier,3) AS OtherAmount,
			CASE RIGHT(@PERIOD,2) 
				WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
				ELSE z.JournalType -- Otherwise do th standard
			END AS JournalType,
			z.JournalSource,
			s.FinProdGroup AS [Description],
			CASE TransactionICP
				WHEN .63 THEN 'DNA' -- When .63 or .43, means trans occured Between the dates Oct 20th, 2008 - Dec 31st, 2009, force to DNA
				WHEN .45 THEN 'DNA' 
				ELSE s.LegalEntity -- Else use LegalEntity which will always be 'DSI' due to where clause
			END AS LegalEntity,
			'' AS ANAL_T0, -- Leave blank per spec
			s.ANAL_T1, 
			s.ANAL_T2, 
			'' AS ANAL_T3,'' AS ANAL_T4, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
			ANAL_T7,
			CASE TransactionICP
				WHEN .63 THEN 'A' -- When .63 or .43, this is assuemd under 'DNA
				WHEN .43 THEN 'A'
				ELSE 'D' -- Else has to be direct (ie: written by DSI)
			END AS ANAL_T8,
			'' AS ANAL_T9,  -- Leave blank per spec
			0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICPAssumptoion, -- Because this is ICP, we hard code to 0, can't ever be subject to
			NULL AS DueDate,
			z.SourceSystem
		FROM 
			IBNR.dbo.ULAE_Monthly_SunGL_Staging s 			 
		INNER JOIN
			admin.AccountingTreatmentControl c -- Account Codes
				ON c.AccountingTreatmentID = 204 -- Hard coding to ICP Treatments for ULAE. Can't use self-ref table as this isn't using SubLedger
		INNER JOIN
			admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
				ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
		WHERE
			s.Period = @PERIOD -- Accrual treatment, pull ITD
			AND s.LegalEntity = 'DSI' -- DSI has special rules, only pull for this legal entity
		GROUP BY
			c.AccountingTreatmentID,s.Period,c.AccountCode,z.TransactionReference,s.TransactionICP,
			c.CreditDebit,c.ContraCreditDebit,z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
			s.FinProdGroup,s.LegalEntity,z.LegalEntity,s.ANAL_T1,s.ANAL_T2,s.ANAL_T7,z.SourceSystem		
		HAVING 
			SUM(s.ULAE_AMT) * s.TransactionICP <> 0
			
		--	
		-- Logic Complete
		--
		
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH
