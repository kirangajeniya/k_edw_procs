-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_Commission_ByPeriod_v6



CREATE  PROCEDURE	  [dbo].[usp_Get_ICP_Commission_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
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
 --declare @Period VARCHAR(7) =2014012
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
           ,[SubjectToICPAssumption]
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
		   GD9,GD8)
		
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (		
			
			SELECT 
 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN Z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS 
				ELSE Z.ACCOUNTCODE  END AS ACCOUNTCODE,
				z.TransactionReference,    
				s.TransactionDate,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then 
				 ROUND(((s.Amount) * z.Multiplier *-1) * ICPPercentage *  s.CommissionICPPercent , 3) else
				  ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage *  s.CommissionICPPercent , 3) End  as Amount,			
			    CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421')
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN z.CREDITDEBIT ELSE z.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN z.CREDITDEBIT ELSE z.CONTRACREDITDEBIT END
				END  AS CreditDebit,
				1 as ConversionRate,    
				'USD' as ConversionCode,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then 
				 ROUND(((s.Amount) * z.Multiplier *-1) * ICPPercentage *  s.CommissionICPPercent , 3) else
				  ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage *  s.CommissionICPPercent , 3) End as OtherAmount,			      
				z.JournalType,    
				z.JournalSource,  
				z.[Description],  
					case  when Z.C_LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else Z.C_LegalEntity end AS LegalEntity, 	  	
				
				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
				 CASE  WHEN Z.C_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE Z.C_LegalEntity END AS L_01,	
			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when Z.C_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			s.SourceSystem  as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID in (100013) -- Hard coding to the ICP Treatments for Commission
				) z
				
					on z.LegalEntity = s.LegalEntity
					AND s.SourceSystem =z.SourceSystem
		     	INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
        
				 
			 

 
			 
			WHERE
				s.Period = @Period 
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('PREM') -- Limit to Direct Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
			    AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				--and z.LegalEntity IN ('DNA','DSI')
				--and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			     and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc,GD9,GD8  
		HAVING 
			SUM(Amount) <> 0	
			Union 
--- Bring BDA 
				SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (		
			
			SELECT 
 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN Z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE Z.ACCOUNTCODE  END AS ACCOUNTCODE,
				z.TransactionReference,    
				s.TransactionDate,
			    CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then 
				 ROUND(((s.Amount) * z.Multiplier *-1) * ICPPercentage *  s.CommissionICPPercent , 3) else
				  ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage *  s.CommissionICPPercent , 3) End  as Amount,			
			    CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421')
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN z.CREDITDEBIT ELSE z.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN z.CREDITDEBIT ELSE z.CONTRACREDITDEBIT END
				END  AS CreditDebit,
				1 as ConversionRate,    
				'USD' as ConversionCode,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then 
				 ROUND(((s.Amount) * z.Multiplier *-1) * ICPPercentage *  s.CommissionICPPercent , 3) else
				  ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage *  s.CommissionICPPercent , 3) End as OtherAmount,		      
				z.JournalType,    
				z.JournalSource,  
				z.[Description],  
				case  when Z.C_LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else Z.C_LegalEntity end AS LegalEntity, 	  	
				
				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
				 CASE  WHEN Z.C_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE Z.C_LegalEntity END AS L_01,	
			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when Z.C_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			s.SourceSystem as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9 ,GD8
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID in (100013) -- Hard coding to the ICP Treatments for Commission
				) z
					on z.LegalEntity = 'BDA'
					AND s.SourceSystem =z.SourceSystem
			
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS

	 	

 
			 
			WHERE
				s.Period = @Period
				AND s.SourceSystem =@SrcSystem 
			    AND s.JournalSource IN ('PREM') -- Limit to Direct Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
			    AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				--and z.LegalEntity IN ('DNA','DSI')
				--and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
				and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc,GD9,GD8    
		HAVING 
			SUM(Amount) <> 0	
					
		UNION
 
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (		
			
			SELECT 
 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN Z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS 
				ELSE Z.ACCOUNTCODE  END AS ACCOUNTCODE,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage, 3)  as Amount,			
				CASE WHEN s.Amount > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as CreditDebit,
				1 as ConversionRate,    
				'USD' as ConversionCode,				
				ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage, 3) as OtherAmount,			      
				z.JournalType,    
				z.JournalSource,  
				z.[Description],  
					case  when Z.C_LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else Z.C_LegalEntity end AS LegalEntity, 	  	
				
				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
				 CASE  WHEN Z.C_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE Z.C_LegalEntity END AS L_01,	

			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when Z.C_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			s.SourceSystem as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID in (100195) -- Hard coding to the ICP Treatments for Commission
				) z
					on z.LegalEntity = s.LegalEntity
					AND s.SourceSystem =z.SourceSystem
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
        

 
			 
			WHERE
				s.Period =@Period
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('PROCM') -- Limit to Direct Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '5' -- Limit SubLeder source to one side of the C/D transaction
			--	AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				--and z.LegalEntity IN ('DNA','DSI')
				--and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			    and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc,GD9,GD8    
		HAVING 
			SUM(Amount) <> 0	
Union 

--BDA ffor 195

	SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode
			,ConversionRate
			,SUM(Otheramount) AS OtherAmount,
			JournalType,JournalSource, [Description], LegalEntity,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10 ,
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (		
			
			SELECT 
 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN Z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE Z.ACCOUNTCODE  END AS ACCOUNTCODE,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage, 3) as Amount,			
				CASE WHEN s.Amount > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as CreditDebit,
				 1 as ConversionRate,    
				'USD' as ConversionCode,				
				ROUND(((s.Amount) * z.Multiplier ) * ICPPercentage, 3) as OtherAmount,			      
				z.JournalType,    
				z.JournalSource,  
				z.[Description],  
				case  when Z.C_LegalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else Z.C_LegalEntity end AS LegalEntity, 	  	
				
				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
				 CASE  WHEN Z.C_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE Z.C_LegalEntity END AS L_01,	
			 
				isnull(L_02,'') L_02,
				isnull(L_03,'') L_03,
				isnull(L_04,'') L_04,
				isnull(L_05,'') L_05,
				case  when Z.C_LegalEntity='' then isnull(s.L_06,'')
				else 'BBDA' end AS L_06,
				isnull(L_07,'') L_07,
				isnull(L_08,'') L_08,
				isnull(L_09,'') L_09,
				isnull(L_10,'') L_10,
				s.SourceSystem as GeneralDesc,
				CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8  
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID in (100195) -- Hard coding to the ICP Treatments for Commission
				) z
					on z.LegalEntity = 'BDA'
					AND s.SourceSystem =z.SourceSystem
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
        
 
			 
			WHERE
				s.Period = @Period
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('PROCM') -- Limit to Direct Premium to calc Commission ICP (based on Premium *.25)
				AND LEFT(s.AccountCode,1) = '5' -- Limit SubLeder source to one side of the C/D transaction
			    AND S.ICPPercentage IS NOT NULL			
				and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc ,GD9  ,GD8   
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




