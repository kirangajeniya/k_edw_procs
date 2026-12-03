
/* 7.1 */

CREATE VIEW dbo.V_API_AUDIT_IDENTIFIER_CREATES as
SELECT 
       st.session_id         session_id,
       st.start_time         session_start_time,
	 '$IDN'		     entity_type,
	 app.default_name      application_name,
       st.user_id            user_oid,
       usr.default_name      user_name,
       e.event_id            event_oid,
       tt.default_name       task_name,
       e.event_time          event_time,
	 'Create'		     event_action,
       e.edit_level          event_edit_level,
       t.object_id           event_affected_oid,
	 target.thing1         target_obj_typ,
       t.subject              target_oid,
       (select idd.value
	   	from  identifier_details idd
 	    where idd.obj           = t.subject
        and   idd.cls           = '$NAME'
        and   idd.dt_on_or_after <= e.EVENT_TIME
        and   idd.dt_before > e.EVENT_TIME) target_name,
	   t.class_id           class_oid,
	   att1.text_value   class_name,
	 ''                    	value_type,
	 t.TEXT_VALUE        	collate database_default value,
	 ''                  	value_2
from   
          sessiont st
	   ,eventt e
	   ,wos_all  usr
	   ,wos_all  app
	   ,wos_all  tt
	   ,attributet t
	   ,attributet att1
	   ,thingt   target
where      
               e.session_id = st.session_id 
           and t.record_creation = e.event_id
	   and usr.oid = st.user_id
	   and app.oid = st.application_id
	   and tt.oid = e.task_type
	   and target.object_id = t.subject
	   and att1.subject = t.class_id
	   and att1.value_type = 'X'

