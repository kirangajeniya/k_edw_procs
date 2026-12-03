
CREATE VIEW dbo.map_broker_zone_city 
AS
SELECT CONVERT(nvarchar(255), [Business Development Area_Name]) ProductionRegion,
		CONVERT(nvarchar(255), [US State_Name]) BrokerState,
		CONVERT(nvarchar(255), [Name]) BrokerAddressLine3
FROM  [MDS].[mdm].[City]
