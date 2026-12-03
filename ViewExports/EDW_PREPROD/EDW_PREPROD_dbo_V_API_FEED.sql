
-- IE-1018 April 2011
--
CREATE VIEW dbo.V_API_FEED (OBJECT_ID, CBE_ID, CBE_NAME, CBE_SYSTEM_LABEL, CBE_TYPE, MAP_TABLE_NAME, ATT_TABLE_NAME, DIMENSION_NAME, STAGE_TBL_NAME, STAGE_TBL, FEED_NAME, FEED_LABEL, FEED_SQL_STMT) 
AS 
select 
  t.object_id,
  v.cbe_id,
  v.cbe_name,
  v.cbe_system_label,
  case when v.att_table_name IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END CBE_TYPE,
  v.map_table_name,
  v.att_table_name,
  v.dimension_name,
  nam.text_value stage_tbl_name,
  st.text_value stage_tbl,
  feednam.text_value feed_name,
  feedlbl.text_value feed_label,
  feedstring.string_value feed_sql_stmt 
from 
  thingt t
  join thingt tcbe
  on   tcbe.thing2 = t.object_id
  and  tcbe.thing1 = '$CLS_CUST'
  and  tcbe.start_date <= getdate()
  and  tcbe.end_date > getdate()
  join v_api_cbe v
  on   v.cbe_id = tcbe.thing3
  and  (v.CBE_TYPE is null or v.CBE_TYPE = '$TIME_BE')
  and  v.start_date <= getdate()
  and  v.end_date > getdate()
  join attributet nam
  on   nam.subject = t.object_id
  and  nam.class_id = '$NAME'
  and  nam.start_date <= getdate()
  and  nam.end_date > getdate()
  join attributet st
  on   st.subject = t.object_id
  and  st.class_id = '$ST_TB_NM'
  and  st.start_date <= getdate()
  and  st.end_date > getdate()
  join thingt feed_lnk
  on   feed_lnk.thing2 = t.object_id
  and  feed_lnk.thing1 = '$ASS_FEED'
  and  feed_lnk.start_date <= getdate()
  and  feed_lnk.end_date > getdate()
  join attributet feednam
  on   feednam.subject = feed_lnk.thing3
  and  feednam.class_id = '$NAME'
  and  feednam.start_date <= getdate()
  and  feednam.end_date > getdate()
  join attributet feedlbl 
  on   feedlbl.subject = feed_lnk.thing3
  and  feedlbl.class_id = '$SYS_LBL'
  and  feedlbl.start_date <= getdate()
  and  feedlbl.end_date > getdate()
  join attributet feedsql
  on   feedsql.subject = feednam.subject
  and  feedsql.class_id = '$FEED_SQL'
  and  feedsql.start_date <= getdate()
  and  feedsql.end_date > getdate()
  join stringobjectt feedstring
  on   feedstring.object_id = feedsql.object_id
where
    t.thing1 = '$CUST_TBL'
and t.start_date <= getdate()
and t.end_date > getdate()

