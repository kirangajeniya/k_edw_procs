
CREATE VIEW dbo.VW_LOOKUP_PAYMENT_BY_TAXID
AS

SELECT Code
,TaxID
,[Report Name]
,Frequency
,[Email Outputs]
,LastChgUserName
FROM MDS.mdm.Payment_By_TaxID




