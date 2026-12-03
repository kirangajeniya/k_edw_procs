create view auditing.get_auditing_ddl_report
as
select 
distinct
convert(varchar(12),event_time,1) as event_date
,convert(varchar(5),event_time,114) as event_time
,action_id
,succeeded
,class_type
,server_principal_name
,server_instance_name
,database_name
,schema_name
,object_name
from dbmonitor.servers.audit_files 

