
----CLMCBAU-1797

CREATE   VIEW ebao.vw_all_Claim_t_pty_account_his
AS
SELECT 
	[id],
	[account_id],
	[party_id],
	[business_object_id],
	[expiry_data],
	[is_primary_account],
	[insert_by],
	[update_by],
	[insert_time],
	[update_time],
	[dynamic_fields],
	[account_holder_id_no],
	[account_holder_id_type],
	[account_holder_name],
	[account_no],
	[account_purpose],
	[account_status],
	[account_type],
	[bank_code],
	[credit_card_type],
	[account_holder_type],
	[thirdparty_payment_platform],
	[bank_id],
	[expiry_date],
	[swift_code],
	[approval_status],
	[case_id],
	[lock_flag],
	[process_object_party_id],
	[submitter],
	[submit_date],
	[approver],
	[approve_date],
	[uen],
	[nric],
	[mobile_number],
	[region_source],
	CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]  
FROM [AW_SRC].[ebao].[Claim_t_pty_account_his]

