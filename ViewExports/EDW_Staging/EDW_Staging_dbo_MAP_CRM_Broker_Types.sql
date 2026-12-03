
CREATE VIEW [dbo].[MAP_CRM_Broker_Types]
AS

SELECT [Broker_Code] = [Code]
      ,[BrokerType] = [Broker Type_Name]
  FROM [MDS].[mdm].[Broker]
WHERE NOT [Broker Type_Name] IS NULL
  



