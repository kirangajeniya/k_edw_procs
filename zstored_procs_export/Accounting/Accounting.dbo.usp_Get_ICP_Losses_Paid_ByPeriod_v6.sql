-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_Losses_Paid_ByPeriod_v6


CREATE  PROCEDURE   [dbo].[usp_Get_ICP_Losses_Paid_ByPeriod_v6] @Period VARCHAR(7) ,@SrcSystem VARCHAR(25) AS 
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

	--DECLARE @Period VARCHAR(7) ='2014012'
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
		

 

		----AT 199  ICP CEDED LOSSES PAID
		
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
				Z.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN Z.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE Z.ACCOUNTCODE  END AS ACCOUNTCODE,
				Z.TRANSACTIONREFERENCE,    
				S.TRANSACTIONDATE,				
				ROUND(((S.AMOUNT *-1) * Z.MULTIPLIER) * ICPPERCENTAGE, 3) AS AMOUNT,				
				CASE WHEN S.AMOUNT *-1 > 0 THEN Z.CREDITDEBIT ELSE Z.CONTRACREDITDEBIT END
				 AS DEBITCREDIT,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,		
	          	ROUND(((S.AMOUNT *-1) * Z.MULTIPLIER) * ICPPERCENTAGE, 3)  as OTHERAMOUNT,				   
				Z.JOURNALTYPE,    
				z.JournalSource,
				z.[Description] +' - ' + z.SourceSystem AS Description , 
					case  when z.C_LEgalEntity='' then  CASE WHEN 
								S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity  END 
									else z.C_LEgalEntity  end AS LegalEntity,				 	    	
			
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
			 case  when z.C_LEgalEntity='' then isnull(s.L_06,'')
					else 'BBDA' end AS L_06,
			isnull(L_07,'') L_07,
			isnull(L_08,'') L_08,
			isnull(L_09,'') L_09,
			isnull(L_10,'') L_10,
			CASE WHEN s.SourceSystem ='DRAGON' then 'IVOS' else   s.SourceSystem end as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9,GD8
			  
 
			FROM 
				dbo.SubLedger_v6 s
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
			INNER JOIN
				(
				SELECT c.AccountingTreatmentID,c.AccountCode,c.Multiplier,c.CreditDebit,c.ContraCreditDebit,
					z.JournalType,z.JournalSource,z.SourceSystem,z.LEgalEntity,c.LEgalEntity as C_LEgalEntity,z.TransactionReference,z.Description
				 FROM
					admin.AccountingTreatmentControl_v6 c
				INNER JOIN
					admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
						ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
						--and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
				WHERE 
					c.AccountingTreatmentID in (100199) -- Hard coding to the ICP Treatments for Commission
				) z -- Journal Entry Customizations
					
					on  s.LegalEntity = z.LegalEntity -- Match on the source transactions Legal Entity
					 AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE
				s.Period =  @Period -- Sent in from Package, Period YYYY0MM
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				--AND s.JournalSource IN ('CELOS') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND s.JournalSource IN ('PROLO') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND LEFT(s.AccountCode,1) = '5' -- Limit source to one side of the transation
			AND S.ICPPercentage IS NOT NULL --and (SubjectToICP <>1 and ICPPercentage<>0)  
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
			
			
UNION
		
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc, GD9 , GD8
		FROM (				
		/*
		* Step 1 - Calculate ICP Direct Paid Losses for DSI and DNA
		*/	
 			
				SELECT 
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN C.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE C.ACCOUNTCODE  END AS ACCOUNTCODE,
				Z.TRANSACTIONREFERENCE,    
				S.TRANSACTIONDATE,				
				ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3) AS AMOUNT,				
				CASE WHEN S.AMOUNT *-1 > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				 AS DEBITCREDIT,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,		
	          	ROUND(((S.AMOUNT *-1) * C.MULTIPLIER) * ICPPERCENTAGE, 3)  as OTHERAMOUNT,				   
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
			CASE WHEN s.SourceSystem ='DRAGON' then 'IVOS' else   s.SourceSystem end as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('USL') AND s.ICPPercentage =0.63)) OR 
							 (S.SOURCESYSTEM IN ('DRAGON','IVOS') AND (S.L_01 IN ('DCI','DCS','DPR') AND s.ICPPercentage =0.70))) THEN 
							  'USP'  ELSE ISNULL(S.L_01,'') END AS GD9	,GD8		  
 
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
					 AND CASE WHEN s.SourceSystem ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem
					
			
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE
				s.Period = @Period -- Sent in from Package, Period YYYY0MM
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END) =@SrcSystem  
				--AND s.JournalSource IN ('CELOS') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND s.JournalSource IN ('PROLA') -- Limit to Ceded Losses to calc Paid Losses ICP
				AND LEFT(s.AccountCode,1) = '5' -- Limit source to one side of the transation
		      	AND S.ICPPercentage IS NOT NULL-- and (SubjectToICP <>1 and ICPPercentage<>0)  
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
			SUM(Amount) <> 0;					
		--	
		-- AT16 
		--
		
	 
		WITH EDW_CTE
