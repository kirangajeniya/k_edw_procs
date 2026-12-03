
CREATE VIEW tpc.dim_assured
AS

SELECT ass.assured_key
      ,ass.assured_name
FROM	tpc.assured ass
WHERE EXISTS (
	SELECT assured_key FROM tpc.finance_data_view sub WHERE sub.assured_key = ass.assured_key
	UNION 
	SELECT assured_key FROM tpc.event_specific_ibnr_adjustment sub WHERE sub.assured_key = ass.assured_key
	UNION 
	SELECT assured_key FROM tpc.committed_premium sub WHERE sub.assured_key = ass.assured_key
	UNION 
	SELECT assured_key FROM tpc.technical_provisions sub WHERE sub.assured_key = ass.assured_key
		)


