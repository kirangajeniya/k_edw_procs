
--------------------------------------------------------------------------------
-- View: dbo.MAP_BROKER_GROUPS
--------------------------------------------------------------------------------
-- ????-??-?? ?????????? Created
-- 2022-05-03 ststeedman SD-186748 Changes to MDS Required - Fairfax Parent Group
--------------------------------------------------------------------------------
CREATE VIEW [dbo].[MAP_BROKER_GROUPS]
AS

  SELECT [Broker Legal Name] = [Name]
      , [BrokerCode] = [Code]
      , [MasterBrokerGroup] = [Broker Group_Name]
      , [BrokerGroupRegion] =	CASE 
								WHEN [Broker Group_Name] = [Region_Name] 
								THEN [Broker Group_Name]
								ELSE [Broker Group_Name] + ' ' + [Region_Name]
								END
      , [BGCode] = [Broker Group_Code]
      , [RBGCode] = [Broker Group_Code] + [Region_Code]
      , [FairfaxParentGroupName] = [Fairfax Parent Group_Name]
  FROM [MDS].[mdm].[Broker];

