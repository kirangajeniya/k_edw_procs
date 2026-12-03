
CREATE VIEW tpc.dim_t9_property_casualty_split
AS
SELECT	t9.t9_property_casualty_split_key
		,t9.t9_property_casualty_split_code
		,t9.t9_property_casualty_split_name
FROM tpc.t9_property_casualty_split t9 
WHERE EXISTS (SELECT cob.t9_property_casualty_split_key FROM tpc.class_of_business cob WHERE cob.t9_property_casualty_split_key = t9.t9_property_casualty_split_key)
OR	  EXISTS (SELECT tb.t9_property_casualty_split_key FROM tpc.trial_balance tb WHERE tb.t9_property_casualty_split_key = t9.t9_property_casualty_split_key)

