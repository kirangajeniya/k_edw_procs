-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod_v6



CREATE  PROCEDURE   [dbo].[usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod_v6] @Period VARCHAR(7),@SrcSystem VARCHAR(25) AS  
 
/**********************************************************************************
**     Name:    usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod
**     Desc:    Loads ICP IBNR Gross for DSI and DNA from Section 2.3.7 of the spec
**     Tables:  
**
** 		IBNR.dbo.IBNR_Monthly_SunGL_Staging 
** 			Source Fact table of all direct and ceded Gross IBNR on a monthly basis
**
** 		IBNR.dbo.IBNR_Quarterly_SunGL_Staging 
** 			Source Fact table of all direct and ceded Gross IBNR adjustments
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
**		02/11/2011	Jeff Devine		Initial Version
**		03/02/2011	Jeff Devine		Added in Quarterly table
**		03/03/2011	Jeff Devine		Change Quarterly Calc
**		05/13/2011	Jeff Devine		Fixed issue with Quarterly's Journal Type
**		07/08/2011	Jeff Devine		Added AWU & NUI Section, fixed rounding issues
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**		01/20/2012	Vikram Bade		Overhaul of Treatment 17. Renamed the Procedure from usp_Get_ICP_IBNRGross_ByPeriod
**									to 	usp_Get_ICP_IBNR_Monthly_Dragon_ByPeriod
**		02/14/2012	Vikram Bade		Formatted Procedure as per Template
**		03/28/2012	Vikram Bade		Removed all sorts of Rounding and Conversions
**	    06/26/2012	Vikram Bade		Added AUR to INCLUDE list
**	    10/08/2012	Vikram Bade		Added a Join to DM_DataStandard.SunGL.BranchMap specially to handle LONDON for DNA and pick LON for T7
**	    06/13/2013	Vikram Bade		Added AWAE to the last two select statements for SME (AWL)
**
**
**********************************************************************************/

	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
