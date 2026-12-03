
CREATE VIEW [dbo].[map_broker_zone]
AS

SELECT [DomicileState] = [Code]
      ,[BrokerZone] = [Business Development Area_Name]
  FROM [MDS].[mdm].[US_State]
  



