
CREATE   VIEW assumed.v_ReversalDetails
AS
	SELECT FactCreatedDate, TableName, Actions = 'changed', EntityName, RowsCount =COUNT(*) 
	  FROM EDW_PREPROD.assumed.ReversalDetails	WITH (NOLOCK)
	 WHERE FactID_OLD IS NOT NULL AND FactID_NEW IS NOT NULL--EntityName NOT LIKE '%SUMMABLE%'
	 GROUP BY FactCreatedDate, TableName, EntityName
	 UNION ALL
	SELECT FactCreatedDate, TableName, Actions = 'reversed', EntityName, RowsCount =COUNT(*) 
	  FROM EDW_PREPROD.assumed.ReversalDetails	WITH (NOLOCK)
	 WHERE FactID_OLD IS NOT NULL AND FactID_NEW IS NULL	--EntityName LIKE '%SUMMABLE%'
	 GROUP BY FactCreatedDate, TableName, EntityName

