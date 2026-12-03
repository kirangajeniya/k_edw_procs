
CREATE VIEW V_MODEL_CLASS_CONTENT AS SELECT
   t.OBJECT_ID,
   mc.MODEL_CLASS,
   mc.DEFAULT_ORDER,
   mc.STANDARD_DATA
FROM
   THINGT t
   JOIN MODEL_CLASST mc
   ON   mc.object_id = t.thing1
   AND  mc.inclusion_type in ('OBJ_TYPE', 'OBJ_TYPE_FILTERED') WHERE t.ENTITY_TYPE = '$WO'
AND        NOT EXISTS
               ( SELECT  NULL
                   FROM  MODEL_CLASST ftr
                   JOIN  ATTRIBUTET at
                   ON    ftr.filter_pty = at.pty
                   AND   at.value_type = 'Y'
                   AND   at.start_date <= getdate()
                   AND   at.end_date > getdate()
                   WHERE ftr.inclusion_type = 'OBJ_TYPE_FILTERED'
                   AND   ftr.model_class = mc.model_class
                   AND   at.subject = t.object_id
                   AND   ftr.object_id = mc.object_id)
UNION
SELECT
   t.object_id,
   mc.MODEL_CLASS,
   mc.DEFAULT_ORDER,
   mc.STANDARD_DATA
FROM
   model_classt mc
   JOIN thingt t
   ON t.object_id = mc.object_id
WHERE      mc.inclusion_type IN ('OBJECT','CLASS_BES','DIM_CBES','DIM_CBES_BES')
UNION
SELECT     
   t.thing3 object_id,
   mc.MODEL_CLASS,
   mc.DEFAULT_ORDER,
   mc.STANDARD_DATA
FROM
   model_classt mc
   JOIN thingt t
   ON   t.thing2 = mc.object_id
   AND  t.entity_type = '$ABO'
   AND  t.thing1 = '$CLSN_BE'
   AND  t.start_date <= getdate()
   AND  t.end_date > getdate()
WHERE
   mc.inclusion_type = 'CLASS_BES'
UNION
SELECT             
   t.thing3 object_id,
   mc.MODEL_CLASS,
   mc.DEFAULT_ORDER,
   mc.STANDARD_DATA
FROM
   model_classt mc
   JOIN thingt t
   ON   t.thing2 = mc.object_id
   AND  t.entity_type = '$ABO'
   AND  t.thing1 = '$CMP_DIM'
   AND  t.start_date <= getdate()
   AND  t.end_date > getdate()
WHERE
   mc.inclusion_type IN ('DIM_CBES','DIM_CBES_BES') UNION
SELECT                     
   t2.thing3 object_id,
   mc.MODEL_CLASS,
   mc.DEFAULT_ORDER,
   mc.STANDARD_DATA
FROM
   model_classt mc
   JOIN thingt t
   ON   t.thing2 = mc.object_id
   AND  t.entity_type = '$ABO'
   AND  t.thing1 = '$CMP_DIM'
   AND  t.start_date <= getdate()
   AND  t.end_date > getdate()
   JOIN thingt t2
   ON   t2.thing2 = t.thing3
   AND  t2.entity_type = '$ABO'
   AND  t2.thing1 = '$CLSN_BE'
   AND  t2.start_date <= getdate()
   AND  t2.end_date > getdate()
WHERE
   mc.inclusion_type = 'DIM_CBES_BES'
UNION
SELECT t.OBJECT_ID AS OBJECT_ID, mc.MODEL_CLASS, mc.DEFAULT_ORDER, mc.STANDARD_DATA FROM MODEL_CLASST mc 
INNER JOIN ATTRIBUTET A 
ON a.pty = mc.FILTER_PTY 
AND A.START_DATE <= getdate() 
AND A.END_DATE > getdate() 
INNER JOIN THINGT T ON T.OBJECT_ID = A.SUBJECT 
AND T.START_DATE <= getdate() 
AND T.END_DATE > getdate() AND T.THING1 = '$CBE'
WHERE (mc.INCLUSION_TYPE = 'DIM_CBES_TYPE_BES') 
UNION 
SELECT distinct t2.THING2 AS OBJECT_ID, mc.MODEL_CLASS, mc.DEFAULT_ORDER, mc.STANDARD_DATA 
FROM MODEL_CLASST mc 
INNER JOIN ATTRIBUTET A 
ON a.pty = mc.FILTER_PTY 
AND A.START_DATE <= getdate() 
AND A.END_DATE > getdate() 
INNER JOIN THINGT T 
ON T.OBJECT_ID = A.SUBJECT 
AND T.START_DATE <= getdate() 
AND T.END_DATE > getdate() 
AND T.THING1 = '$CBE'
INNER JOIN THINGT T2
ON T2.THING3 = T.OBJECT_ID
AND T2.THING1 = '$CMP_DIM'
AND T2.START_DATE <= getdate()
AND T2.END_DATE > getdate()
WHERE (mc.INCLUSION_TYPE = 'DIM_CBES_TYPE_BES') 
UNION 
SELECT distinct t2.THING3 AS OBJECT_ID, mc.MODEL_CLASS, mc.DEFAULT_ORDER, mc.STANDARD_DATA 
FROM MODEL_CLASST mc 
INNER JOIN ATTRIBUTET A 
ON a.pty = mc.FILTER_PTY 
AND A.START_DATE <= getdate() 
AND A.END_DATE > getdate() 
INNER JOIN THINGT T 
ON T.OBJECT_ID = A.SUBJECT 
AND T.START_DATE <= getdate() 
AND T.END_DATE > getdate() AND T.THING1 = '$CBE'
INNER JOIN THINGT T2
ON T2.THING2 = T.OBJECT_ID
AND T2.THING1 = '$CLSN_BE'
AND T2.START_DATE <= getdate()
AND T2.END_DATE > getdate()
WHERE (mc.INCLUSION_TYPE = 'DIM_CBES_TYPE_BES')
