--view
CREATE   VIEW ebao.vw_all_claim_t_clm_bulk_payment_settle_relation
AS

Select 
	[bulk_payment_id],
	[settle_id],
	[region_source]
FROM [AW_SRC].[ebao].[claim_t_clm_bulk_payment_settle_relation]


