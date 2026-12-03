-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_UEPR_ByPeriod_v6


 
CREATE  PROCEDURE   [dbo].[usp_Get_ICP_UEPR_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25)AS 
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
	--	declare @Period VARCHAR(7) ='2014012' 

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
					L_10 ,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,GD9,GD8
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,
				c.AccountCode,
				z.TransactionReference,    
				s.TransactionDate,
			CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')
				THEN ROUND(((S.AMOUNT) * C.MULTIPLIER * -1) * ICPPERCENTAGE, 3)
				ELSE
				ROUND(((S.AMOUNT) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END AS AMOUNT,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				END  AS CreditDebit,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,		
	           CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100002','100301')
				THEN ROUND(((S.AMOUNT) * C.MULTIPLIER * -1) * ICPPERCENTAGE, 3)
				ELSE
				ROUND(((S.AMOUNT) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END OTHERAMOUNT,
			
				 z.JournalType -- Otherwise do th standard
				 AS JournalType,
				z.JournalSource,
				z.[Description] +'-'+ z.SourceSystem as Description , 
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
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID -- Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					-- and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
					  and  z.SourceSystem = s.SourceSystem
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
					 
			WHERE
				s.Period = @Period
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('UEPR','PROCU') -- Limit to Direct and Ceded Premium to calc Premiumn ICP
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
				--AND ((s.SubjectToICP = 1) OR (s.SubjectToICPAssumption = 1)) -- Load all ICP including DSI Assumed in to DNA (SubjectToICPAssumption)
			--	AND s.Amount <> 0 -- Don't need any 0 transactions (which shouldn't exist in the first place)
				--And z.LegalEntity NOT in ('AWU','NUI','AUR') -- Exclude ICP for AWU,AUR and NUI -- 27-Sep-2011
				AND S.ICPPercentage IS NOT NULL
				--AND z.LegalEntity IN ('DNA','DSI')
				--and s.ANAL_T0 not in (Select distinct ProvinceCode from admin.CanadaProvinceTaxRate)
				 and  S.L_01 not in ('AHK','BDA')
			) sub
		GROUP by
			AccountingTreatmentID,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode
			,ConversionRate
			,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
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
					L_10,GeneralDesc,GD9,GD8  
			
		--	
		-- Logic Complete
		--
		
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH




 
