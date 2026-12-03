-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_stage_receivables_calc_genius

-- exec dbo.usp_stage_receivables_calc_genius
CREATE   PROC  dbo.usp_stage_receivables_calc_genius
AS
BEGIN
    
	
	TRUNCATE TABLE  f_calc_receivables_genius;

			  INSERT f_calc_receivables_genius
			(
				inserted_datetime,
				accounting_period_date,
				policy_number,
				original_currency_code,
				l01,
				l02,
				l03,
				l04,
				l06,
				l07,
				GD1,
				local_ccy,
				source_key,
				revenue_code,
				actuarial_lob,
				solvency_key_ii,
				transaction_lob_code,
				broker_code,
				product_department_code,
				section_detail_code,
				insurer_code,
				branch_code,
				transaction_amount_orig,
				transaction_amount_usd,
				transaction_amount_local,
				main,
				sub,
				business_type,
				claim_section_code,
				ceded_policy_number,
				participant_code,
				risk_country,
				risk_state,
				fscd_document_type,
				multiplier,
				settlement_due_date,
				is_itc1,
				txn_reference,
				is_edw,
				line_item_key,
				audit_number,
				MonthEndDate,
				L10
			)
			SELECT GETDATE(),
				   CONCAT('20', SUBSTRING(Period, 2, 2), '-', SUBSTRING(Period, 4, 2), '-0', LEFT(Period, 1)),
				   [Policy Number],
				   [Original Currency Code],
				   L01,
				   L02,
				   L03,
				   NULL AS l04,
				   NULL AS L06,
				   NULL AS l07,
				   GD1,
				   CASE
					   WHEN L01 = 'ASC' THEN
						   'SGD'
					   WHEN L01 = 'AHC' THEN
						   'HKD'
					   WHEN L01 = 'AOZ' THEN
						   'AUD'
					   WHEN L01 = 'DNC' THEN
						   'CAD'
					   ELSE
						   'USD' 
				   END AS local_ccy,
				   NULL AS source_key,
				   CASE
					   WHEN [Transaction Type Code] IN ( 'ADJ', 'APR', 'CNL', 'MCE', 'PLR', 'PRM', 'RET' ) THEN
						   'PRM'
					   WHEN [Transaction Type Code] IN ( 'BRK' ) THEN
						   'BRK'
					   WHEN [Transaction Type Code] IN ( 'CLM' ) THEN
						   'LOSSPAID'
					   WHEN [Transaction Type Code] IN ( 'LAE' ) THEN
						   'LAEPAID'
					   WHEN [Transaction Type Code] IN ( 'TAX' ) THEN
						   'TAX'
					   WHEN [Transaction Type Code] IN ( 'CSH', 'JNL' ) THEN
						   'CASH'
				   END AS revenue_code,
				   NULL actuarial_lob,
				   NULL AS solvency_key_ii,
				   [LOB Code] AS transaction_lob_code,
				   NULL AS broker_code,
				   [Product Department Code] AS product_department_code,
				   NULL section_detail_code,
				   [Transaction Insurer Code] insurer_code,
				   [Branch Code] branch_code,
				   [Total Unallocated Amount (Original) All] AS transaction_amount_orig,
				   [Total Unallocated Amount (USD) All] AS transaction_amount_usd,
				   NULL transaction_amount_local,
				   NULL AS main,
				   NULL AS sub,
				   'D' business_type,
				   [Claim Master Reference] AS claim_section_code,
				   NULL AS ceded_policy_number,
				   [Participant Code] AS participant_code,
				   NULL AS risk_country,
				   NULL AS risk_state,
				   NULL AS fscd_document_type,
				   NULL AS multiplier,
				   [Settlement Due Date] AS settlement_due_date,
				   NULL AS is_itc1,
				   NULL AS txn_reference,
				   NULL AS is_edw,
				   NULL AS line_item_key,
				   [Transaction Audit Number] audit_number,
				   MonthEndDate,
				   L10
			FROM  EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN
			WHERE MonthEndDate = '2024-12-27'
			--AND L01 ='ALB'

    

--TBU

--actuarial lob
--solvency II 
--risk country 
--risk STATE

UPDATE F 
	SET f.[actuarial_lob]  = rdu.ActuarialLOB
		,f.[solvency_key_ii] = rdu.solvency_II_regulatory_key
		,f.source_key = rdu.source_key
		,f.risk_country= mpd.RISK_LOC_CTRY_NAME
		,f.risk_state= mpd.RISK_LOC_ST_NAME
		,f.broker_code = mpd.BRKR_CD, 
        f.l06 = rdu.L06,
		f.L07 = rdu.L07,
		f.l04 = rdu.l04
FROM	f_calc_receivables_genius AS f 
		INNER JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK) ON  rdu.AUDIT_NBR = F.audit_number COLLATE DATABASE_DEFAULT
			--and rdu.L01 = f.l01 COLLATE DATABASE_DEFAULT
		INNER JOIN  EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID  COLLATE DATABASE_DEFAULT
		and mpd.PLCY_NBR  = f.policy_number COLLATE DATABASE_DEFAULT
WHERE	rdu.source_key =  2  



UPDATE F 
	SET  f.[solvency_key_ii] = rda.solvency_II_regulatory_key
		,f.source_key = rda.source_key
		,f.risk_country= mpd.RISK_LOC_CTRY_NAME
		,f.risk_state= mpd.RISK_LOC_ST_NAME
		,f.broker_code = mpd.BRKR_CD, 
        f.l06 = rda.L06,
		f.L07 = rda.L07,
		f.l04 = rda.l04
FROM	f_calc_receivables_genius AS f 
		INNER JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH (NOLOCK) ON  rda.auditnumber = F.audit_number COLLATE DATABASE_DEFAULT
			 INNER JOIN  EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rda.DIRECT_MSTR_PLCY_OID  COLLATE DATABASE_DEFAULT 
WHERE	rda.source_key =  2  
and f.revenue_code ='cash'
 

END
