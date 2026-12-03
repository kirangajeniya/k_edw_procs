
CREATE VIEW [dbo].[claim_transaction] AS

/**********************************************************************************
**		Name:	dbo.claim_transaction
**		Desc:	Used as the source to stage all claim transactions
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		04/19/2012		Jeff Devine		Initial version
**      05/02/2012      Jeff Devine     Added additional reporting fields
**      06/30/2012      Jeff Devine     Refactored to match dbo.claim's staging pattern
**
**		
**********************************************************************************/


SELECT 
    claim_transaction_key ,
	claim_key,
    source_key,
    external_key,
	claim_mapping_key, -- not there
    accounting_period_key,
    adjusted_accounting_period_key,
	CAST (NULL AS SMALLINT) AS account_year , -- not there
    movement_date,
	transaction_type_key AS transaction_type_mapping_key,
	CAST(0 AS bit) AS is_external,	
	
	payment_transaction_key,
	payment_type,
	
	settlement_exchange_rate,
	settlement_currency_mapping_key,
	original_exchange_rate,
	original_currency_mapping_key,

	reserve_in_original_currency, 
    CAST(NULL AS money) AS reserve_ac_in_original_currency ,
    CAST(NULL AS money) AS reserve_lae_in_original_currency ,
    CAST(NULL AS money) AS reserve_lae_fgu_in_original_currency ,

	reserve_exchange_rate,
	reserve_currency_mapping_key,
	reserve_in_settlement_currency,
	CAST(NULL AS money) AS indemnity_in_original_currency ,
	CAST(NULL AS money)	AS indemnity_fgu_in_original_currency ,
	CAST(NULL AS money)	AS expense_in_original_currency ,
	CAST(NULL AS money)	AS expense_fgu_in_original_currency ,
	CAST(NULL AS money)	AS awac_expense_in_original_currency ,
	CAST(NULL AS money)	AS recovery_amount_in_original_currency ,
	CAST(NULL AS money)	AS reinstatement_premium_in_original_currency ,
	CAST(NULL AS money)	AS brokerage_in_original_currency ,
	CAST(NULL AS money)	AS tax_in_original_currency ,
	CAST(NULL AS money) AS incurred_in_original_currency ,
	CAST(NULL AS money) AS outstanding_losses_in_original_currency ,
	CAST(NULL AS money) AS outstanding_losses_in_USD ,
	paid_in_settlement_currency, 
	paid_in_original_currency,
	paid_in_USD, 
	'OPENBOX' AS source_system,
	transaction_reference,
    hash_value
FROM
    openbox_insight.stage_claim_transaction
--UNION ALL 

--SELECT		claim_transaction_key ,
--	        claim_key ,
--	        source_key ,
--	        external_key ,
--	        claim_mapping_key ,
--	        accounting_period_key ,
--	        accounting_period_key AS adjusted_accounting_period_key,
--	        account_year ,        
--	        entry_date AS movement_date,
--	        transaction_type_mapping_key ,
--	        is_external,

--			NULL AS payment_transaction_key,
--			NULL AS payment_type,

--	        settlement_exchange_rate ,
--	        settlement_currency_mapping_key ,
--	        original_exchange_rate ,
--	        original_currency_mapping_key ,
--	        reserve_in_original_currency ,
--	        reserve_ac_in_original_currency ,
--	        reserve_lae_in_original_currency ,
--	        reserve_lae_fgu_in_original_currency ,
--			NULL AS reserve_exchange_rate,
--			NULL AS reserve_iso_currency_key,
--			NULL AS reserve_in_settlement_currency,

--	        indemnity_in_original_currency ,
--	        indemnity_fgu_in_original_currency ,
--	        expense_in_original_currency ,
--	        expense_fgu_in_original_currency ,
--	        awac_expense_in_original_currency ,
--	        recovery_amount_in_original_currency ,
--	        reinstatement_premium_in_original_currency ,
--	        brokerage_in_original_currency ,
--	        tax_in_original_currency ,
--	        incurred_in_original_currency ,
--	        outstanding_losses_in_original_currency ,
--	        outstanding_losses_in_USD ,

--	        paid_in_original_currency ,
--			paid_in_settlement_currency,
--	        paid_in_USD ,
--	        'TIRS' AS source_system,
--	        hash_value
--FROM
--    tirs_insight.stage_claim_transaction_internal

--	UNION ALL 
	
--SELECT		claim_transaction_key ,
--	        claim_key ,
--	        source_key ,
--	        external_key ,
--	        claim_mapping_key ,
--	        accounting_period_key ,
--	        accounting_period_key AS adjusted_accounting_period_key,
--	        account_year ,        
--	        entry_date AS movement_date,
--	        transaction_type_mapping_key ,
--	        is_external,

--			NULL AS payment_transaction_key,
--			NULL AS payment_type,

--	        settlement_exchange_rate ,
--	        settlement_currency_mapping_key ,
--	        original_exchange_rate ,
--	        original_currency_mapping_key ,
--	        reserve_in_original_currency ,
--	        reserve_ac_in_original_currency ,
--	        reserve_lae_in_original_currency ,
--	        reserve_lae_fgu_in_original_currency ,
--			NULL AS reserve_exchange_rate,
--			NULL AS reserve_iso_currency_key,
--			NULL AS reserve_in_settlement_currency,

--	        indemnity_in_original_currency ,
--	        indemnity_fgu_in_original_currency ,
--	        expense_in_original_currency ,
--	        expense_fgu_in_original_currency ,
--	        awac_expense_in_original_currency ,
--	        recovery_amount_in_original_currency ,
--	        reinstatement_premium_in_original_currency ,
--	        brokerage_in_original_currency ,
--	        tax_in_original_currency ,
--	        incurred_in_original_currency ,
--	        outstanding_losses_in_original_currency ,
--	        outstanding_losses_in_USD ,

--	        paid_in_original_currency ,
--			paid_in_settlement_currency,
--	        paid_in_USD ,
--	        'TIRS' AS source_system,
--	        hash_value
--FROM
--    tirs_insight.stage_claim_transaction_external



