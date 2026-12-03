

CREATE VIEW dbo.V_API_WAREHOUSE AS
SELECT
	iwh.default_name 	iwh_name,
	iwh.oid			iwh_id,
	iwh.dt_on_or_after	start_date,
	iwh.dt_before		end_date
FROM
	wos_all 			iwh
WHERE
	iwh.obj_typ='$IWH'
AND   iwh.dt_on_or_after <= getdate()
AND   iwh.dt_before > getdate()

