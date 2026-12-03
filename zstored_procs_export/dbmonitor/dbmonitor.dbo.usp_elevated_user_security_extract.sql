-- Database: dbmonitor
-- Schema: dbo
-- Procedure: usp_elevated_user_security_extract


CREATE PROCEDURE usp_elevated_user_security_extract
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

if not exists (select 1 from sysobjects where name = 'aud_user_security_extract')

create table aud_user_security_extract
(
Sampledate DATETIME,
Privilege varchar(90),
ServerName varchar(90),
databasename varchar(90),
usertype varchar(90),
groupname varchar(90),
username varchar(90)
);

truncate table aud_user_security_extract;

-- show all SYSADMIN logins
INSERT INTO aud_user_security_extract
SELECT getdate() as sampledate
, 'SYSADMIN' privilege
, @@SERVERNAME servername
, '*' databasename
, usertype = 
  CASE WHEN isntuser = 1 then 'USER'
       WHEN isntgroup = 1 then 'GROUP'
  END 
, groupname = 
  CASE WHEN isntuser = 1 then 'n/a' 
       when isntgroup = 1 then name
  END 
, [name] as username
 FROM syslogins
where sysadmin = 1
  and denylogin = 0
  and hasaccess = 1
  and name not like 'NT %'
  and (isntuser = 1 OR isntgroup = 1)


-- show all DATABASE privileged users (db_owner and db_ddladmin)
EXEC sp_msforeachdb N' USE [?] ;
INSERT INTO dbmonitor.dbo.aud_user_security_extract
SELECT getdate() as sampledate
, dp1.name privilege
, @@SERVERNAME servername
, ''?'' databasename
, usertype = 
   CASE dp2.type 
   WHEN ''S'' THEN ''USER''
   WHEN ''U'' THEN ''USER''
   WHEN ''G'' THEN ''GROUP''
   ELSE DP2.TYPE
   END
, groupname = 
   CASE dp2.type 
   WHEN ''S'' THEN ''n/a''
   WHEN ''U'' THEN ''n/a''
   WHEN ''G'' THEN DP2.name
   ELSE ''N/A''
   END
, DP2.name as username
 FROM sys.database_role_members AS DRM  
 RIGHT OUTER JOIN sys.database_principals AS DP1  
   ON DRM.role_principal_id = DP1.principal_id  
 LEFT OUTER JOIN sys.database_principals AS DP2  
   ON DRM.member_principal_id = DP2.principal_id  
WHERE DP1.type = ''R''
  and DP1.name in ( ''db_owner'', ''db_ddladmin'')
  and DP2.name is not null
  and dp2.type not in (''R'')
  AND DP2.PRINCIPAL_ID != 1
ORDER BY DP1.name;  '


--select * from aud_user_security_extract
