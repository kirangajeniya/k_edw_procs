-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_report_aged_debt_outwards_ageingdetails


CREATE PROCEDURE reporting.usp_report_aged_debt_outwards_ageingdetails
(
	@source_key INT
	,@insurer VARCHAR(20)
	,@accountingperiod DATETIME
)
AS
/***************************************************************************************************************************************************
	**		Name:	reporting.usp_report_aged_debt_outwards_ageingdetails
	**		Desc:	#SF-104 This report helps to get aging information for Hong Kong AWAS aged out report once in a year for audit.
	**				
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2024-02-27	SnGaikwad		    Initial version	
	**      2025-01-13  Seva Posviatenko    POD-90 Extending report for the Project Gold needs, adding two columns
    **      2025-02-10  SnGaikwad			Added logic for eBao system.	
	****************************************************************************************************************************************************/
/* 
EXEC EDW_PREPROD.reporting.usp_report_aged_debt_outwards_ageingdetails 2,'AWAS','2023-12-01'
Select * from reporting.rpt_aged_debt_outwards_ageingdetails
*/
    SET NOCOUNT ON;
	
    DECLARE
		@vs_process_name			VARCHAR(100) ,
        @vn_last_processed_event_id	BIGINT ,
        @vn_max_event_id			BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed			BIGINT ,
        @vdt_data_datetime			DATETIME ,
        @vs_user_message			VARCHAR(8000) ,
        @vn_error					INT ,
        @vn_error_severity			INT ,
        @vn_error_state				INT ,
        @vs_object_name				VARCHAR(50);

    SET @vn_error					= 0;
    SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed			= 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY		
		DECLARE @policy_source VARCHAR(50),
				@asat_period VARCHAR(10),
				@accounting_period_close_date DATETIME;

		SELECT	TOP 1 @policy_source = 
				CASE WHEN s.source_key IN (5,6,7,17) THEN 'PREMIUM'
				WHEN s.source_key IN (9,10) THEN 'FIRSTGEN'
				ELSE s.source_name END 
		FROM	insight.dbo.sources AS s 
		WHERE	s.source_key = @source_key;
		
		SELECT TOP 1 @asat_period =  ap.accounting_period_code , @accounting_period_close_date =  accounting_period_close_date
		FROM EDW_PREPROD.dbo.accounting_periods AS ap 
		WHERE ap.accounting_period_date = @accountingperiod;

		SET @accountingperiod = CAST(@accountingperiod AS DATE)
		SET @accounting_period_close_date = CAST(@accounting_period_close_date AS DATE)		
		
		BEGIN TRANSACTION;	
		
		-- =============================================
		-- Description: Underwriting 
		-- =============================================
		DROP TABLE IF Exists #underwriting

		SELECT	mpd.PLCY_NBR,
				rdu.AUDIT_NBR,
		        rdu.CEDEDPREMIUM AS CededPremium,
		        rdu.CEDEDPREMIUMUSD AS CededPremiumUSD,
		        rdu.accounting_period_date ,
		        rdu.CEDED_ACQUISITION_COST AS CededAcquisitionCost,
		        rdu.CEDED_ACQUISITION_COST_US AS CededAcquisitionCostUSD,
				rdu.CEDEDPREMIUM * rdu.RPTCURR1 AS CededPremiumRpt,
				rdu.CEDED_ACQUISITION_COST * rdu.RPTCURR1 AS CededAcquisitionCostRpt,
		        PARTICIPANT.PART_CD AS ParticipantCode,
		        PARTICIPANT.PART_NAME AS ParticipantName,
		        PAYEE.PAYEE_CD AS PayeeCode,
				PAYEE.PAYEE_NAME AS PayeeName,
				mort.Bank_Loan_Reference_Number,
				mort.MIP_Premium_Payment_Method
				--mce.CLM_MSTR_REF AS CLAIM_NO
		INTO	#underwriting
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH(NOLOCK)				ON mpr."BE_ID" = rdu."CEDED_MSTR_PLCY_OID"
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)			ON mpd."BE_ID" = rdu."DIRECT_MSTR_PLCY_OID"
				LEFT JOIN EDW_PREPROD..LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE mort ON LEFT(mpd.plcy_nbr,13) = mort.policy
				LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce WITH(NOLOCK)					ON mce."BE_ID" = rdu.CLM_SECT_OID
				LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_INSURER" "INSRD_Transaction"		ON "INSRD_Transaction"."BE_ID" = rdu."TRANSACTION_INSURER_OID" AND "INSRD_Transaction".END_DATE = '9999-12-31'
				LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_PARTICIPANT" "PARTICIPANT"			ON "PARTICIPANT"."BE_ID" = rdu."PART_OID" AND "PARTICIPANT".END_DATE = '9999-12-31'
				LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_PAYEE_EDW" "PAYEE"					ON "PAYEE"."BE_ID" = rdu."PAYEE_OID" AND "PAYEE".END_DATE = '9999-12-31'
		WHERE 	rdu.source_key = @source_key
				AND rdu.accounting_period_date BETWEEN '2001-01-01' AND @accountingperiod
				AND rdu.GROSS_RI_OID = '486618'
				AND "INSRD_Transaction"."INSRD_CD" = @insurer
				AND mpd.policy_source = @policy_source
				AND isnull(rdu.is_procede,0) = 1
				--AND RDU.TXN_PROD_DEPT_CD='mip'			

		CREATE NONCLUSTERED INDEX IX_AUDIT_NBR ON #underwriting(AUDIT_NBR) INCLUDE (PLCY_NBR);

		-- =============================================
		-- Description:	Unallocated figures
		-- =============================================
		DROP TABLE IF Exists #accounts

		SELECT	
				(rda.TOT_UNALLOCATED_ORIG) AS total_unallocated_orig,
				(rda.TOT_UNALLOCATED_USD) AS total_unallocated_usd,
				(rda.TOT_UNALLOCATED_ORIG *	(fx_usd.ExchangeRate/fx_rpt.ExchangeRate)) AS total_unallocated_rptcurr,
				CASE	WHEN	("TRANSACTION_TYPE".TXN_TYPE_CD) NOT IN ( 'CSH', 'JNL' ) THEN	(rda.TOT_UNALLOCATED_USD)
		                ELSE	0.00
		        END AS total_unallocated_total,
				"TRANSACTION_TYPE".TXN_TYPE_CD,
				ISNULL(rda.SettlementDue_DT,'1900-01-01') AS SETTLEMENT_DUE_DATE,
				ad.PERIOD_OF_TIME AS ENTRY_DATE,
				rda.AuditNumber AS AUDIT_NBR,
				rda.TRANS_REF1 AS TRANS_REF1,
				ACCOUNT_MASTER.ACCT_MSTR_CD,
				ACCOUNT_MASTER.ACCT_MSTR_NAME,
				PARTICIPANT.PART_CD,
				PARTICIPANT.PART_NAME,
				PAYEE.PAYEE_CD,
				PAYEE.PAYEE_NAME,
				POLICY_DIRECT0.ASSRD_NAME,
				POLICY_DIRECT0.BRKR_NAME,
				POLICY_DIRECT0.BRANCH_NAME,
				POLICY_DIRECT0.UW__1,
				POLICY_DIRECT0.PLCY_NBR,
				POLICY_DIRECT0.INCEPT__1 AS INCEPTION_DATE,
				POLICY_DIRECT0.EXP__1 AS [EXPIRY_DATE],
				"MAP_ORIGINAL_CURRENCY7".ORIG_CURR_CD,
				POLICY_DIRECT0.PLCY_CD,
				rda.GD1,
				rda.L02,
				rda.L03,
				rda.L10,				
				DATEDIFF( DAY, ISNULL(rda.SettlementDue_DT,'1900-01-01'), @accounting_period_close_date ) AS DaysODue,
				mort.Bank_Loan_Reference_Number,
				mort.MIP_Premium_Payment_Method
		INTO	#accounts		
		FROM   	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rda WITH(NOLOCK)
		            INNER JOIN [EDW_PREPROD].DBO.MAP_POLICY_RI "POLICY_CEDED9" WITH(NOLOCK)				ON "POLICY_CEDED9"."BE_ID" = rda.CEDED_MSTR_PLCY_OID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT  AS "POLICY_DIRECT0" WITH(NOLOCK)		ON "POLICY_DIRECT0"."BE_ID" = rda."DIRECT_MSTR_PLCY_OID"                    
		            LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_ACCT_MSTR_EDW" "ACCOUNT_MASTER"			ON "ACCOUNT_MASTER"."BE_ID" = rda.ACCT_MSTR_OID
		  			LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_INSURER" "INSRD_Transaction"                ON "INSRD_Transaction"."BE_ID" = rda.TRANSACTION_INSURER_OID
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY "MAP_ORIGINAL_CURRENCY7"		ON "MAP_ORIGINAL_CURRENCY7"."BE_ID" = rda."ORIG_ORIG_CURR_OID"
					LEFT OUTER JOIN "EDW_PREPROD"."dbo"."lookup_time_period" "MAP_TIME_ACCOUNTINGPERIOD"	ON "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID" = rda.ACCOUNTING_PERIOD_MONTH__
					LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_PARTICIPANT" "PARTICIPANT"                  ON "PARTICIPANT"."BE_ID" = rda."PART_OID"
					LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_PAYEE_EDW" "PAYEE"							ON "PAYEE"."BE_ID" = rda."PAYEE_OID"
					LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_TRANSACTION_TYPE_EDW" "TRANSACTION_TYPE"	ON "TRANSACTION_TYPE"."BE_ID" = rda.TXN_TYPE_OID
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_DAY_ AS ad										ON ad.BE_ID = rda.ENTRY_DATE_DAY__OID AND ad.END_DATE = '9999-12-31'
		
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS fx_usd						ON fx_usd.JoinMonth = MAP_TIME_ACCOUNTINGPERIOD.JoinPeriod COLLATE DATABASE_DEFAULT
																										AND fx_usd.ISOCode = MAP_ORIGINAL_CURRENCY7.ORIG_CURR_CD
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS fx_rpt						ON fx_rpt.JoinMonth = MAP_TIME_ACCOUNTINGPERIOD.JoinPeriod COLLATE DATABASE_DEFAULT
																										AND fx_rpt.ISOCode = (CASE WHEN INSRD_Transaction.INSRD_CD = 'AWSP' THEN 'SGD'
																																	    WHEN INSRD_Transaction.INSRD_CD = 'AWAS' THEN 'HKD'
																																	    WHEN INSRD_Transaction.INSRD_CD = 'AWLB' THEN 'USD' 
																																		WHEN INSRD_Transaction.INSRD_CD = 'AWOZ' THEN 'AUD' END)

					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE mort ON LEFT("POLICY_DIRECT0".plcy_nbr,13) = mort.policy
		WHERE 		rda.source_key = @source_key
					AND "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" <> 'Profit and Loss' 
					AND NOT ( "ACCOUNT_MASTER"."ACCT_CD" IN ('AWACONAW','LEXN0001','WOFF')) 
					AND "INSRD_Transaction"."INSRD_CD" = @insurer
					AND "MAP_TIME_ACCOUNTINGPERIOD"."YEAR_MONTH" BETWEEN '2001/01' AND @asat_period 
					AND rda.TOT_UNALLOCATED_USD != 0
					AND "ACCOUNT_MASTER"."MNR_AC_TYPE_NAME" = 'Reinsurer'
					AND ISNULL(rda.is_procede,0) =1
					--AND rda.TRANS_REF1 = '15 OS CONS XOL-01'
		
		CREATE NONCLUSTERED INDEX IX_AUDIT_NBR ON #accounts(AUDIT_NBR) INCLUDE (PLCY_NBR);

		-- =============================================
		-- Description:	final report output
		-- =============================================		
		TRUNCATE TABLE EDW_PREPROD.reporting.rpt_aged_debt_outwards_ageingdetails
		
		INSERT INTO EDW_PREPROD.reporting.rpt_aged_debt_outwards_ageingdetails
		(
			 TRANS_REF1	
			,PLCY_NBR
			,INCEPTION_DATE
			,[EXPIRY_DATE]
			,ENTRY_DATE
			,PART_NAME
			,PAYEE_NAME
			,ACCT_MSTR_NAME
			,TXN_TYPE_CD
			,ORIG_CURR_CD
			,TOTALUNALLOCATED_ORIG
			,CEDEDPREMIUM_ORIG
			,TOTALUNALLOCATED_USD
			,CEDEDPREMIUM_USD
			,TOTALUNALLOCATED_RPTCURR
			,CEDEDPREMIUM_RPTCURR
			,RPT_CURR_CD
			,GD1
			,L02
			,L03
			,INSURER
			,source_key
			,SETTLEMENT_DUE_DATE
			,DaysODue
			,Bank_Loan_Reference_Number
			,MIP_Premium_Payment_Method
			,[0 - 30]
			,[31 - 60]
			,[61 - 90]
			,[91 - 120]
			,[121 - 150]
			,[151+]
		)
		SELECT	
					a.TRANS_REF1 AS TRANS_REF1,
					a.PLCY_NBR,
					MIN(a.INCEPTION_DATE) AS INCEPTION_DATE,
					MIN(a.EXPIRY_DATE) AS [EXPIRY_DATE],
					a.ENTRY_DATE AS ENTRY_DATE,
					a.PART_NAME PART_NAME,
					--	MIN(a.ASSRD_NAME) AS ASSRD_NAME,	-- not required for year-end run
					--	MIN(a.BRKR_NAME) AS BRKR_NAME,		--		"
					--	MIN(a.BRANCH_NAME) AS BRANCH_NAME,--		"
					--	MIN(a.UW__1) AS UW_YEAR,					--		"
					a.PAYEE_NAME,
					a.ACCT_MSTR_NAME,
					a.TXN_TYPE_CD,
					a.ORIG_CURR_CD,
					SUM(a.total_unallocated_orig) 		AS TOTALUNALLOCATED_ORIG,
					SUM(ISNULL(u.CededPremium,0)) 		AS CEDEDPREMIUM_ORIG,
					SUM(a.total_unallocated_usd) 			AS TOTALUNALLOCATED_USD,
					SUM(ISNULL(u.CededPremiumUSD,0)) AS CEDEDPREMIUM_USD,
					SUM(IIF(@insurer= 'AWLB',a.total_unallocated_usd, a.total_unallocated_rptcurr)) AS TOTALUNALLOCATED_RPTCUR,
					SUM(IIF(@insurer= 'AWLB',u.CededPremiumUSD,ISNULL(u.CededPremiumRpt,0))) 			 AS CEDEDPREMIUM_RPTCURR,
					CASE	WHEN @insurer = 'AWSP' THEN 'SGD'	
							WHEN @insurer = 'AWAS' THEN 'HKD'																															    
							WHEN @insurer = 'AWLB' THEN 'USD' 
							WHEN @insurer = 'AWOZ' THEN 'AUD' END AS RPT_CURR_CD,
					a.GD1,
					a.L02,
					a.L03,
					--	a.L10,	-- not required for year-end run
					--ISNULL(u.CLAIM_NO,'-9999') AS CLAIM_NO,
					@insurer AS insurer,
					@source_key AS source_key,
					a.SETTLEMENT_DUE_DATE,
					a.DaysODue,			
					ISNULL(a.Bank_Loan_Reference_Number,u.Bank_Loan_Reference_Number) AS Bank_Loan_Reference_Number,
					ISNULL(a.MIP_Premium_Payment_Method,u.MIP_Premium_Payment_Method) AS MIP_Premium_Payment_Method,
					SUM(CASE WHEN a.DaysODue <= 30 THEN a.total_unallocated_rptcurr ELSE 0 END)							AS "0 - 30", 
					SUM(CASE WHEN a.DaysODue >=  31 and a.DaysODue <=  60 THEN a.total_unallocated_rptcurr ELSE 0 END)	AS "31 - 60", 
					SUM(CASE WHEN a.DaysODue >=  61 and a.DaysODue <=  90 THEN a.total_unallocated_rptcurr ELSE 0 END)	AS "61 - 90", 
					SUM(CASE WHEN a.DaysODue >=  91 and a.DaysODue <= 120 THEN a.total_unallocated_rptcurr ELSE 0 END)	AS "91 - 120", 
					SUM(CASE WHEN a.DaysODue >= 121 and a.DaysODue <= 150 THEN a.total_unallocated_rptcurr ELSE 0 END)	AS "121 - 150", 
					SUM(CASE WHEN COALESCE(a.DaysODue, 0) > 151	THEN a.total_unallocated_rptcurr ELSE 0 END)				AS "151+"
		FROM		#accounts 		AS a
		LEFT JOIN	#underwriting	AS u 
		ON			a.AUDIT_NBR = u.AUDIT_NBR
		AND			a.PLCY_NBR  = u.PLCY_NBR
		AND			a.PART_CD   = u.ParticipantCode
		AND			a.PAYEE_CD  = u.PayeeCode				
		GROUP BY   	a.TRANS_REF1,
					a.PLCY_NBR,
					a.ENTRY_DATE,
					a.PART_NAME,
					--a.ASSRD_NAME,
					--a.BRKR_NAME,
					--a.BRANCH_NAME,
					--a.UW__1,
					a.PAYEE_NAME,
					a.ACCT_MSTR_NAME,
					a.TXN_TYPE_CD,
					a.ORIG_CURR_CD,
					a.GD1,
					a.L02,
					a.L03,
					a.SETTLEMENT_DUE_DATE,
					a.DaysODue,	
					a.Bank_Loan_Reference_Number,u.Bank_Loan_Reference_Number,
					a.MIP_Premium_Payment_Method,u.MIP_Premium_Payment_Method
					-- a.L10
					--ISNULL(u.CLAIM_NO,'-9999')
		HAVING		NOT (SUM(a.total_unallocated_orig) =0 AND 
					SUM(ISNULL(u.CededPremium,0)) =0 AND 
					SUM(a.total_unallocated_usd)  =0 AND 
					SUM(ISNULL(u.CededPremiumUSD,0)) = 0);

		/*Gather info for etl_controller*/			
        SET @vn_last_processed_event_id	= SCOPE_IDENTITY();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id		= ISNULL(@vn_last_processed_event_id,
												 @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime		= ( SELECT   sql_date
											FROM     ETL.dbo.day
											WHERE    today = 1
										   );    

		/*Update etl_controller:*/                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name	= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_start_datetime	= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
           @pn_error_number			= @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id	= @vn_max_event_id;						
						
    COMMIT TRANSACTION; 
	END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;
            
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log 
			@process_name	= @vs_process_name,
            @object_name	= @vs_object_name, 
			@user_message	= @vs_user_message,
            @status			= 0, 
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	