-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_FET_ByPeriod_v6



CREATE  PROCEDURE  [dbo].[usp_Get_ICP_FET_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
BEGIN TRY
	
	-- Storage area for error messages
	DECLARE @vsPrintMessage varchar(255)

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Make sure Period is set, if not throw an error
	IF @SrcSystem is null or @SrcSystem = ' ' 
		BEGIN
			SET @vsPrintMessage = 'Source System  Parameter Not Set Correctly '  
			EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
		END
		IF @Period is null or @Period = ' ' 
		BEGIN
			SET @vsPrintMessage = 'Source System  Not Set Correctly '  
			EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
		END
	ELSE
	BEGIN
		/*
		* Step 1 - Calculate FET by taking (Premium Booking * 70%) 1% (see other rules in spec for 50% and 90% cases)
		*/

		--declare @Period VARCHAR(7)=2014012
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
			ROUND(SUM(Amount),3) AS Amount,CreditDebit,ConversionCode,ConversionRate, 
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,Gd8
		FROM (				
			SELECT 
			    z.AccountingTreatmentID,
				
				s.Period,     
				CASE  WHEN z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
					ELSE z.ACCOUNTCODE  END AS ACCOUNTCODE,
				z.TransactionReference,    
				s.TransactionDate,
				 CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then
				ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.FETICPPercent  * -1, 3) 
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.FETICPPercent , 3) END AS Amount,
				 CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then
			  	CASE WHEN s.Amount * -1  > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END 
				ELSE CASE WHEN s.Amount  > 0 THEN z.CreditDebit ELSE z.ContraCreditDebit END END  as CreditDebit,
				'USD'  AS ConversionCode,    
				1 AS ConversionRate,
				 CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421') Then
				ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.FETICPPercent  * -1, 3) 
				ELSE  ROUND(((s.Amount) * z.Multiplier) * ICPPercentage * s.FETICPPercent , 3) END as OtherAmount,
			   
				z.JournalType,    
				z.JournalSource,  
				z.[Description], 
					case  when z.C_LEgalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else z.C_LEgalEntity END AS LegalEntity,	  			  
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				s.DueDate,
				z.SourceSystem,
				  
					 CASE  WHEN z.C_LEgalEntity='' THEN 
								    CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
									 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
									  'USP'  ELSE ISNULL(S.L_01,'')
										END ELSE z.C_LEgalEntity END AS L_01,			 
			isnull(L_02,'') L_02,
			isnull(L_03,'') L_03,
			isnull(L_04,'') L_04,
			isnull(L_05,'') L_05,
			isnull(L_06,'') L_06,		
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
			INNER JOIN -- Get Destination Accounting Treatment Data for FET
				(SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs


				WHERE 
					c.AccountingTreatmentID = 100114 -- Hard coding to the ICP Treatments for DAC (Direct)
				) z
					ON z.LegalEntity = s.LegalEntity
					AND z.SourceSystem=s.SourceSystem
					
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS

				
			WHERE
				s.Period = @Period
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('PREM') -- Limit to Direct Premium to calc FET ICP (based on Prem *.70 * .1)
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
				AND Amount <> 0 -- Don't bring back zero transactions
				AND S.ICPPercentage IS NOT NULL
				
				 	 and  S.L_01 not in ('AHK','BDA')
			)sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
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



