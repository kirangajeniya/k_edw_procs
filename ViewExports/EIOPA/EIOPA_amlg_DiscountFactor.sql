
CREATE VIEW [amlg].[DiscountFactor] 
AS

SELECT  [DiscountFactorKey],
	    [JurisdictionKey],
		[DiscountFactor],
		[IsCurrent]
FROM amlg.dimDiscountFactor
