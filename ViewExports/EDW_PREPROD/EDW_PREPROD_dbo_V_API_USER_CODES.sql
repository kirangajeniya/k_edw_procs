

CREATE VIEW dbo.V_API_USER_CODES AS
    select C.user_obj_id  as user_obj_id,
           C.user_code    as user_code,
           u.default_name as user_name,
           c.start_date,
           c.end_date
    from
          (SELECT
          	att.text_value user_code,
          	att.subject user_obj_id,
   		att.start_date,
   		att.end_date
          FROM
		attributet att
          WHERE
           	  att.class_id   = '$NS_USR' 
	    AND att.start_date <= getdate()
	    AND att.end_date > getdate() ) C,
          wos_all         U
    where  U.oid = C.user_obj_id
    and    u.dt_on_or_after <= getdate()
    and    u.dt_before > getdate()

