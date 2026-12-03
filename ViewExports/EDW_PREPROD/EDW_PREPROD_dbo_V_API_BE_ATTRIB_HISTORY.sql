
CREATE VIEW dbo.V_API_BE_ATTRIB_HISTORY AS
/* naming scheme */
SELECT 
	dbo.uf_identifier_value(cbe_assoc.p_wo,'$NAME')	cbe_name,
	bet.default_name 		be_name, 
	cls_ic.default_name 	attrib_class_name, 
	cbe_assoc.p_wo 		cbe_id, 
	bet.oid 			be_id, 
	cls_ic.oid  		attrib_class_id,
	att.text_value		text_val,
	convert(datetime,NULL)	date_val,
	convert(datetime,NULL)	from_dt,
	convert(datetime,NULL)	to_dt,
	0				real_val1,
	0				real_val2,
	0				count_val,
	''				memo_val,
	att.text_value			all_val,
	bet.dt_on_or_after	attrib_start_date,
	bet.dt_before		attrib_end_date
FROM
	abos AS cbe_assoc 
	JOIN wos_all AS bet
	ON   bet.oid=cbe_assoc.c_wo
	AND  bet.obj_typ = '$BE'
	JOIN attributet AS att
	ON   att.subject = bet.oid
	JOIN wos_all AS cls_ic
	ON   cls_ic.oid=att.class_id
	AND  cls_ic.obj_typ='$NAM_SCM'
WHERE 
	cbe_assoc.ass_typ='$CLSN_BE' 
UNION ALL
SELECT 
	dbo.uf_identifier_value(cbe_assoc.p_wo,'$NAME')	cbe_name,
	bet.default_name 		be_name, 
	cls_ic.default_name 	attrib_class_name, 
	cbe_assoc.p_wo 		cbe_id, 
	bet.oid 			be_id, 
	cls_ic.oid  		attrib_class_id,
	att.text_value text_val,
	att.date_value_1 date_val,
	case when att.value_type = 'P' 
 		then att.date_value_1
	else
	     NULL
	end from_dt,
	case when att.value_type = 'P' 
 		then att.date_value_2
	else
	     NULL
	end to_dt,
	case when att.real_value_1 is null then 0 else att.real_value_1 end real_val1,
	case when att.real_value_2 is null then 0 else att.real_value_2 end real_val2,
	case when att.int_value is null then 0 else att.int_value end int_val,
	att.memo_value memo_val,
	case when att.value_type = 'T' 
		then att.text_value
	     when att.value_type = 'W' 
		then att.text_value
	     when att.value_type = 'I'
		then cast(att.int_value as CHAR(30))
	     when att.value_type = 'F'
		then cast(att.real_value_1 as CHAR(30))
	     when att.value_type = 'V'
		then cast(att.real_value_1 as CHAR(30))
	     when att.value_type = 'R'
		 then RTRIM(cast(att.real_value_1 as CHAR(30)))+' , '+RTRIM(cast(att.real_value_2 as CHAR(30)))
	     when att.value_type = 'D'
		then convert(char(19),att.date_value_1,120)+' - '+convert(char(19),att.date_value_2,120)
	     when att.value_type = 'P'
		then convert(char(19),att.date_value_1,120)+' - '+convert(char(19),att.date_value_2,120)
	     when att.value_type = 'M'
		then att.memo_value collate database_default
	end all_val,
	bet.dt_on_or_after	attrib_start_date,
	bet.dt_before		attrib_end_date
FROM 
	abos AS cbe_assoc
	JOIN wos_all AS bet
	ON   bet.oid=cbe_assoc.c_wo
	AND  bet.obj_typ = '$BE'
	JOIN descriptor_attributes as att
	ON   att.subject = bet.oid
	JOIN wos_all AS cls_ic
	ON   cls_ic.oid=att.class_id
	AND cls_ic.obj_typ='$CLS_IC'
WHERE 
	cbe_assoc.ass_typ='$CLSN_BE' 

