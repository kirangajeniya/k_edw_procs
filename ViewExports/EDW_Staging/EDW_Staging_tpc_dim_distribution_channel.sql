

CREATE VIEW tpc.dim_distribution_channel
AS

SELECT dc.distribution_channel_key
      ,dc.distribution_channel_name
FROM	tpc.distribution_channel dc
WHERE EXISTS (SELECT distribution_channel_key FROM tpc.dim_branch sub WHERE sub.distribution_channel_key = dc.distribution_channel_key)
OR EXISTS (SELECT distribution_channel_key FROM tpc.bulk_ibnr_adjustment sub WHERE sub.distribution_channel_key = dc.distribution_channel_key)
OR EXISTS (SELECT distribution_channel_key FROM tpc.technical_provisions_variable sub WHERE sub.distribution_channel_key = dc.distribution_channel_key)



