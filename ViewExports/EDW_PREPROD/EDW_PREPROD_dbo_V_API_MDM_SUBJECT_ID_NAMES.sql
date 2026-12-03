
CREATE VIEW DBO.V_API_MDM_SUBJECT_ID_NAMES
AS
	select
		s.subject_id,
		w.default_name subject_name
	from	mdm_subjectt s
		join	wos_all w
		on	w.oid = s.object_id

