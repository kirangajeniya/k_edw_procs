--view
CREATE   VIEW ebao.vw_all_claim_t_clm_bulk_payment
AS

Select 
	[bulk_payment_id],
	[pty_party_id],
	[address],
	[pay_mode],
	[currency_code],
	[assigned_to],
	[assigned_by],
	[insert_by],
	[insert_time],
	[update_by],
	[update_time],
	[status],--
	[remarks],--
	[settle_amount],
	[settlement_approval_task_created],
	[settlement_approval_task_approved],
	[approval_tasks_assigned_to],
	[approval_tasks_assigned_by],
	[approved_or_rejected_date],
	[approved_or_rejected_by],
	[settle_amount_in_submitted_currency],
	[to_email],
	[cc_email],
	[bcc_email],
	[bulk_payee_name],
	[is_async],
	[cancel_retry_allowed],
	[submit_retry_allowed],
	[submit_save_success],
	[date_claim_concluded],
	[region_source],
	CONVERT(NVARCHAR(4000), LEFT([address], 4000)) AS [address_trimmed],
	CONVERT(NVARCHAR(4000), LEFT([status], 4000)) AS [status_trimmed],
	CONVERT(NVARCHAR(4000), LEFT([remarks], 4000)) AS [remarks_trimmed],
	CONVERT(NVARCHAR(4000), LEFT([bulk_payee_name], 4000)) AS [bulk_payee_name_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_bulk_payment]


