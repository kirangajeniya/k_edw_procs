-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY_updated_columns



CREATE PROCEDURE dbo.usp_update_RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY_updated_columns
AS
BEGIN
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 

	WITH qry AS (
	SELECT h.*, c.name, c.column_id, CEILING((c.column_id) / 8.) - 1 as grp, c.column_id - (CEILING((c.column_id) / 8.) - 1) * 8 AS col_grp,
			CAST(SUBSTRING(h.[updated_mask], CEILING((c.column_id) / 8.), 1) AS INT) AS ByteMsk
	  FROM sys.all_columns c
			CROSS JOIN WHSUSR.RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY h
	 WHERE c.object_id = object_id('WHSUSR.RS_DIRECT_UNDERWRITING_OUT')
	)
	UPDATE a
	   SET updated_columns = ',' + q.updated_columns + ','
	  FROM WHSUSR.RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY a
			JOIN (
				SELECT q.[FDR_AuditNumber], q.[update_datetime], STRING_AGG(q.name, ',') WITHIN GROUP (ORDER BY grp, col_grp) AS updated_columns
				  FROM qry q
				 WHERE POWER(2, q.col_grp - 1) & ByteMsk > 0
				 GROUP BY q.[FDR_AuditNumber], q.[update_datetime]
			) q ON a.[FDR_AuditNumber] = q.[FDR_AuditNumber] AND a.[update_datetime] = q.[update_datetime]
	 WHERE a.updated_columns IS NULL AND a.updated_mask IS NOT NULL
END