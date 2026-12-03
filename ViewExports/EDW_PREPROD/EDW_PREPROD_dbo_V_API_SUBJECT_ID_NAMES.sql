
create view DBO.V_API_SUBJECT_ID_NAMES
as
select	s.subject_id,
	w.default_name subject_name
from	mdm_subjectt s
join	wos_all w
on	w.oid = s.object_id

