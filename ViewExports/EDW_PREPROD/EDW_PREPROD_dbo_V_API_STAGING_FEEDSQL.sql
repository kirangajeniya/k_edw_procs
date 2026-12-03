
/* March 2011 */
CREATE VIEW dbo.V_API_STAGING_FEEDSQL AS
 select wos.oid as CUST_TBL_GOID, wos.DEFAULT_NAME as CUST_TBL_NAME, afeedname.TEXT_VALUE as FEED_NAME, st.STRING_VALUE , st.RECORD_ORD 
 from WOS_ALL wos 
 join THINGT t 
 on   t.THING2 = wos.OID 
 and  t.THING1 = '$ASS_FEED' 
 and  t.start_date <= getdate()
 and  t.end_date > getdate()
 join ATTRIBUTET afeedname 
 on   afeedname.SUBJECT = t.thing3
 and  afeedname.CLASS_ID = '$NAME' 
 and  afeedname.start_date <= getdate()
 and  afeedname.end_date > getdate()
 join ATTRIBUTET afeedsql 
 on   afeedsql.SUBJECT = t.thing3
 and  afeedsql.CLASS_ID = '$FEED_SQL' 
 and  afeedsql.start_date <= getdate()
 and  afeedsql.end_date > getdate()
 join STRINGOBJECTT st 
 on   st.object_id = afeedsql.VALUE_ID

