-- Database: dbmonitor
-- Schema: dbo
-- Procedure: usp_securityextract


CREATE PROCEDURE usp_securityextract
AS 

/*
 *	Name:			usp_securityextract
 *	Author:			Steve Tevault
 *	Date:			2021-04-05
 *	Description:	Extract elevated database security for sailpoint review
 *	Revision:		1.0
 *
 */

    SET NOCOUNT ON

truncate table dbmonitor.dbo.aud_securityextract

INSERT into dbmonitor.dbo.aud_securityextract
 (extractdate, privilege, servername, databasename, usertype, name, original_name)
   SELECT extractdate = GETDATE()
		, privilege = 'sysadmin'
		, servername = @@SERVERNAME
		, databasename = '*'
		, usertype = CASE WHEN isntuser = 1 THEN 'USER'
						WHEN isntgroup = 1 THEN 'GROUP' END
        , name = replace(name,'AWACGBL\','')  
        , original_name = name
      FROM syslogins
    where denylogin = 0
      and hasaccess = 1
      and sysadmin = 1
      and name not like 'NT %'
      and ((isntuser = 1  AND name not like 'NT %') 
        or (isntgroup = 1 and name like 'AWACGBL\%'))

exec sp_msforeachdb N'USE ?;
INSERT into dbmonitor.dbo.aud_securityextract
 (extractdate, privilege, servername, databasename, usertype, name, original_name)
SELECT extractdate = GETDATE()
		  , privilege = role.name 
          , servername = @@SERVERNAME
          , databasename = ''?''
          , usertype = CASE
                         WHEN mbr.type = ''G'' THEN ''GROUP'' 
                         WHEN mbr.type = ''U'' THEN ''USER'' 
                         WHEN mbr.type = ''S'' THEN ''SQLUSER'' 
                         END
          , name = replace(mbr.name,''AWACGBL\'','''')
          , original_name = mbr.name
       FROM sys.database_role_members AS DRM  
          RIGHT OUTER JOIN sys.database_principals AS role
             ON DRM.role_principal_id = role.principal_id  
           LEFT OUTER JOIN sys.database_principals AS mbr  
             ON DRM.member_principal_id = mbr.principal_id  
      WHERE role.type = ''R''
        and role.name in ( ''db_owner'', ''db_ddladmin'')
        AND mbr.PRINCIPAL_ID != 1
        and mbr.type in (''G'',''U'',''S'')
        and (mbr.type in (''U'',''S'')
             OR 
	  	     (mbr.type = ''G'' AND mbr.name like (''AWACGBL\%'')))'

--exec usp_securityextract
--select * from dbmonitor.dbo.aud_securityextract 


