CREATE VIEW [admin].[EtlSsisConfiguration]     
AS

SELECT  DISTINCT ConfigurationFilter ,
        ConfiguredValue ,
        PackagePath ,
        ConfiguredValueType 
From admin.EtlSsisConfigurations c
INNER JOIN support.server_domain sd ON c.DOMAIN = sd.DOMAIN 


