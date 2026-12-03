
CREATE VIEW [amlg].[L01] --WITH SCHEMABINDING
AS

SELECT DISTINCT L01,L01_Description
FROM amlg.dimLedgerCode
WHERE L01_Description <> 'Dummy Record for Risk Margin'
UNION ALL 
SELECT 'PRE-L01 DIMENSION', 'Period prior to creation of L01 Dimension'


