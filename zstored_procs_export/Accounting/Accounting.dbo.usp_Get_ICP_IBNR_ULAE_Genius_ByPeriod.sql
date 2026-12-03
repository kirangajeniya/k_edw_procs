-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_ULAE_Genius_ByPeriod





CREATE PROCEDURE [dbo].[usp_Get_ICP_IBNR_ULAE_Genius_ByPeriod] @Period VARCHAR(7) 
AS 
/**********************************************************************************
**     Name:    usp_Get_ICP_IBNR_ULAE_Genius_ByPeriod
**     Desc:    Loads ICP IBNR ULAE for all Genius data
**     Tables:  
**
** 		IBNR.dbo.ULAE_Monthly_SunGL_Staging
** 			Source Fact table of all ICP ULAE transactions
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
**		IBNR ULAE					Treatment ID 18 for GENIUS
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     04/12/2011    Jeff Devine          Initial Version
**     02/10/2012    Vikram Bade          Added the Query to US Entities and called the procedure in BermudaICP package.
**     02/13/2012    Vikram Bade		  Changed Journal Type to always have DWRA. Removed the logic to look for YE.
**	   02/14/2012	 Vikram Bade		  Formatted Procedure as per Template
**	   02/21/2012	 Vikram Bade		  Business Advised us to Comment the Code which generates INTERNATIONAL until issues resolved.
**	   03/27/2012	 Vikram Bade		  Enabled the Code for INTERNATIONAL as Business Confirmed it looks Good.
**	   10/03/2012	 Vikram Bade		  We added 2 new rows into Control Table for AWL for SME and source System DRAGON. 
**										  These two rows should not be pulled by GENIUS. So, applied a filter below on Control table "and c.LegalEntity != 'AWL'"
**	   05/23/2013	 Vikram Bade		  AWW Logic for T1 for International ONLY
**     03/13/2014    Darshan Patel        Added logic to populate Lloyds Data for Genius and legalentity = LSS
**     01/15/2015    David Zhou           Added logic to populate Lloyds Data for Genius and legalentity = LSL and Branchcode =LLYSING
**     03/05/2015	 Darshan Patel	      Added Genius DSI for LAU Trade Credit
**     09/28/2015    David Zhou           Add AAO Logic in Genius International part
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

	 declare @ex_sgd varchar(255)
	 Select  @ex_sgd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='SGD' and REPLACE(JoinMonth, '/', '0' )= @Period
    
BEGIN TRY
	
	BEGIN TRANSACTION
	
		/**********************************************************************************
		* -- Genius Intl Companies --
		***********************************************************************************/	
		/*
		* Step 1 - Calculate ICP IBNR ULAE for International GENIUS Legal Entities (No Lloyds Data for LSS) subject to ICP
		*/
		
		SELECT 
			c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
			Convert(Varchar(7),s.Period) Period,       
			c.AccountCode,
			z.SourceSystem AS TransactionReference,
			CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			Case WHEN m.SunGLLegalEntityCode = 'ASG' 
			          Then ROUND(SUM(s.ULAE_AMT_ICP_VERSION/@ex_sgd) * c.Multiplier,3)
			     Else   ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) 
			End AS Amount,
			CASE WHEN SUM(s.ULAE_AMT_ICP_VERSION) > 0 
				THEN c.CreditDebit 
				ELSE c.ContraCreditDebit 
			END as CreditDebit,
			'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
			CASE WHEN m.SunGLLegalEntityCode ='ASG' Then NULL Else '1.0' END AS ConversionRate,   -- INBR Is always in USD, hard code
			
			ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) AS OtherAmount,
			z.JournalType AS JournalType,
			z.JournalSource,
			RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP ULAE MO' AS [Description],
			Convert(Varchar(15),m.SunGLLegalEntityCode) AS LegalEntity,
			'' AS ANAL_T0, -- Leave blank per spec
			--'' AS ANAL_T1, -- Leave blank per spec
			CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
				end as ANAL_T1,			
			Convert(Varchar(15),s.ANAL_T2) ANAL_T2, -- Line of Business
			'' AS ANAL_T3, '' AS ANAL_T4, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
			'' AS ANAL_T7, 
			CASE WHEN m.SunGLLegalEntityCode NOT IN ('ALB' , 'ASP','ASG') THEN ''
			     WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG')  AND OnShoreFlag = 'SIF' THEN 'SGTF'
				 WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG')  AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				 WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			END AS ANAL_T8, 
			'' AS ANAL_T9,  -- Leave blank per spec
			0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
			NULL AS DueDate,
			z.SourceSystem		
		FROM 
			IBNR.dbo.ULAE_Monthly_SunGL_Staging s -- Primary source of IBNR Gross data, Monthly
		INNER JOIN
			DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
				ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
				AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
		INNER JOIN
			admin.AccountingTreatmentControl c -- Account Codes
				ON c.AccountingTreatmentID = 18 -- Hard coding to ICP Treatments for IBNR ULAE. Can't use self-ref table as thi isn't using SubLedger
				and c.LegalEntity != 'AWL'
		INNER JOIN
			admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
				ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				AND UPPER(z.SourceSystem) = UPPER(s.PolicySource)
				AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
		WHERE
			s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
			AND s.LegalEntity NOT IN ('AWAS','NUIC','AWAU','AWRE','AWLL','DSI') -- Do not process, US Genius Companies or Hong Kong (AWAS)
			AND UPPER(s.PolicySource) = 'GENIUS' -- Limit to only Genius	
		GROUP BY
			c.AccountingTreatmentID,s.Period,c.AccountCode,c.CreditDebit,c.ContraCreditDebit,
			z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
			s.LegalEntity,m.SunGLLegalEntityCode,s.ANAL_T2,z.SourceSystem,s.ANAL_T1,
			CASE WHEN m.SunGLLegalEntityCode NOT IN ('ALB' , 'ASP','ASG') THEN ''
			     WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG')  AND OnShoreFlag = 'SIF' THEN 'SGTF'
				 WHEN m.SunGLLegalEntityCode IN ('ALB' , 'ASP','ASG')  AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				 WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			END 
		HAVING 
			SUM(s.ULAE_AMT_ICP_VERSION) <> 0
		UNION
		
		/*
		* Step 2 - Calculate ICP IBNR ULAE for International GENIUS Legal Entities (Lloyds Data for LSS) subject to ICP
		*/
		
		SELECT 
			c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
			Convert(Varchar(7),s.Period) Period,       
			c.AccountCode,
			'GEN' AS TransactionReference,
			CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) AS Amount,
			CASE WHEN SUM(s.ULAE_AMT_ICP_VERSION) > 0 
				THEN c.CreditDebit 
				ELSE c.ContraCreditDebit 
			END as CreditDebit,
			'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
			'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
			ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) AS OtherAmount,
			z.JournalType AS JournalType,
			z.JournalSource,
			RIGHT(@Period,2) + '.' + RIGHT(LEFT(@Period,4),2) + ' ICP ULAE MO' AS [Description],
			Convert(Varchar(15),m.SunGLLegalEntityCode) AS LegalEntity,
			cast(PolicyYear as varchar(15)) as ANAL_T0,
			CASE
						When s.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When s.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							s.ANAL_T1
						When len(rtrim(s.ANAL_T1)) = 3 AND SUBSTRING(s.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							s.ANAL_T1
						When s.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
				end as ANAL_T1,			
			Convert(Varchar(15),s.ANAL_T2) ANAL_T2, -- Line of Business
			'' AS ANAL_T3, '' AS ANAL_T4, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec

			case when m.SunGLLegalEntityCode = 'LSL' then m.Branchcode
				Else cast('' as varchar(15))
				End as ANAL_T7,	  --Branch

			CASE WHEN m.SunGLLegalEntityCode NOT IN ('LSS' , 'ASP') THEN ''
			     WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				 WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 WHEN OnShoreFlag = 'Uncoded' THEN ''  
				 ELSE COALESCE(OnShoreFlag,'')
			END AS ANAL_T8,   
			cast(PropCasFlag as varchar(15)) as ANAL_T9,
			0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
			NULL AS DueDate,
			z.SourceSystem		
		FROM IBNR.dbo.ULAE_Monthly_SunGL_Staging s -- Primary source of IBNR Gross data, Monthly
		INNER JOIN
			DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
				ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
				AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
		INNER JOIN
			admin.AccountingTreatmentControl c -- Account Codes
				ON c.AccountingTreatmentID = 18 -- Hard coding to ICP Treatments for IBNR ULAE. Can't use self-ref table as thi isn't using SubLedger
				and c.LegalEntity != 'AWL'
		INNER JOIN
			admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
				ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				AND UPPER(z.SourceSystem) = UPPER(s.PolicySource)
				AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
		WHERE
			s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
			AND s.LegalEntity IN ('AWLL') -- Do not process, US Genius Companies or Hong Kong (AWAS)
			AND UPPER(s.PolicySource) = 'GENIUS' -- Limit to only Genius
			--AND s.AssumedDirectFlag = 'D'	
		GROUP BY
			c.AccountingTreatmentID,s.Period,c.AccountCode,c.CreditDebit,c.ContraCreditDebit,
			z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
			s.LegalEntity,m.SunGLLegalEntityCode,s.ANAL_T2,z.SourceSystem,s.ANAL_T1,cast(PolicyYear as varchar(15)),
			cast(ANAL_T7 as varchar(15)) ,
			CASE WHEN m.SunGLLegalEntityCode NOT IN ('LSS' , 'ASP') THEN ''
			     WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				 WHEN m.SunGLLegalEntityCode IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 WHEN OnShoreFlag = 'Uncoded' THEN ''  
				 ELSE COALESCE(OnShoreFlag,'')
			END,
			m.BranchCode,
			cast(PropCasFlag as varchar(15)) 
		HAVING 
			SUM(s.ULAE_AMT_ICP_VERSION) <> 0
		UNION
	
		
		/**********************************************************************************
		* -- Genius US Companies --
		***********************************************************************************/		
		SELECT 
			c.AccountingTreatmentID, -- This is the ICP AccountTreatmentID, not the source
			Convert(Varchar(7),s.Period) Period,     
			c.AccountCode,
			z.SourceSystem AS TransactionReference,
			CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) AS Amount,
			CASE WHEN SUM(s.ULAE_AMT_ICP_VERSION) > 0 
				THEN c.CreditDebit 
				ELSE c.ContraCreditDebit 
			END as CreditDebit,
			'USD' AS ConversionCode, -- IBNR Is alwasy in USD, hard code
			'1.0' AS ConversionRate,   -- INBR Is always in USD, hard code
			ROUND(SUM(s.ULAE_AMT_ICP_VERSION) * c.Multiplier,3) AS OtherAmount,
			z.JournalType AS JournalType,
			z.JournalSource,
			RIGHT(@PERIOD,2) + '.' + RIGHT(LEFT(@PERIOD,4),2) + ' ICP ULAE MO' AS [Description],
			Convert(Varchar(15),m.SunGLLegalEntityCode) AS LegalEntity,
			'' AS ANAL_T0, -- Leave blank per spec
			s.ANAL_T1 AS ANAL_T1, -- Leave blank per spec
			Convert(Varchar(15),s.ANAL_T2) as ANAL_T2, -- Line of Business
			'' AS ANAL_T3, '' AS ANAL_T4, '' AS ANAL_T5, '' AS ANAL_T6, -- Leave blank per spec
			Convert(Varchar(15),s.ANAL_T7) 				as ANAL_T7
			, '' AS ANAL_T8, '' AS ANAL_T9,  -- Leave blank per spec
			0 AS SubjectToPooling, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICP, -- Because this is ICP, we hard code to 0, can't ever be subject to
			0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
			NULL AS DueDate,
			z.SourceSystem		
		FROM 
			IBNR.dbo.ULAE_Monthly_SunGL_Staging s -- Primary source of IBNR Gross data, Monthly
		INNER JOIN
			DM_DataStandard.Genius.LegalEntityMapSunGL m -- Maps Genius Legal Entities to SunGL Legal Entities
				ON s.LegalEntity = m.LegalEntityCode -- Based on Legal Entity
				AND s.ANAL_T7 = m.BranchCode  -- And Branch Code
		INNER JOIN
			admin.AccountingTreatmentControl c -- Account Codes
				ON c.AccountingTreatmentID = 18 -- Hard coding to ICP Treatments for IBNR ULAE. Can't use self-ref table as thi isn't using SubLedger
					and c.LegalEntity != 'AWL'
		INNER JOIN
			admin.AccountingTreatmentCustomizations z -- Journal Entry Customizations
				ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
				AND UPPER(z.SourceSystem) = UPPER(s.PolicySource)
				AND m.SunGLLegalEntityCode = z.LegalEntity -- Match on the source transactions Legal Entity
		WHERE
			s.Period = @PERIOD -- Accrual treatment, but source is already ITD (from SubLedger)
			AND UPPER(s.PolicySource) = 'GENIUS' -- Limit to only Genius	
			AND s.LegalEntity IN ('NUIC','AWAU','AWRE','DSI')
		GROUP BY
			c.AccountingTreatmentID,s.Period,c.AccountCode,c.CreditDebit,c.ContraCreditDebit,
			z.JournalType,z.JournalSource, z.JournalTypeYE, c.Multiplier,
			s.LegalEntity,m.SunGLLegalEntityCode,s.ANAL_T2,z.SourceSystem,s.ANAL_T7,s.ANAL_T1
		HAVING 
			SUM(s.ULAE_AMT_ICP_VERSION) <> 0

		/*Gather info for etl_controller*/
			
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




