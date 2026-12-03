
CREATE VIEW [dbo].[VW_POLICY_SOURCE]
AS

Select 	* ,PolicySource COLLATE SQL_Latin1_General_CP1_CI_AS [PolicySource2] 
From 
	[EDW_PREPROD].DBO.LOOKUP_POLICY_SOURCE as LOOKUP_POLICY_SOURCE
union 
select 'SUN GL','SUN GL'
UNION SELECT 'Procede' , 'Procede' 
UNION SELECT 'ZZZ' , 'ZZZ'
UNION SELECT 'PREMIUM','PREMIUM'
            
            
            
            
