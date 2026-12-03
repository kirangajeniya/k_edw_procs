
CREATE VIEW dbo.V_API_AUDIT_ASSOC_DELETES as
SELECT 
       st.session_id         session_id,
       st.start_time         session_start_time, 
	 t.entity_type,
       app.default_name      application_name, 
       st.user_id            user_oid, 
       usr.default_name      user_name, 
       e.event_id            event_oid,  
       tt.default_name       task_name, 
       e.event_time          event_time,
	 'Terminate'	     event_action, 
       e.edit_level          event_edit_level, 
       t.object_id           event_affected_oid,
   	 target.thing1         target_obj_typ,
       target.object_id      target_oid,
	 ( select tname.value target_name
	   from identifier_details tname
         where tname.obj = target.object_id
         and   tname.cls = '$NAME'
         and   tname.dt_on_or_after <= e.EVENT_TIME
         and   tname.dt_before > e.EVENT_TIME) target_name,
	 ast.OID               	class_oid,
	 ast.DEFAULT_NAME   	class_name,
	 ''                  	value_type,
	 ( select id.value
	     from identifier_details id
	     where t.thing2 = id.obj
	     and   id.cls = '$NAME'
	     and id.dt_on_or_after <= e.EVENT_TIME
	     and id.dt_before > e.EVENT_TIME) collate database_default value,
	 ''                  value_2
from     sessiont st, 
	   eventt e, 
	   thingt t, 
	   wos_all usr, 
	   wos_all  app, 
	   wos_all  tt,
  	   wos_all cwo,
	   abos ab,
	   ass_typs ast, 
	   thingt target
where e.session_id = st.session_id 
and   t.record_termination = e.event_id 
and   usr.oid = st.user_id 
and   app.oid = st.application_id 
and   tt.oid = e.task_type
and   t.object_id = ab.oid
and   ab.c_wo = cwo.oid	    
and   t.entity_type = '$ABO'
and   t.thing1 = ast.oid
and   target.object_id = t.THING3