AS 
(
SELECT '100016' AS  AccountingTreatmentID,
       Period,  
       PolicySource COLLATE DATABASE_DEFAULT AS  PolicySource ,
	    CONVERT(varchar(4),YEAR(GETDATE()))
						+ RIGHT('00' + CONVERT(varchar(2),MONTH(GETDATE())),2) 
						+ RIGHT('00' + CONVERT(varchar(2),DAY(GETDATE())),2) as TransactionDate,
       T2,
       MBU AS LegalEntity,
       L01 AS L_01 ,
       L02 AS L_02 ,
       L03 AS L_03 ,
       l04 AS L_04 ,
       l05 AS L_05 ,
       l06 AS L_06 ,
       l07 AS L_07 ,
       l08 AS L_08 ,
       l09 AS L_09 ,
       l10 AS L_10 ,
       GD1  COLLATE SQL_Latin1_General_CP1_CI_AS  AS SourceSystem ,
	    GD8,
       AccidentYear,
       TransactionICP,
		SUM(ClaimPaid_USD) AS [Gross Loss & ALAE Paid USD],
		CASE  WHEN gd1 ='Openbox' THEN
        SUM(LAE_USD ) ELSE
		SUM(LAE_USD * -1 ) END AS [Gross LAE Paid USD],
		CASE  WHEN gd1 ='Openbox' THEN
		SUM(LAE_USD * TransactionICP ) ELSE
		SUM(LAE_USD * TransactionICP * -1) END AS  Amount_002,
		CASE  WHEN gd1 ='Openbox' THEN
		SUM(ISNULL(ClaimPaid_USD,0)+ (ISNULL(LAE_USD,0) * -1 )) ELSE
		SUM(ISNULL(ClaimPaid_USD,0)+ISNULL(LAE_USD,0) ) END AS [Gross Loss Paid USD (CALC)],
		CASE  WHEN gd1 ='Openbox' THEN
		(SUM(ISNULL(ClaimPaid_USD,0)+(ISNULL(LAE_USD,0) * -1 ))) *  TransactionICP ELSE
		(SUM(ISNULL(ClaimPaid_USD,0)+ISNULL(LAE_USD,0) )) *  TransactionICP  END  AS Amount_001 


          
FROM 
(
       SELECT 
              REPLACE(MT.MONTH_CODE,'M','0') AS Period,  				  
              RSC.MBU, 
              RSC.L01,
              RSC.L02,
              RSC.L03,
              RSC.l04,
              RSC.l05,
              RSC.l06,
              RSC.l07,
              RSC.l08,
              RSC.l09,
             RSC.l10,
             CASE  WHEN RSC.GD1 ='iVOS' THEN 'DRAGON' ELSE RSC.GD1 END  AS GD1, GD8,
              ATTPOL.POLICY_SOURCE AS PolicySource,
              CASE 
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='ENER' THEN 'ENER'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='RET' THEN 'RET'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='TRSM' THEN 'TRSM'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='FGP' THEN 'FGP'
                     WHEN PLCY_PROD_DEPT_CD='P1' AND PLCY_LOB_CD='FPRP' THEN 'FPRP'
                     WHEN PLCY_PROD_DEPT_CD='P1' THEN 'GEN'
                     ELSE 
                           PLCY_PROD_DEPT_CD
                     END AS        T2,
              YEAR(DT_LOSS_FROM) AS AccidentYear,
              SUM(CLM_PD_USD) AS ClaimPaid_USD,
              SUM(CLM_ALAE_PD_USD) AS ClaimAlaePaid_USD,
              SUM(CLM_PD_ORIG) AS ClaimPaid_OrigCur,
              SUM(CLM_ALAE_PD_ORIG) AS ClaimAlaePaid_OrigCur ,
              --SUM(CASE WHEN CLAIM_SOURCE='OPENBOX' THEN  CLM_RES_ORIG / CLAIMTRANSACTIONFXRATE ELSE  CLM_RES_ORIG * CLAIMTRANSACTIONFXRATE END ) AS OSLR_USD,                          -- OC Calc
              --SUM(CLM_RES_ORIG) AS OSLR_OrigCur,
              CAST(0 AS DECIMAL(20,4)) AS LAE_USD,
              CAST(0 AS DECIMAL(20,4)) AS LAE_OC,
			  TRANSACTIONICP 
           
       FROM 
              EDW_PREPROD.whsusr.rs_direct_Claim RSC INNER JOIN
              EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY OC ON RSC.ORIG_ORIG_CURR_OID=OC.BE_ID AND oc.END_DATE='9999-12-31' INNER JOIN
              EDW_PREPROD.dbo.MAP_TIME MT ON RSC.REPORTING_DAY__OID=MT.BE_ID INNER JOIN
              EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSC.CLM_SECT_OID=CLM.BE_ID INNER JOIN
              EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
              EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2 ON RSC.CLAIM_MVMT_TYPE_2_OID=ACT2.be_ID AND ACT2.END_DATE='9999-12-31' INNER JOIN
              EDW_PREPROD.dbo.ATT_PLCY_EDW attPOL ON POL.MSTR_PLCY_CD=attPOL.MSTR_PLCY_CD
       WHERE

	         MT.MONTH_CODE = STUFF(@Period,5,1,'M') 
			 --AND ACT2.CLM_MVMT_TYP2_CD IN ('IND','SUB','EXP')
           --REPLACE(MT.MONTH_CODE,'M','0')  =@Period 
		   AND  TransactionICP  <> 0.00000    

       GROUP BY 
              REPLACE(MT.MONTH_CODE,'M','0'), 			
			  attPOL.POLICY_SOURCE,
              RSC.MBU, 
              RSC.L01,
              RSC.L02,
              RSC.L03,
              RSC.l04,
              RSC.l05,
              RSC.l06,
              RSC.l07,
              RSC.l08,
              RSC.l09,
             RSC.l10,
              RSC.GD1, GD8,
              CASE 
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='ENER' THEN 'ENER'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='RET' THEN 'RET'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='TRSM' THEN 'TRSM'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='FGP' THEN 'FGP'
                     WHEN PLCY_PROD_DEPT_CD='P1' AND PLCY_LOB_CD='FPRP' THEN 'FPRP'
                     WHEN PLCY_PROD_DEPT_CD='P1' THEN 'GEN'
                     ELSE 
                           PLCY_PROD_DEPT_CD
              END,
              YEAR(DT_LOSS_FROM),
              TRANSACTIONICP,
              RPTCURR1_CD,
              RPTCURR2_CD,
              OC.ORIG_CURR_CD,
              RPTCURR1,
              RPTCURR2
UNION 
       SELECT 
              REPLACE(MT.MONTH_CODE,'M','0') AS Period,  			
			  RSU.MBU, 
              RSU.L01,
              RSU.L02,
              RSU.L03,
              RSU.l04,
              RSU.l05,
              RSU.l06,
              RSU.l07,
              RSU.l08,
              RSU.l09,
           RSU.l10,
              CASE  WHEN RSU.GD1 ='iVOS' THEN 'DRAGON' ELSE RSU.GD1 END  AS GD1, GD8,
              ATPOL.POLICY_SOURCE AS PolicySource,
              CASE 
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='ENER' THEN 'ENER'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='RET' THEN 'RET'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='TRSM' THEN 'TRSM'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='FGP' THEN 'FGP'
                     WHEN PLCY_PROD_DEPT_CD='P1' AND PLCY_LOB_CD='FPRP' THEN 'FPRP'
                     WHEN PLCY_PROD_DEPT_CD='P1' THEN 'GEN'
                     ELSE 
                           PLCY_PROD_DEPT_CD
                     END AS        T2,
              YEAR(DT_LOSS_FROM) AS AccidentYear,
              CAST(0 AS DECIMAL (20,4)) AS ClaimPaid_USD,
              CAST(0 AS DECIMAL (20,4)) AS ClaimAlaePaid_USD,
              CAST(0 AS DECIMAL (20,4))  AS ClaimPaid_OrigCur,
              CAST(0 AS DECIMAL (20,4))  AS ClaimAlaePaid_OrigCur,
              --CAST(0 AS DECIMAL (20,4))  AS OSLR_USD,
              --CAST(0 AS DECIMAL (20,4))  AS OSLR_OrigCur,
              SUM(LAE_USD) AS LAE_USD,
              SUM(LAE) AS LAE_OC ,
			  TransactionICP
    
       FROM 
              EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSU INNER JOIN
              EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY OC ON RSU.ORIG_ORIG_CURR_OID=OC.BE_ID AND oc.END_DATE='9999-12-31' INNER JOIN
              EDW_PREPROD.dbo.MAP_TIME MT ON RSU.ACCOUNTING_PERIOD_MONTH__=MT.BE_ID INNER JOIN
              EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
              EDW_PREPROD.dbo.ATT_PLCY_EDW ATPOL ON POL.MSTR_PLCY_CD=ATPOL.MSTR_PLCY_CD INNER JOIN
              EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSU.CLM_SECT_OID=CLM.BE_ID
       WHERE
              --REPLACE(MT.MONTH_CODE,'M','0')  =@Period 
			  MT.MONTH_CODE = STUFF(@Period,5,1,'M')
			  AND  TransactionICP  <> 0.00000   
       GROUP BY 
              REPLACE(MT.MONTH_CODE,'M','0'),			
              RSU.MBU, 
              RSU.L01,
              RSU.L02,
              RSU.L03,
              RSU.l04,
              RSU.l05,
              RSU.l06,
              RSU.l07,
              RSU.l08,
              RSU.l09,
           RSU.l10,
              RSU.GD1, GD8,
              ATPOL.POLICY_SOURCE,
              CASE 
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='ENER' THEN 'ENER'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='RET' THEN 'RET'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='TRSM' THEN 'TRSM'
                     WHEN PLCY_PROD_DEPT_CD ='P1' AND PLCY_LOB_CD='FGP' THEN 'FGP'
                     WHEN PLCY_PROD_DEPT_CD='P1' AND PLCY_LOB_CD='FPRP' THEN 'FPRP'
                     WHEN PLCY_PROD_DEPT_CD='P1' THEN 'GEN'
                     ELSE 
                           PLCY_PROD_DEPT_CD
                     END ,
                     YEAR(DT_LOSS_FROM) ,
                     TransactionICP 
           
       HAVING 
              SUM(LAE_USD) <>0
) T1_UNION
GROUP BY 
       Period,  	    
       PolicySource,
       T2,
       MBU,
       L01,
       L02,
       L03,
       l04,
       l05,
       l06,
       l07,
       l08,
       l09,
    l10,
       GD1, GD8,
       AccidentYear,
       TransactionICP

	 

 UNION all
        
	 	SELECT  '100016' AS  AccountingTreatmentID,Period ,
       GD1 AS   PolicySource , 
	   CONVERT(varchar(4),YEAR(GETDATE()))
				+ RIGHT('00' + CONVERT(varchar(2),MONTH(GETDATE())),2) 
				+ RIGHT('00' + CONVERT(varchar(2),DAY(GETDATE())),2) as TransactionDate,
				'T2'  AS 'T2',
       MBU AS LegalEntity,
				L01 AS L_01,
				L02 AS L_02,
				L03 AS L_03,
				L04 AS L_04,
				L05 AS L_05,
				L06 AS L_06 ,
				L07 AS L_07,
				L08 AS L_08,
				L09 AS L_09,
				L10 AS L_10,       
				CASE WHEN GD1 ='TIRS ADJ'  THEN 'TIRS'
				ELSE GD1 END AS SourceSystem , GD8,       
				CAST(reg_date AS DATETIME),
				lossicp AS TransactionICP,  
				CAST(0 AS DECIMAL (20,4)) AS [Gross Loss & ALAE Paid USD],  
				CAST(0 AS DECIMAL (20,4)) AS [Gross LAE Paid USD], 
				CAST(0 AS DECIMAL (20,4)) AS  Amount_002,
			    CAST(0 AS DECIMAL (20,4)) AS  [Gross Loss Paid USD (CALC)],   
				[PAID_USD] *  lossicp  AS Amount_001 
       
     
FROM [EDW_PREPROD].[dbo].[V_AT_TIRS_Loss_Paid]

 WHERE Period =  @period AND [PAID_USD] *  lossicp  <>0

 UNION ALL 

 SELECT '100016' AS  AccountingTreatmentID,Period ,
       GD1 AS   PolicySource , 
	   CONVERT(varchar(4),YEAR(GETDATE()))
				+ RIGHT('00' + CONVERT(varchar(2),MONTH(GETDATE())),2) 
				+ RIGHT('00' + CONVERT(varchar(2),DAY(GETDATE())),2) as TransactionDate,
				'T2'  AS 'T2',
       MBU AS LegalEntity,
				L01 AS L_01,
				L02 AS L_02,
				L03 AS L_03,
				L04 AS L_04,
				L05 AS L_05,
				L06 AS L_06 ,
				L07 AS L_07,
				L08 AS L_08,
				L09 AS L_09,
				L10 AS L_10,       
				CASE WHEN GD1 ='TIRS ADJ'  THEN 'TIRS'
				ELSE GD1 END AS SourceSystem ,   GD8,        
				CAST(reg_date AS DATETIME) AS reg_date,
				lossicp AS TransactionICP,  
				CAST(0 AS DECIMAL (20,4)) AS [Gross Loss & ALAE Paid USD],  
				CAST(0 AS DECIMAL (20,4)) AS [Gross LAE Paid USD],
				LAE_USD *  lossicp  AS Amount_002 ,				
			    CAST(0 AS DECIMAL (20,4)) AS   [Gross Loss Paid USD (CALC)],   
				CAST(0 AS DECIMAL (20,4)) AS  Amount_001 
       
     
FROM [EDW_PREPROD].[dbo].[V_AT_TIRS_LAE]

 WHERE Period =@period   AND  LAE_USD *  lossicp  <>0
 
 ) 


 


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
		   GD8, GD9)
		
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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,  GD8,GD9 
		FROM (				
		/*
		* Step 1 - Calculate ICP Direct Paid Losses for DSI and DNA
		*/	
 			
				SELECT  
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN C.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE  COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE C.ACCOUNTCODE  END AS ACCOUNTCODE,
				Z.TRANSACTIONREFERENCE,    
				S.TRANSACTIONDATE,	
			
				ROUND(((s.Amount_001 ) * C.MULTIPLIER), 3) AS AMOUNT,			
				
				CASE WHEN s.Amount_001 > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT END
				 AS DEBITCREDIT,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,		         
				ROUND(((s.Amount_001 ) * C.MULTIPLIER), 3)   as OTHERAMOUNT,				   
				Z.JOURNALTYPE,    
				z.JournalSource,
				z.[Description] +' - ' + z.SourceSystem AS Description , 
					case  when c.LegalEntity='' then  CASE WHEN 
								S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				                'USC' ELSE 
								S.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS  END 
									else c.LegalEntity end AS LegalEntity,
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem,
              CASE  WHEN C.LEGALENTITY ='' THEN 
             			    CASE WHEN (( S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DRAGON','IVOS') AND (S.L_01  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('USL') AND s.TransactionICP   =0.63)) OR 
             				 (S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DRAGON','IVOS') AND (S.L_01  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DCI','DCS','DPR') AND s.TransactionICP  =0.70))) THEN 
             				  'USP'  ELSE ISNULL(S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS ,'')
             					END ELSE C.LEGALENTITY END  COLLATE SQL_Latin1_General_CP1_CI_AS AS L_01 ,	

			 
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
			CASE WHEN s.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS  ='DRAGON' then 'IVOS' else   s.SourceSystem  COLLATE SQL_Latin1_General_CP1_CI_AS END as GeneralDesc,
			CASE WHEN (( S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS   IN ('DRAGON','IVOS') AND (S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('USL') AND s.TransactionICP =0.63)) OR 
		    (S.SOURCESYSTEM  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DRAGON','IVOS') AND (S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
		   'USP'  ELSE ISNULL(S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  ,'') END AS GD9, GD8
			  
			FROM 
				 EDW_CTE s
				 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
					 
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.AccountingTreatmentID  -- Match based on the ICP treatment assocated with the Source Treatment
					and  right(c.AccountCode,1) <>'2'
					 
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					--and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
					AND   z.LegalEntity = s.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
					 AND CASE WHEN s.SourceSystem   COLLATE SQL_Latin1_General_CP1_CI_AS ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS
					AND t.AccountingTreatmentID = 100016
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
        
        
			WHERE
				s.Period =  @Period -- Sent in from Package, Period YYYY0MM
				
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END)=@SrcSystem
				--AND s.JournalSource = 'LOSSP' -- Limit to Direct and Ceded Losses to calc Losses ICP
				--AND s.AccountCode in ('50101','50201') -- Limit SubLedger source to one side of the C/D transaction, using whole account code due accounting treatment control for ID 5 having two 7xxxx entries
				--AND c.AccountingTreatmentControlID IN (74,79) -- The developer created four entries in control, should have used a seperate ATID. Have to hard code
			   --  AND S.ICPPercentage IS NOT NULL-- and (SubjectToICP <>1 and ICPPercentage<>0)  
			     AND S.L_01 not in ('AHK','BDA')
				 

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
					GeneralDesc,  GD8,GD9 
		HAVING 
			SUM(Amount) <> 0			
		
	UNION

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
			SubjectToPooling, SubjectToICP, SubjectToICPAssumption,	DueDate,SourceSystem,GeneralDesc,  GD8,GD9 
		FROM (				
		/*
		* Step 1 - Calculate ICP Direct Paid Losses for DSI and DNA
		*/	
 			
				SELECT  
				c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
				s.Period,     
				CASE  WHEN C.ACCOUNTCODE ='290XX' THEN ICP.ACCOUNTCODE  COLLATE SQL_Latin1_General_CP1_CI_AS
				ELSE C.ACCOUNTCODE  END AS ACCOUNTCODE,
				'LAE Paid'  as TRANSACTIONREFERENCE,    
				S.TRANSACTIONDATE,					 
				ROUND(((s.Amount_002 ) * C.MULTIPLIER), 3)    AS AMOUNT,				  
                CASE WHEN s.Amount_002 > 0 THEN C.CREDITDEBIT ELSE C.CONTRACREDITDEBIT   END
				AS DEBITCREDIT,	
				1 AS CONVERSIONRATE,    
				'USD' AS CONVERSIONCODE,				
				ROUND(((s.Amount_002) * C.MULTIPLIER), 3)  AS    OTHERAMOUNT,				   
				Z.JOURNALTYPE,    
				'ICPLA' as JournalSource,
				'ICP GROSS LAE PAID' +' - ' + z.SourceSystem AS Description , 
				case  when c.LegalEntity='' then  CASE WHEN 
				S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70 THEN
				'USC' ELSE 
				S.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS  END 
				else c.LegalEntity end AS LegalEntity,
				0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
				0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
				NULL AS DueDate,
				z.SourceSystem,
				CASE  WHEN C.LEGALENTITY ='' THEN 
				CASE WHEN (( S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DRAGON','IVOS') AND (S.L_01  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('USL') AND s.TransactionICP   =0.63)) OR 
				(S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS IN ('DRAGON','IVOS') AND (S.L_01  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DCI','DCS','DPR') AND s.TransactionICP  =0.70))) THEN 
				'USP'  ELSE ISNULL(S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS ,'')
				END ELSE C.LEGALENTITY END  COLLATE SQL_Latin1_General_CP1_CI_AS AS L_01 ,	

			 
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
			CASE WHEN s.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS  ='DRAGON' then 'IVOS' else   s.SourceSystem  COLLATE SQL_Latin1_General_CP1_CI_AS END as GeneralDesc, GD8,
			CASE WHEN (( S.SOURCESYSTEM COLLATE SQL_Latin1_General_CP1_CI_AS   IN ('DRAGON','IVOS') AND (S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('USL') AND s.TransactionICP =0.63)) OR 
		    (S.SOURCESYSTEM  COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DRAGON','IVOS') AND (S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  IN ('DCI','DCS','DPR') AND s.TransactionICP =0.70))) THEN 
		   'USP'  ELSE ISNULL(S.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS  ,'') END AS GD9
			  
			FROM 
				 EDW_CTE s
				 
			INNER JOIN
				admin.AccountingTreatment_v6 t -- Get base treatment to match so Prem = Prem, Ceded Prem = Ceded Prem
					ON s.AccountingTreatmentID = t.AccountingTreatmentID --  Match on ID of SubLedger
					 
			INNER JOIN
				admin.AccountingTreatmentControl_v6 c -- Account Codes
					ON c.AccountingTreatmentID = t.AccountingTreatmentID  -- Match based on the ICP treatment assocated with the Source Treatment
					and  right(c.AccountCode,1) <>'1'
					 
			INNER JOIN
				admin.AccountingTreatmentCustomizations_v6 z -- Journal Entry Customizations
					ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
					--and (case when Z.LEgalEntity ='BDA' then 'BDA' else '' end)  = C.LEgalEntity 
					AND   z.LegalEntity = s.LegalEntity COLLATE SQL_Latin1_General_CP1_CI_AS
					AND CASE WHEN s.SourceSystem   COLLATE SQL_Latin1_General_CP1_CI_AS ='IVOS' then 'DRAGON' else   s.SourceSystem end =z.SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS
					AND t.AccountingTreatmentID = 100016

				INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP	ON s.LegalEntity  =   ICP.MBU  COLLATE SQL_Latin1_General_CP1_CI_AS
				     and  S.L_01 COLLATE DATABASE_DEFAULT =icp.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
        
        
			WHERE
				s.Period =  @Period -- Sent in from Package, Period YYYY0MM
			 
				AND (CASE WHEN s.SourceSystem ='IVOS' THEN 'DRAGON' ELSE s.SourceSystem END)=@SrcSystem
				--AND s.JournalSource = 'LOSSP' -- Limit to Direct and Ceded Losses to calc Losses ICP
				--AND s.AccountCode in ('50101','50201') -- Limit SubLedger source to one side of the C/D transaction, using whole account code due accounting treatment control for ID 5 having two 7xxxx entries
				--AND c.AccountingTreatmentControlID IN (74,79) -- The developer created four entries in control, should have used a seperate ATID. Have to hard code
			   --  AND S.ICPPercentage IS NOT NULL-- and (SubjectToICP <>1 and ICPPercentage<>0)  
			    AND S.L_01 not in ('AHK','BDA')
				 	 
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
					GeneralDesc,  GD8,GD9 
		HAVING 
			SUM(Amount) <> 0	
		SET		nocount OFF
		
	END    
END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH




