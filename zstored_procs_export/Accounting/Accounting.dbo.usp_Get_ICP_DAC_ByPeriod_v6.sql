-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_DAC_ByPeriod_v6


 
CREATE  PROCEDURE [dbo].[usp_Get_ICP_DAC_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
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
		* Step 1 - Calculated DAC by taking (Direct UEPR * 70%) * 25% (see other rules in spec for 50% and 90% cases)
		*/
--declare @Period VARCHAR(7) ='2014012' 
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
			ROUND(SUM(Amount),3) AS Amount,DebitCredit,ConversionCode
			,ConversionRate
			,ROUND(SUM(Otheramount),3) AS OtherAmount,JournalType,JournalSource, [Description], LegalEntity,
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (	

	 
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,
				z.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				CASE WHEN S.ACCOUNTINGTREATMENTID  IN ('100002','100301') THEN 
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3)
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3) END AS Amount,
			     CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')  THEN 
				CASE WHEN s.Amount *-1 > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END
				ELSE CASE WHEN s.Amount  > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END END   as DebitCredit,
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')  THEN 
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3)
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3) END AS OtherAmount,
			    
				CASE RIGHT(@PERIOD,2) 
					WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
					ELSE z.JournalType -- Otherwise do th standard
				END AS JournalType,    
				z.JournalSource,  
				CASE WHEN  s.AccountCode ='41101' THEN 
				z.[Description] +' - ASSUMED - ' + z.SourceSystem  ELSE  
				z.[Description] +' - ' + z.SourceSystem END AS Description ,   
				case  when z.c_LegalEntity='' then  CASE WHEN 
							S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
			                'USC' ELSE 
							S.LegalEntity  END 
								else z.LegalEntity end AS LegalEntity, 
						
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,	  CASE  WHEN Z.c_LegalEntity='' THEN 
				CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				(S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
				'USP'  ELSE ISNULL(S.L_01,'')
				END ELSE z.LEGALENTITY END AS L_01,								 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when z.c_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			left outer join  -- Get Destination Accounting Treatment Data for DAC Ceded
				(SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalTypeYE,z.JournalSource,z.SourceSystem,z.LEgalEntity,z.TransactionReference,z.Description,c.LegalEntity AS c_LegalEntity
				 FROM
					admin.AccountingTreatmentControl_v6 c
				right  outer  JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID = 100015 -- Hard coding to the ICP Treatments for DAC (Direct)
					
				) z
					
					on 
					z.LEgalEntity = s.LEgalEntity
					AND z.SourceSystem = s.SourceSystem
					 
				
 
			WHERE
				s.Period =  @PERIOD
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('UEPR') -- Limit to Direct UEPR to calc DAC ICP (based on UEPR *.25)
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
				AND Amount <> 0 -- Don't bring back zero transactions
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				---and z.LegalEntity IN ('DNA','DSI')
					and  S.L_01 not in ('AHK','BDA')
				--and s.ANAL_T0 NOT IN (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, SubjectToPooling, SubjectToICP,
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

		--- AT 15BDA


		
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			ROUND(SUM(Amount),3) AS Amount,DebitCredit,ConversionCode
			,ConversionRate
			,ROUND(SUM(Otheramount),3) AS OtherAmount,JournalType,JournalSource, [Description], LegalEntity,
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8 
		FROM (	

	 
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,
				z.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')THEN 
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3)
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3) END AS Amount,
			     CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')  THEN 
				CASE WHEN s.Amount *-1 > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END
				ELSE CASE WHEN s.Amount  > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END END   as DebitCredit,
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301') THEN 
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3)
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.CommissionICPPercent, 3) END AS OtherAmount,
			    
				CASE RIGHT(@PERIOD,2) 
					WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
					ELSE z.JournalType -- Otherwise do th standard
				END AS JournalType,    
				z.JournalSource,  
				CASE WHEN  s.AccountCode ='41101' THEN 
				z.[Description] +' - ASSUMED - ' + z.SourceSystem  ELSE  
				z.[Description] +' - ' + z.SourceSystem END AS Description , 
				case  when z.c_LegalEntity='' then  CASE WHEN 
							S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
			                'USC' ELSE 
							S.LegalEntity  END 
								else z.LegalEntity end AS LegalEntity,  
						
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,	  CASE  WHEN z.c_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE z.c_LegalEntity END AS L_01,	 

			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when z.c_LegalEntity='' then isnull(s.L_06,'')
			else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8 
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			left outer join  -- Get Destination Accounting Treatment Data for DAC Ceded
				(SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalTypeYE,z.JournalSource,z.SourceSystem,z.LEgalEntity,z.TransactionReference,z.Description,c.LegalEntity AS c_LegalEntity
				 FROM
					admin.AccountingTreatmentControl_v6 c
				right  outer  JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID = 100015 -- Hard coding to the ICP Treatments for DAC (Direct)
					
				) z
					
					on z.SourceSystem = s.SourceSystem
					and z.LEgalEntity = 'BDA'

						 
			
 
			WHERE
				s.Period =  @PERIOD
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('UEPR') -- Limit to Direct UEPR to calc DAC ICP (based on UEPR *.25)
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
				AND Amount <> 0 -- Don't bring back zero transactions
				AND S.ICPPercentage IS NOT NULL
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU and NUI -- 27-Sep-2011
				---and z.LegalEntity IN ('DNA','DSI')
				and  S.L_01 not in ('AHK','BDA')
				--and s.ANAL_T0 NOT IN (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
			) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, SubjectToPooling, SubjectToICP,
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
							
		Union all 
		/*
		* Step 2 - Calculated DAC by taking (Ceded UEPR * 70%) * 25% (see other rules in spec for 50% and 90% cases)
		*/

		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			ROUND(SUM(Amount),3) AS Amount,DebitCredit,ConversionCode,ConversionRate, 
			ROUND(SUM(Otheramount),3) AS OtherAmount,JournalType,JournalSource, [Description], LegalEntity, 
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,Gd9,GD8  
		FROM (
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				z.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage , 3) as Amount,
				
				CASE WHEN (s.Amount *-1) > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as DebitCredit,
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,
				ROUND(((s.Amount * -1) * z.Multiplier) * ICPPercentage , 3) as OtherAmount,
			
				CASE RIGHT(@PERIOD,2) 
					WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
					ELSE z.JournalType -- Otherwise do th standard
				END AS JournalType,  
				z.JournalSource,  
				z.[Description],
				case  when z.c_LegalEntity='' then  CASE WHEN 
							S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
			                'USC' ELSE 
							S.LegalEntity  END 
								else z.LegalEntity end AS LegalEntity, 	
				 CASE  WHEN z.c_LegalEntity='' THEN 
							    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
								 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L_01,'')
									END ELSE z.c_LegalEntity END AS L_01,	
						 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when z.c_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,					
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,GD8 
			from 
				dbo.SubLedger_v6 s 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN -- Get Destination Accounting Treatment Data for DAC Ceded
				(SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalTypeYE,z.JournalSource,z.SourceSystem,z.LEgalEntity,TransactionReference,z.Description,c.LegalEntity AS c_LegalEntity
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = c.LegalEntity 
				WHERE 
					c.AccountingTreatmentID = 100198 -- Hard coding to the ICP Treatments for DAC (Direct)
				) z
					
					on z.SourceSystem = s.SourceSystem
					and z.LEgalEntity = s.LEgalEntity

			 
			WHERE
				s.Period = @PERIOD
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('PROCD') -- Limit to Ceded UEPR to calc DAC ICP (based on UEPR *.25)
				AND LEFT(s.AccountCode,1) = '5' -- Limit SubLeder source to one side of the C/D transaction
				AND Amount <> 0 -- Don't bring back zero transactions
				AND S.ICPPercentage IS NOT NULL
				 and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,
				L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc ,GD9,GD8 
		HAVING 
			SUM(Amount) <> 0

	Union all 

		
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			ROUND(SUM(Amount),3) AS Amount,DebitCredit,ConversionCode,ConversionRate, 
			ROUND(SUM(Otheramount),3) AS OtherAmount,JournalType,JournalSource, [Description], LegalEntity, 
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,Gd9 ,GD8  
		FROM (
			SELECT 
				z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				z.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
				ROUND(((s.Amount *-1) * z.Multiplier) * ICPPercentage , 3) as Amount,
				
				CASE WHEN (s.Amount *-1)  > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END as DebitCredit,
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,
				ROUND(((s.Amount*-1) * z.Multiplier) * ICPPercentage , 3)  as OtherAmount,
			
				CASE RIGHT(@PERIOD,2) 
					WHEN '12' THEN z.JournalTypeYE -- When in December, we do the Year End (YE) Journal Type
					ELSE z.JournalType -- Otherwise do th standard
				END AS JournalType,  
				z.JournalSource,  
				z.[Description],
				case  when z.c_LegalEntity='' then  CASE WHEN 
							S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
			                'USC' ELSE 
							S.LegalEntity  END 
								else z.LegalEntity end AS LegalEntity, 	
				  CASE  WHEN Z.c_LegalEntity='' THEN 
				CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
				(S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
				'USP'  ELSE ISNULL(S.L_01,'')
				END ELSE z.LEGALENTITY END AS L_01,	

			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			 case  when z.c_LegalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9  ,					
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,GD8 
			from 
				dbo.SubLedger_v6 s 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN -- Get Destination Accounting Treatment Data for DAC Ceded
				(SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalTypeYE,z.JournalSource,z.SourceSystem,z.LEgalEntity,TransactionReference,z.Description,c.LegalEntity AS c_LegalEntity
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID = 100198 -- Hard coding to the ICP Treatments for DAC (Direct)
				) z
					
					on z.SourceSystem = s.SourceSystem
					and z.LEgalEntity = 'BDA'

				 
					 
			WHERE
				s.Period = @PERIOD
			   AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				AND s.JournalSource IN ('PROCD') -- Limit to Ceded UEPR to calc DAC ICP (based on UEPR *.25)
				AND LEFT(s.AccountCode,1) = '5' -- Limit SubLeder source to one side of the C/D transaction
				AND Amount <> 0 -- Don't bring back zero transactions
				AND S.ICPPercentage IS NOT NULL
				 and  S.L_01 not in ('AHK','BDA')
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity, SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,
				L_01,
					L_02,
					L_03,
					L_04,
					L_05,
					L_06,
					L_07,
					L_08,
					L_09,
					L_10,GeneralDesc,GD9 ,GD8 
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




