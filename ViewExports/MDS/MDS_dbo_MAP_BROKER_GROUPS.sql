



CREATE VIEW [dbo].[MAP_BROKER_GROUPS]
AS

SELECT [Broker Legal Name] = [Name]
      ,[BrokerCode] = [Code]
      ,[MasterBrokerGroup] = [Broker Group_Name]
      ,[BGCode] = [Broker Group_Code]
      ,[BrokerGroupRegion] = [Broker Group_Name] + ' ' + [Region_Name]
      ,[RBGCode] = [Broker Group_Code] + [Region_Code]
  FROM [MDS].[mdm].[Broker]
  


