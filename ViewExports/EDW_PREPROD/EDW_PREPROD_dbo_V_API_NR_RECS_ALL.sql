
/********************************************/
/*       V3. Transaction Batches            */
/********************************************/
/*

Description:

Information on transaction batches.
This will give you the batch and name, the IFD it relates to, and all
of the status records for it. The current status is the one with 
a null status_end_date.
Also added a generic 

*/

CREATE VIEW dbo.V_API_NR_RECS_ALL AS
	SELECT 
		att.subject 	oid,
		att.int_value nr_recs,
		att.start_date,
		att.end_date
	FROM
	      attributet att
	WHERE 
		att.class_id='$NR_RECS'

