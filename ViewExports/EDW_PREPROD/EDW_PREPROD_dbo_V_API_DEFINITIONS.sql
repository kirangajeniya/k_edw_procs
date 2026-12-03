

CREATE VIEW dbo.V_API_DEFINITIONS
 AS
SELECT
	d.subject object_id,
      dbo.uf_identifier_value(d.subject,'$NAME') object_name,
	d.memo_value memo_val,
	d.start_date,
	d.end_date
FROM
	attributet d
WHERE
	d.class_id = '$DEFN'
AND   d.value_type = 'M'
AND   d.start_date <= getdate()
AND   d.end_date > getdate()

