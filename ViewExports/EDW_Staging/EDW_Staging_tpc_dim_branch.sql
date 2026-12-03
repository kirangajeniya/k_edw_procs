

CREATE VIEW tpc.dim_branch
AS

SELECT br.branch_key
      ,br.branch_name
      ,br.distribution_channel_key
FROM	tpc.branch br
WHERE EXISTS (SELECT branch_key FROM tpc.finance_data_view sub WHERE sub.branch_key = br.branch_key)
OR EXISTS (SELECT branch_key FROM tpc.technical_provisions sub WHERE sub.branch_key = br.branch_key)
OR EXISTS (SELECT branch_key FROM tpc.event_specific_ibnr_adjustment sub WHERE sub.branch_key = br.branch_key)



