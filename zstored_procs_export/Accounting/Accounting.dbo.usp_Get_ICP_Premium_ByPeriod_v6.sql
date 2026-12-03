-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_Premium_ByPeriod_v6



CREATE  PROCEDURE   [dbo].[usp_Get_ICP_Premium_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS 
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
		* Step 1 - Calculate ICP Premium for policies subject to ICP
		*/				
	--declare @Period VARCHAR(7) ='2014011' 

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

	
		-- declare @Period VARCHAR(7) ='2014012'   
		
		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
	
			SUM(Amount) AS Amount,DebitCredit,ConversionCode,ConversionRate,SUM(Otheramount) AS OtherAmount,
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc, GD9 ,GD8
					 
		FROM (	
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN C.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE C.ACCOUNTCODE  END AS ACCOUNTCODE,
				Z.TRANSACTIONREFERENCE,    
				S.TRANSACTIONDATE,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421')
				THEN ROUND(((S.AMOUNT) * C.MULTIPLIER * -1) * ICPPERCENTAGE, 3)
				ELSE
				ROUND(((S.AMOUNT) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END AS AMOUNT,
				CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421')
				THEN CASE WHEN S.AMOUNT * -1 > 0  THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				ELSE 
				CASE WHEN S.AMOUNT > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				END  AS DEBITCREDIT,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,		
	           CASE WHEN S.ACCOUNTINGTREATMENTID IN ('100501','100421')
				THEN ROUND(((S.AMOUNT) * C.MULTIPLIER * -1) * ICPPERCENTAGE, 3)
				ELSE
				ROUND(((S.AMOUNT) * C.MULTIPLIER) * ICPPERCENTAGE, 3) END OTHERAMOUNT,
				   
				Z.JOURNALTYPE,    
				z.JournalSource,
				z.[Description] +' - ' + z.SourceSystem AS Description , 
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
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.ICPAccountingTreatmentID -- Match based on the ICP treatment assocated with the Source Treatment
					 
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					--and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
					AND s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.SourceSystem =z.SourceSystem
					
			 
				
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS


	    
			WHERE
				s.Period = @Period--2014012 -- Sent in from Package, Period YYYY0MM
				AND s.SourceSystem =@SrcSystem 
				AND s.JournalSource IN ('PREM','PROPM') -- Limit to Direct and Ceded Premium to calc Premiumn ICP
				AND LEFT(s.AccountCode,1) = '4' -- Limit SubLeder source to one side of the C/D transaction
				--AND S.ICPPercentage IS NOT NULL
				--AND z.LegalEntity ='USC'
				--and c.LegalEntity =''
				and  S.L_01 not in ('AHK','BDA')
				

				 
		) sub
		GROUP by
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,DebitCredit,ConversionCode,ConversionRate,JournalType,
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
					L_10 ,
					GeneralDesc, GD9 ,GD8
					 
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




