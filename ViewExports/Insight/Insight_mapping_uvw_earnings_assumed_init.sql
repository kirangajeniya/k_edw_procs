



CREATE VIEW [mapping].[uvw_earnings_assumed_init]
AS

SELECT MAX(e.earnings_key) earnings_key
	, ap.accounting_period_code
	, ap.accounting_period_key
	, p.policy_reference
	, e.policy_mapping_key	
	, e.policy_section_mapping_key
	, p.inception_date
	, p.expiry_date
	, bt.business_type_name
	, pf.policy_form_name
	, c.currency_code
	, c.currency_mapping_key
	, tt.transaction_type_mapping_key
	, SUM(e.premium_ORIG) premium_ORIG	
	, SUM(e.deductions_ORIG) DAC_ORIG
	, SUM(e.earned_to_date_ORIG) earned_to_date_ORIG
	, SUM(e.unearned_to_date_ORIG) unearned_to_date_ORIG
	, SUM(e.earned_to_date_ORIG) earned_this_period_ORIG
	, SUM(e.unearned_to_date_ORIG) unearned_this_period_ORIG  
	, SUM(e.DAC_to_date_ORIG) DAC_to_date_ORIG
	, SUM(e.DAC_to_date_ORIG) DAC_this_period_ORIG
	, SUM(e.premium_USD) premium_USD
	, SUM(e.deductions_USD) DAC_USD
	, SUM(e.earned_to_date_USD) earned_to_date_USD
	, SUM(e.unearned_to_date_USD) unearned_to_date_USD
	, SUM(e.earned_to_date_USD) earned_this_period_USD
	, SUM(e.unearned_to_date_USD) unearned_this_period_USD  
	, SUM(e.DAC_to_date_USD) DAC_to_date_USD
	, SUM(e.DAC_to_date_USD) DAC_this_period_USD
	, MAX(e.insert_datetime) insert_datetime
FROM Insight.mapping.earnings e
INNER JOIN Insight.mapping.policies p
	ON e.policy_mapping_key = p.policy_mapping_key
INNER JOIN Insight.dbo.accounting_periods ap
	ON e.accounting_period_key = ap.accounting_period_key
INNER JOIN Insight.dbo.business_types bt
	ON p.business_type_key = bt.business_type_key
INNER JOIN Insight.mapping.policy_forms pf
	ON p.form_mapping_key = pf.policy_form_mapping_key
INNER JOIN Insight.mapping.currencies c
	ON e.currency_mapping_key = c.currency_mapping_key
CROSS JOIN Insight.mapping.transaction_types tt	
WHERE 1 = 1
AND e.accounting_period_key = 155
AND UPPER(tt.transaction_type_group) = 'EARNINGS'
AND UPPER(tt.transaction_type_code) = 'EARN01'	
AND UPPER(bt.business_type_name) = 'ASSUMED'
GROUP BY ap.accounting_period_code
	, ap.accounting_period_key
	, p.policy_reference
	, e.policy_mapping_key
	, e.policy_section_mapping_key
	, p.inception_date
	, p.expiry_date
	, bt.business_type_name
	, pf.policy_form_name
	, c.currency_code
	, c.currency_mapping_key
	, tt.transaction_type_mapping_key






