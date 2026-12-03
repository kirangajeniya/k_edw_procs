
CREATE   VIEW assumed.v_UncodedDimensions
AS
	SELECT StartDate, EndDate, TableName = 'FactUnderwriting', Actions = 'uncoded found', EntityName = ISNULL(UncodedDescription,'Unknown'), RowsCount=COUNT(*) 
	  FROM EDW_Staging.assumed.FactUnderwritingUncoded	WITH (NOLOCK)
	 GROUP BY StartDate, EndDate, ISNULL(UncodedDescription,'Unknown')
	 UNION ALL
	SELECT StartDate, EndDate, Table_Name = 'FactClaim', Actions = 'uncoded found', EntityName = ISNULL(UncodedDescription,'Unknown'), RowsCount=COUNT(*) 
	  FROM EDW_Staging.assumed.FactClaimUncoded		WITH (NOLOCK)
	 GROUP BY StartDate, EndDate, ISNULL(UncodedDescription,'Unknown')

