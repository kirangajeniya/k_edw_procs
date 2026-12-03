
CREATE VIEW dbo.vw_DataImportRowCount
AS
SELECT
	src.TableName,
	src.Result as SrcRowCount,
	dest.Result as DestRowCount
FROM
	audit.DataImportRowCount src
INNER JOIN audit.DataImportRowCount dest
	ON src.LogID = dest.LogID
	AND src.TableName = dest.TableName
	AND src.Type = 'Source'
	AND dest.Type = 'Destination'
WHERE src.LogID = 
	(SELECT MAX(LogID) FROM audit.DataImportRowCount)

