-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_CaseReserves_LAE_ByPeriod_v6



CREATE  PROCEDURE [dbo].[usp_Get_ICP_CaseReserves_LAE_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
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

		---declare @Period VARCHAR(7) ='2014012'

		INSERT INTO [dbo].[SubLedger_V6]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
		   ,[TransactionReference]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]           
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
           ,[SubjectToICP]
           --,[SubjectToICPAssumption]
           ,[DueDate]  
           ,[SourceSystem]
           --,[Policy_Number]
           --,[PaymentMethod]
           --,[ICPPercentage]
           --,[CommissionICPPercent]
           --,[FETICPPercent]
           --,[ReportingAmount_3]
           --,[ReportingAmount_4]
           ,[GeneralDesc],
		   GD9,Gd8)

		   --declare @Period VARCHAR(7) ='2014011'
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,   
				'USD' as ConversionCode,
				1 as ConversionRate, 
			SUM(Amount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,
			L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, DueDate,SourceSystem,GeneralDesc,   GD9 ,Gd8
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				CASE WHEN s.AccountingTreatmentID  NOT IN (100515,100435)
				THEN 
				ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3) 
				ELSE 
				ROUND(((S.AMOUNT ) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END AS AMOUNT,			
				CASE WHEN S.ACCOUNTINGTREATMENTID    NOT IN (100515,100435)
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				END  AS DEBITCREDIT,
					CASE WHEN s.AccountingTreatmentID    NOT IN (100515,100435)
				THEN 
				ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3) 
				ELSE 
				ROUND(((S.AMOUNT ) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END  as OTHERAMOUNT,	
			    1 as ConversionRate,    
				'USD' as ConversionCode,
				z.JournalType,    
				z.JournalSource,
				z.[Description], 
				case  when c.LegalEntity='' then  CASE WHEN 
				S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
                'USC' ELSE 
				S.LegalEntity  END 
					else c.LegalEntity end AS LegalEntity,	    	
			
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
             CASE  WHEN C.LEGALENTITY='' THEN 
			    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'')
					END ELSE C.LEGALENTITY END AS L_01,	 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when c.LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,Gd8
			FROM 
				 subledger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
				    AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
			WHERE
				s.Period =@Period -- Sent in from Package, Period YYYY0MM
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('RESLA') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('50551','50651') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				 and  S.L_01 not in ('AHK','BDA')
				And c.AccountingTreatmentID = '100019'

	 
			 
		) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling,SubjectToICP,
			DueDate,SourceSystem,	L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
					GeneralDesc, GD9 ,Gd8
		HAVING 
			SUM(Amount) <> 0	
		
---AT#201 Strats 
		  update [admin].[AccountingTreatment_V6]  set [ICPAccountingTreatmentID] =100201  where  [AccountingTreatmentID]  IN (100120,100326,100329) 
		INSERT INTO [dbo].[SubLedger_V6]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
		   ,[TransactionReference]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]           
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
           ,[SubjectToICP]
           --,[SubjectToICPAssumption]
           ,[DueDate]  
           ,[SourceSystem]
           --,[Policy_Number]
           --,[PaymentMethod]
           --,[ICPPercentage]
           --,[CommissionICPPercent]
           --,[FETICPPercent]
           --,[ReportingAmount_3]
           --,[ReportingAmount_4]
           ,[GeneralDesc],
		   GD9,Gd8)
           --declare @Period VARCHAR(7) ='2014011'
	SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,   
				'USD' as ConversionCode,
				1 as ConversionRate, 
			SUM(Amount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,
			L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, 	DueDate,SourceSystem,GeneralDesc, GD9 ,Gd8
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND((((s.Amount * -1)) * c.Multiplier) * ICPPercentage, 3) as Amount,
			
				CASE WHEN (s.Amount * -1)> 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				1 as ConversionRate,    
				'USD' as ConversionCode,
				ROUND((((s.Amount * -1)) * c.Multiplier) * ICPPercentage, 3)  as OtherAmount,
			
				z.JournalType,    
				z.JournalSource,
				z.[Description], 
					case  when c.LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else c.LegalEntity end AS LegalEntity,	    	
			
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
            CASE  WHEN C.LEGALENTITY='' THEN 
			    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR')))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'')
					END ELSE C.LEGALENTITY END AS L_01,			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when c.LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR')))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,Gd8
			FROM subledger_v6 s
				 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
					
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
				    AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
								 
			WHERE
				s.Period =@Period -- Sent in from Package, Period YYYY0MM
			    AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('PROCR') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('50701') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND S.ICPPercentage IS NOT NULL
				and  S.L_01 not in ('AHK','BDA')
				And c.AccountingTreatmentID = '100201'
			 
		) sub
	GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling,SubjectToICP,
			DueDate,SourceSystem,	L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
					GeneralDesc, GD9 ,Gd8
		HAVING 
			SUM(Amount) <> 0
	 
		/*
		* Step 2 - Calculate Ceded Reserves – LAE for DSI and DNA -- TRMT 202 -- 
		*/


		  update [admin].[AccountingTreatment_V6]  set [ICPAccountingTreatmentID] =100202  where  [AccountingTreatmentID]  IN (100121,100326,100329)
		INSERT INTO [dbo].[SubLedger_V6]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
		   ,[TransactionReference]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]           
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
           ,[SubjectToICP]
           --,[SubjectToICPAssumption]
           ,[DueDate]  
           ,[SourceSystem]
           --,[Policy_Number]
           --,[PaymentMethod]
           --,[ICPPercentage]
           --,[CommissionICPPercent]
           --,[FETICPPercent]
           --,[ReportingAmount_3]
           --,[ReportingAmount_4]
           ,[GeneralDesc],
		   GD9,Gd8)
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,   
				'USD' as ConversionCode,
				1 as ConversionRate, 
			SUM(Amount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,
			L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, 	DueDate,SourceSystem,GeneralDesc, GD9 ,Gd8
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND((((s.Amount * -1)) * c.Multiplier) * ICPPercentage, 3) as Amount,
			
				CASE WHEN (s.Amount * -1)> 0 THEN c.CreditDebit ELSE c.ContraCreditDebit END as DebitCredit,
				1 as ConversionRate,    
				'USD' as ConversionCode,
				ROUND((((s.Amount * -1)) * c.Multiplier) * ICPPercentage, 3)  as OtherAmount,
			
				z.JournalType,    
				z.JournalSource,
				z.[Description], 
					case  when c.LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else c.LegalEntity end AS LegalEntity,	    	
			
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
            CASE  WHEN C.LEGALENTITY='' THEN 
			    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR')))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'')
					END ELSE C.LEGALENTITY END AS L_01,			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when c.LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR')))) THEN 
				  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,Gd8
			FROM subledger_v6 s
				 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
					
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
				    AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
								 
			WHERE
				s.Period =@Period -- Sent in from Package, Period YYYY0MM
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('PRORL') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('50751') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
				AND S.ICPPercentage IS NOT NULL
				and  S.L_01 not in ('AHK','BDA')
				And c.AccountingTreatmentID = 100202
			 
		) sub
	GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling,SubjectToICP,
			DueDate,SourceSystem,	L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
					GeneralDesc, GD9 ,Gd8
		HAVING 
			SUM(Amount) <> 0
	     



		/*
		* Step 3 - Calculate ICP OSLR for CATA Companies -- TRMT 20  
		*/


		---AT#20 Strats 
			---declare @Period VARCHAR(7) ='2014012'
		INSERT INTO [dbo].[SubLedger_V6]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
		   ,[TransactionReference]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]           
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
           ,[SubjectToICP]
           --,[SubjectToICPAssumption]
           ,[DueDate]  
           ,[SourceSystem]
           --,[Policy_Number]
           --,[PaymentMethod]
           --,[ICPPercentage]
           --,[CommissionICPPercent]
           --,[FETICPPercent]
           --,[ReportingAmount_3]
           --,[ReportingAmount_4]
           ,[GeneralDesc],
		   GD9,Gd8)
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,DebitCredit,   
				'USD' as ConversionCode,
				1 as ConversionRate, 
			SUM(Amount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,
		L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, 	DueDate,SourceSystem,GeneralDesc, GD9 ,Gd8
		FROM (		
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
		       
				CASE WHEN s.AccountingTreatmentID  IN (100009,100323,100329)
				THEN 
				ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3) 
				ELSE 
				ROUND(((S.AMOUNT ) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END AS AMOUNT,			
				CASE WHEN S.ACCOUNTINGTREATMENTID    IN (100009,100323,100329)
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				END  AS DEBITCREDIT,
					CASE WHEN s.AccountingTreatmentID IN (100009,100323,100329)
				THEN 
				ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3) 
				ELSE 
				ROUND(((S.AMOUNT ) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END  as OTHERAMOUNT,	
			    1 as ConversionRate,    
				'USD' as ConversionCode,
				z.JournalType,    
				z.JournalSource,
				z.[Description], 
					case  when c.LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else c.LegalEntity end AS LegalEntity,    	
			
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
               CASE  WHEN C.LEGALENTITY='' THEN 
              			    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
              				 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
              				  'USP'  ELSE ISNULL(S.L_01,'')
              					END ELSE C.LEGALENTITY END AS L_01,	 		 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when c.LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9 ,Gd8
			FROM subledger_v6 s
				   
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100020 -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
				    AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
								 
			WHERE
				s.Period =@Period -- Sent in from Package, Period YYYY0MM
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('RESRV') -- Limit to Direct and Ceded Loss Adjustemnet Expenses
				AND s.AccountCode IN ('50501','50601') -- Limit to the source of LAE (JournalSource RESRV also has OSLR)
			--	AND s.LegalEntity IN ('DCI','DCS','DPR')
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
			 and  S.L_01 not in ('AHK','BDA')
				 
			) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling,SubjectToICP,
			DueDate,SourceSystem,	L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
					GeneralDesc, GD9 ,Gd8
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





