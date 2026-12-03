-- Database: dbmonitor
-- Schema: dbo
-- Procedure: usp_elevated_group_security_extract


CREATE PROCEDURE usp_elevated_group_security_extract
AS 

/*
 *	Name:			usp_elevated_security_extract
 *	Author:			Steve Tevault
 *	Date:			2021-04-01
 *	Description:	Extract elevated security data for sailpoint review
 *	Revision:		1.0
 *
 */

    SET NOCOUNT ON

create table ##aud_group_security_extract
(
entitlement varchar(90),
username varchar(90)
)

-- show all SYSADMIN logins
INSERT INTO ##aud_group_security_extract
SELECT 
 'sysadmin' entitlement
, [name] as username
 FROM syslogins
where sysadmin = 1
  and denylogin = 0
  and hasaccess = 1
  and name not like 'NT %'
  and isntgroup = 1


-- show all DATABASE privileged users (db_owner and db_ddladmin)
EXEC sp_msforeachdb N' USE [?] ;
INSERT INTO ##aud_group_security_extract
SELECT 
 dp1.name + '':?'' databasename
, DP2.name as username
 FROM sys.database_role_members AS DRM  
 RIGHT OUTER JOIN sys.database_principals AS DP1  
   ON DRM.role_principal_id = DP1.principal_id  
 LEFT OUTER JOIN sys.database_principals AS DP2  
   ON DRM.member_principal_id = DP2.principal_id  
WHERE DP1.type = ''R''
  and DP1.name in ( ''db_owner'', ''db_ddladmin'')
  and DP2.name is not null
  and dp2.type = ''G''
  AND DP2.PRINCIPAL_ID != 1
ORDER BY DP1.name;  '


select * from ##aud_group_security_extract


drop table ##aud_group_security_extract