BEGIN TRY
	
		BEGIN TRANSACTION
		
		/*
		* Step 1 - Calculate ICP Monthly IBNR Gross for DNA and all the Legal Entities it assumes
		*/	

		--declare @Period VARCHAR(7)  ='2015009'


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
				((CONVERT(DECIMAL  (15,3),s.GrossIBNRChange_Total)) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.GrossIBNRChange_Total) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((CONVERT(DECIMAL  (15,3),s.GrossIBNRChange_Total)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard				
				z.JournalSource,
				z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
				 	case  when c.LegalEntity='' then  CASE WHEN 
				 				S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				                 'USC' ELSE 
				 				S.MBU  END 
				 			else c.LegalEntity end AS LegalEntity,					 				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				 z.SourceSystem  AS SourceSystem,
				 CASE  WHEN C.LEGALENTITY='' THEN 
							    CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
								 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L01,'')
									END ELSE C.LEGALENTITY END AS L01,	

			 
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
			CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
							 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L01,'') END AS GD9
			,GD1
		    
				   FROM IBNR.dbo.IBNR_Monthly_SunGL_Staging s  
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100017 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6  z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource=z.SourceSystem
			--INNER JOIN DM_DataStandard.SunGL.BranchMap BM
			--	on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
			--		and s.ANAL_T7 = BM.EdwBranchCode	
								
			WHERE
				s.Period = @Period --'2014011' -- Accrual treatment, pull MTD
				AND s.PolicySource =@SrcSystem 
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				And s.GrossIBNRChange_Total <> 0
				and  S.L01 not in ('AHK','BDA')
				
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
		UNION ALL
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
				(CONVERT(DECIMAL  (15,3),s.ULAE_AMT_ICP_VERSION) * c.Multiplier) AS Amount,
				CASE WHEN (s.ULAE_AMT_ICP_VERSION) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				(CONVERT(DECIMAL  (15,3),s.ULAE_AMT_ICP_VERSION) * c.Multiplier) AS OtherAmount,
				Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard				
				z.JournalSource,
				z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  	
						case  when c.LegalEntity='' then  CASE WHEN 
				 				S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				                 'USC' ELSE 
				 				S.MBU  END 
				 			else c.LegalEntity end AS LegalEntity,					
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				 z.SourceSystem  AS SourceSystem,
				 CASE  WHEN C.LEGALENTITY='' THEN 
							    CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
								 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L01,'')
									END ELSE C.LEGALENTITY END AS L01,	

			 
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
			CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
							 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L01,'') END AS GD9,GD1
		    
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
				AND s.PolicySource =@SrcSystem 
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
			--	And s.ULAE_AMT_ICP_VERSION  <> 0
				and  S.L01 not in ('AHK','BDA')
				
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
						
		UNION ALL 
		
		/*
		* Step 2 - Calculate ICP Monthly IBNR CEDED for DNA and all the Legal Entities it assumes
		*/	

	

		SELECT AccountingTreatmentID,Period,AccountCode,TransactionReference, TransactionDate,
			SUM(Amount) AS Amount,CreditDebit,ConversionCode,ConversionRate,
			SUM(Otheramount) AS OtherAmount,JournalType,JournalSource, [Description], 
			LegalEntity,L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10 ,SubjectToPooling, SubjectToICP,	SubjectToICPAssumption,	DueDate,SourceSystem ,GD1,GD9 
		FROM (
			SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				c.AccountCode,
				z.TransactionReference,
				CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
				((CONVERT(DECIMAL  (15,3),s.CededIBNRChange_Total) * -1) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.CededIBNRChange_Total * -1) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((CONVERT(DECIMAL  (15,3),s.CededIBNRChange_Total) * -1) * s.TransactionICP) * c.Multiplier AS OtherAmount,
					Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard		 
				z.JournalSource,
				z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description,   	
				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem,
					case  when c.LegalEntity='' then  CASE WHEN 
				 				S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				                 'USC' ELSE 
				 				S.MBU  END 
				 			else c.LegalEntity end AS LegalEntity,		
				  CASE  WHEN C.LEGALENTITY='' THEN 
							    CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
								 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L01,'')
									END ELSE C.LEGALENTITY END AS L01,			 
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
			CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
							 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L01,'') END AS GD9,GD1
			 FROM 
				IBNR.dbo.IBNR_Monthly_SunGL_Staging s  
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100045 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6  z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
					AND s.PolicySource=z.SourceSystem
			--INNER JOIN DM_DataStandard.SunGL.BranchMap BM
			--	on SubString(BM.EdwBusinessType,1,1) = s.ANAL_T1
			--		and s.ANAL_T7 = BM.EdwBranchCode	
							
			WHERE
					s.Period = @Period  -- Accrual treatment, pull MTD
					AND s.PolicySource =@SrcSystem 
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				And s.CededIBNRChange_Total <> 0
				and  S.L01 not in ('AHK','BDA')
				 
		) sub
		GROUP BY
			AccountingTreatmentID,SubjectToICPAssumption,Period,AccountCode,TransactionReference,    
			TransactionDate,CreditDebit,ConversionCode,ConversionRate,JournalType,
			JournalSource, [Description],LegalEntity,L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10 ,SubjectToPooling, SubjectToICP,
			SubjectToICPAssumption,	DueDate,SourceSystem	,GD1,GD9 	
		HAVING 
			SUM(Amount) <> 0	
			
		UNION All		
		/* Calcualte Monthly AlAE ICP */

		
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
				((CONVERT(DECIMAL  (15,3),s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.GROSS_ALAE_AMT) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((CONVERT(DECIMAL  (15,3),s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard				
				z.JournalSource,
				--z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
				z.[Description],

			 

				 	--case  when c.LegalEntity='' then  
						--		CASE WHEN S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN 'USC' 
						--		ELSE S.MBU  
						--		END 
				 	--		else c.LegalEntity end AS LegalEntity,	

				CASE WHEN S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN 'USC' 
								ELSE S.MBU  
								END 
				AS LegalEntity,
							
											 				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				 z.SourceSystem  AS SourceSystem,
				 CASE  WHEN C.LEGALENTITY='' THEN 
							    CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
								 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L01,'')
									END ELSE C.LEGALENTITY END AS L01,	

			 
			isnull(L02,'') L02,
			isnull(L03,'') L03,
			isnull(L04,'') L04,
			isnull(L05,'') L05,
			isnull(L06,'') L06,
			isnull(L07,'') L07,
			isnull(L08,'') L08,
			isnull(L09,'') L09,
			--ISNULL(L10,'') L10,
			CASE WHEN S.L01 IN ('DCI','DCS','DPR') THEN LEFT(isnull(L10,'') ,3) ELSE isnull(L10,'') END AS L10,
			 CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS GeneralDesc,

			--CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
			--				 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
			--				  'USP'  ELSE ISNULL(S.L01,'') END AS GD9

			'' GD9
		 
			, GD1
		    
	
	 FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging s  
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100203 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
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
				AND s.PolicySource =@SrcSystem 
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				And s.GROSS_ALAE_AMT <> 0
				and  S.L01 not in ('AHK','BDA')
				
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

	    UNION ALL
        
		/*Calculate Ceded ALAE Mounthly ICP */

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
				((CONVERT(DECIMAL  (15,3),s.CEDED_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS Amount,
				CASE WHEN (s.CEDED_ALAE_AMT) > 0 
					THEN c.CreditDebit 
					ELSE c.ContraCreditDebit 
				END as CreditDebit,
				'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
				'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
				((CONVERT(DECIMAL  (15,3),s.CEDED_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
				Case when substring(s.Period,5,3) = '012'
							then z.JournalTypeYE
							else  z.JournalType	
					 end as JournalType , -- Otherwise do th standard				
				z.JournalSource,
				--z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
				z.[Description],
				 	--case  when c.LegalEntity='' then  CASE WHEN 
				 	--			S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				    --               'USC' ELSE 
				 	--			S.MBU  END 
				 	--		else c.LegalEntity end AS LegalEntity,	

					CASE WHEN 
				 				S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				                 'USC' ELSE 
				 				S.MBU  END	
					AS LegalEntity,	
											 				
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				 z.SourceSystem  AS SourceSystem,
				 CASE  WHEN C.LEGALENTITY='' THEN 
							    CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
								 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
								  'USP'  ELSE ISNULL(S.L01,'')
									END ELSE C.LEGALENTITY END AS L01,	

			 
			isnull(L02,'') L02,
			isnull(L03,'') L03,
			isnull(L04,'') L04,
			isnull(L05,'') L05,
			isnull(L06,'') L06,
			isnull(L07,'') L07,
			isnull(L08,'') L08,
			isnull(L09,'') L09,
			--ISNULL(L10,'') L10,
			CASE WHEN S.L01 IN ('DCI','DCS','DPR') THEN LEFT(isnull(L10,'') ,3) ELSE isnull(L10,'') END AS L10,
			 CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS GeneralDesc,
			--CASE WHEN (( s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('USL') AND s.TransactionICP =0.63)) OR 
			--				 (s.PolicySource IN ('DRAGON','IVOS') AND (S.L01 IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
			--				  'USP'  ELSE ISNULL(S.L01,'') END AS GD9
			'' AS GD9
			,GD1
		    
				   FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging s  
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = 100204 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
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
				AND s.PolicySource =@SrcSystem 
				--AND s.LegalEntity IN ('CIC','CSIC','GAIC','PRIC','DNA') -- DNA + CATA and GAIC which are assumed under DNA
				And s.CEDED_ALAE_AMT <> 0
				and  S.L01 not in ('AHK','BDA')
				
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
	  
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH



