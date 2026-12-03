

CREATE VIEW dbo.V_API_AUDIT_DESCRIPTOR_DELETES as
SELECT 
       st.session_id         session_id,
       st.start_time         session_start_time,
	 '$CLSN_IC'		     entity_type,
       app.default_name      application_name, 
       st.user_id            user_oid, 
       usr.default_name      user_name,  
       e.event_id            event_oid,  
       tt.default_name       task_name, 
       e.event_time          event_time,
	 'Terminate'	     event_action,	   
       e.edit_level          event_edit_level, 
       att.object_id           event_affected_oid, 
       objt.thing1           target_obj_typ,   
       objt.object_id        target_oid,   
	   ( select tname.value target_name
	     from identifier_details tname
           where tname.obj = objt.object_id
           and   tname.cls = '$NAME'
           and   tname.dt_on_or_after <= e.EVENT_TIME
           and   tname.dt_before > e.EVENT_TIME) target_name,
	 att.class_id         class_oid,
	 att1.text_value    class_name,
   	CASE att.value_type
			WHEN 'T' THEN '$TEXT_IC'
			WHEN 'W' THEN '$PWD_IC'
			WHEN 'I' THEN '$COUNT_IC'
			WHEN 'F' THEN '$REAL_IC'
 			WHEN 'V' THEN '$CVF_IC'
			WHEN 'R' THEN '$RANGE_IC'
			WHEN 'D' THEN '$DATE_IC'
			WHEN 'P' THEN '$PERIOD_IC'
			WHEN 'M' THEN '$MEMO_IC'
   	ELSE
			'UNKNOWN'
   	END	value_type,
	   ( CASE
           	WHEN att.value_type = 'T'
	       	THEN att.text_value collate database_default
		WHEN att.value_type = 'D'
	       	THEN CAST(att.date_value_1 AS CHAR(19))
		WHEN att.value_type = 'I'
		   	THEN RTRIM(CAST(att.int_value AS CHAR(30)))
		WHEN att.value_type IN ('F','R','V')
		   	THEN RTRIM(CAST(att.real_value_1 AS CHAR(30)))
		WHEN att.value_type = 'P'
		   	THEN CAST(att.date_value_1 AS CHAR(19))
		WHEN att.value_type = 'M'
			THEN att.memo_value
         END
	   ) value,
	   ( CASE
		   WHEN att.value_type = 'R'
		   	THEN RTRIM(CAST(att.real_value_2 AS CHAR(30)))
		   WHEN att.value_type = 'P'
		   	THEN CAST(att.date_value_2 AS CHAR(30))
		 END
	   ) value_2
from   
          sessiont st 
	   ,eventt e 
	   ,wos_all usr 
	   ,wos_all  app 
	   ,wos_all  tt 
	   ,descriptor_attributes att
	   ,attributet att1
	   ,thingt   objt
where e.session_id     = st.session_id 
and   att.record_termination = e.event_id 
and   att1.subject = att.class_id
and   att1.value_type = 'X'
and   usr.oid            = st.user_id 
and   app.oid            = st.application_id 
and   tt.oid             = e.task_type 
and   objt.object_id     = att.subject

