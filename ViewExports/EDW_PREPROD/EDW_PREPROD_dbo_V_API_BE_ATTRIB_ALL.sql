
/********************************************/
/*       V13. BE attributes                 */
/********************************************/
/*

Description:

Information on all BE's and their attributes.

It includes a concatenated field at the end to allow for pivoting of the data in Access.
Converted to a group of unions to improve performance 1.2

10/07/02 Reformatted and removed obj_typs to improve performance, also changed union to union all
         as this helps too. Still slow if all data is selected but faster for an individual be
	   which is really the intention of this view
*/


CREATE VIEW dbo.V_API_BE_ATTRIB_ALL AS
SELECT 
	dbo.uf_identifier_value_as_at(cbe_assoc.thing2,
						'$NAME',
						CASE WHEN bet.dt_before > convert(datetime,'9999-12-30',20) 
					  	 	THEN convert(datetime,'9999-12-30',20)
			        		ELSE bet.dt_before
				  		END) cbe_name,
	bet.default_name 		be_name, 
	cls_ic.default_name 	attrib_class_name, 
	cbe_assoc.thing2 		cbe_id, 
	bet.oid 			be_id, 
	cls_ic.oid  		attrib_class_id,
	att.text_value		text_val,
	CAST(NULL AS CHAR(19))	date_val,
	CAST(NULL AS CHAR(19))	from_dt,
	CAST(NULL AS CHAR(19))	to_dt,
	0				real_val1,
	0				real_val2,
	0				count_val,
	''				memo_val,
	att.text_value		all_val,
	bet.dt_on_or_after	start_date,
	bet.dt_before		end_date,
	bet.name_dt_on_or_after	name_start_date,
	bet.name_dt_before	name_end_date
FROM
	wos_all_history AS bet
	JOIN thingt AS cbe_assoc 
	ON   cbe_assoc.thing3 = bet.oid
	AND  cbe_assoc.thing1='$CLSN_BE' 
	JOIN attributet AS att
	ON   att.subject = bet.oid
	JOIN wos_all AS cls_ic
	ON   cls_ic.oid=att.class_id
	AND  cls_ic.obj_typ='$NAM_SCM'
WHERE 
	bet.obj_typ = '$BE'
UNION ALL
SELECT 
	dbo.uf_identifier_value_as_at(cbe_assoc.p_wo,
						'$NAME',
						CASE WHEN bet.dt_before > convert(datetime,'9999-12-30',20) 
					  	 	THEN convert(datetime,'9999-12-30',20)
			        		ELSE bet.dt_before
				  		END) cbe_name,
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
	bet.dt_on_or_after	start_date,
	bet.dt_before		end_date,
	bet.name_dt_on_or_after	name_start_date,
	bet.name_dt_before	name_end_date
FROM 
	wos_all cls_ic, 
	descriptor_attributes att,
	wos_all_history bet, 
	abos cbe_assoc
WHERE 
	    cbe_assoc.ass_typ='$CLSN_BE' 
	AND cbe_assoc.c_wo=bet.oid 
	AND bet.obj_typ = '$BE'
	AND bet.oid=att.subject 
	AND att.class_id=cls_ic.oid
	AND cls_ic.obj_typ='$CLS_IC'

