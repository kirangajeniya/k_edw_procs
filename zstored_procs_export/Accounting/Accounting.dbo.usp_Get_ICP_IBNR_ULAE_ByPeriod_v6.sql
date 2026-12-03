-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_ULAE_ByPeriod_v6

CREATE  PROCEDURE [dbo].[usp_Get_ICP_IBNR_ULAE_ByPeriod_v6] @Period VARCHAR(7) AS 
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
		   GD9)
	
	SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity, L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10 ,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem ,GD1, GD9 
		FROM (
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				(s.ULAE_AMT_ICP_VERSION * c.Multiplier) AS Amount,
				CASE WHEN (s.ULAE_AMT_ICP_VERSION) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				(s.ULAE_AMT_ICP_VERSION * c.Multiplier) AS OtherAmount,
				Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard				
				z.JournalSource,
				z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  	
					case  when c.LegalEntity='' then  S.MBU
					else c.LegalEntity end AS LegalEntity,				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				 z.SourceSystem  AS SourceSystem,
				  case  when c.LegalEntity='' then isnull(s.L01,'')
					else c.LegalEntity end AS L01,

			 
			isnull(L02,'') L02,
			isnull(L03,'') L03,
			isnull(L04,'') L04,
			isnull(L05,'') L05,
			 case  when c.LegalEntity='' then isnull(s.L06,'')
					else 'BBDA' end AS L06,
			isnull(L07,'') L07,
			isnull(L08,'') L08,
			isnull(L09,'') L09,
			isnull(L10,'') L10,
			 CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS GeneralDesc,
			isnull(s.L01,'') as GD9,GD1
		    
				from IBNR.dbo.ULAE_Monthly_SunGL_Staging s  
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100018 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6  z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource=z.SourceSystem
			--INNER JOIN DM_DataStandard.SunGL.BranchMap BM
			--	on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
			--		and s.ANAL_T7 = BM.EdwBranchCode	
								
			WHERE
				s.Period = @Period -- Accrual treatment, pull MTD
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
			--	And s.ULAE_AMT_ICP_VERSION  <> 0
				and  S.L01 not in ('AHK','BDA','DCI','DCS','DPR')
				
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem,L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10 , GD9 ,GD1		
		HAVING 
			SUM(Amount) <> 0

 END 
 END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH



