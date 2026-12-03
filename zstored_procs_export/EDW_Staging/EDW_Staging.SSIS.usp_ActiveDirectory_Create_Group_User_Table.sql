-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_ActiveDirectory_Create_Group_User_Table



CREATE PROCEDURE SSIS.usp_ActiveDirectory_Create_Group_User_Table (@strDC AS NVARCHAR(250))
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_ActiveDirectory_Create_Group_User_Table


			 11/13/2009 rmotiani
			12/28/12	rmm			proc template
			2/8/13		rmm			removed EAS group, causing extraction issues
  **		  04/22/15	Robert Mc Gonigle  Updated to allow for new RSA groups.
	**                                   AccuRev #1386. INC0201699, CCB #5034.
  **		  04/24/15	Robert Mc Gonigle  Updated to allow for more new RSA groups.
	**                                   AccuRev #1390. INC0202340, CCB #5054.
	******************************************************************************/

    SET NOCOUNT ON

   
	   DECLARE  @chvAlphaChars   VARCHAR(60),  
			 @chvSearch       VARCHAR(10),  
			 @chvSearchLevel1 VARCHAR(1),  
			 @chvSearchLevel2 VARCHAR(1),  
			 @chvSearchLevel3 VARCHAR(1),  
			 @intcountLevel1  INT,  
			 @intcountLevel2  INT,  
			 @intcountLevel3  INT,  
			 @intRowCount     INT,  
			 @strSQL          NVARCHAR(4000),  
			 @strADSISQL      NVARCHAR(4000),  
	   @Login     VARBINARY(85),  
	   @CN     VARCHAR(512),  
	   @CT     INT,  
	   @ADRoot    VARCHAR(255),
	   @vsPrintMessage NVARCHAR(2000)=''  
	  
	  
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		



  

  

  
IF EXISTS (SELECT *  
     FROM   TEMPDB.DBO.SYSOBJECTS  
     WHERE  ID = OBJECT_ID('tempdb.dbo.#LDAP_AD_V2_Users'))  
  DROP TABLE #LDAP_AD_V2_USERS  
    
CREATE TABLE [DBO].[#LDAP_AD_V2_USERS] (  
  [ROW_ID]          [INT]   IDENTITY ( 1,1 )   NOT NULL,  
  [SID]             [VARBINARY](85)   NULL,  
  [SAMACCOUNTNAME]  [NVARCHAR](256)   NULL,  
  [CN]              [NVARCHAR](256)   NULL,  
  [SN]              [NVARCHAR](256)   NULL,  
  [DISPLAYNAME]     [NVARCHAR](256)   NULL,  
  [GIVENNAME]       [NVARCHAR](256)   NULL,  
  [TELEPHONENUMBER] [NVARCHAR](256)   NULL,  
  [ADSPATH]         [NVARCHAR](256)   NULL,  
  [HOMEDIRECTORY]   [NVARCHAR](256)   NULL,  
  [MAIL]            [NVARCHAR](256)   NULL,  
  [MEMBEROF]        [NVARCHAR](256)   NULL,  
  [PRIMARYGROUPID]  [INT],  
  [CREATETIMESTAMP] DATETIME)  
ON [PRIMARY]  
  
IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#LDAP_AD_V2_Groups'))  
     DROP TABLE #LDAP_AD_V2_GROUPS  
    
CREATE TABLE [DBO].[#LDAP_AD_V2_GROUPS] (  
  [ID]          [INT]   IDENTITY ( 1,1 )   NOT NULL,  
  [LOGIN]       [VARCHAR](512)   NULL,  
  [EMAIL]       [VARCHAR](255)   NULL,  
  [ACCTNAME]    [VARCHAR](512)   NULL,  
  [DISTNAME]    [VARCHAR](512)   NULL,  
  [CREATEDDATE] [DATETIME]   NULL,  
  [CHANGEDDATE] [DATETIME]   NULL,  
  [MGR]         [VARCHAR](512)   NULL,  
  [SID]         [VARBINARY](85)  NULL)  
ON [PRIMARY]  
  
IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#LDAP_AD_V2_UserGroups'))  
     DROP TABLE #LDAP_AD_V2_USERGROUPS  
    
CREATE TABLE [DBO].[#LDAP_AD_V2_USERGROUPS] (  
  [USERLOGIN]  [VARBINARY](85)   NOT NULL,  
  [GROUPLOGIN] [VARBINARY](85)   NULL)  
ON [PRIMARY]  
  
-- POPULATION OF USERS  
  
-- Search letters to cycle through               
-- any chars, but the first char must be a space  
SET @chvAlphaChars = ' ABCDEFGHIJKLMNOPQRSTUVWXYZ.-_`0123456789'  
SET NOCOUNT ON  
  
-- start on non space char  
SET @intcountLevel1 = 2  
-- first level loop  
WHILE @intcountLevel1 <= LEN(@chvAlphaChars)  
  BEGIN  
    -- get first level char  
    SET @chvSearchLevel1 = SUBSTRING(@chvAlphaChars,@intcountLevel1,1)                             
    -- reset start on space  
    SET @intcountLevel2 = 1                            
    -- second level loop  
    WHILE @intcountLevel2 <= LEN(@chvAlphaChars)  
      BEGIN  
        -- reset start on space  
        SET @intcountLevel3 = 1  
        -- third level loop  
        WHILE @intcountLevel3 <= LEN(@chvAlphaChars)  
          BEGIN  
            -- setup the string to search for. By using the trim function we can form each level depending on no records  
            -- eg A 99, B 1000 > BA 9, BB 20 etc  
            -- trim the spaces forming just A, B, C ; AA, AB for search etc  
            SET @chvSearchLevel1 = SUBSTRING(@chvAlphaChars,@intcountLevel1,1)  
            SET @chvSearchLevel2 = RTRIM(SUBSTRING(@chvAlphaChars,@intcountLevel2,1))  
            SET @chvSearchLevel3 = RTRIM(SUBSTRING(@chvAlphaChars,@intcountLevel3,1))  
   SET @chvSearch = @chvSearchLevel1 + @chvSearchLevel2 + @chvSearchLevel3  
            SET @strADSISQL = 'select objectSid,cn,sn,displayName, sAMAccountName, givenName, telephoneNumber, adspath,  homedirectory, mail, primarygroupid, createTimeStamp '   
       + CHAR(13) + 'from  ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'where objectCategory = ''''Person''''  '   
       + CHAR(13) + 'and   objectClass = ''''user'''' '   
       + CHAR(13) + 'and   sAMAccountName = ''''' + @chvSearch + '*'''' '                                                                                                                                                                                                                                                                                                                                                                                                        
            SET @strSQL = 'insert into #LDAP_AD_V2_Users (sid,cn,sn,displayName, sAMAccountName, givenName, telephoneNumber, adspath,  homedirectory, mail, primarygroupid, createTimeStamp) '   
       + CHAR(13) + 'select objectSid,cn,sn,displayName, sAMAccountName, givenName, telephoneNumber, adspath,  homedirectory, mail, primarygroupid, createTimeStamp '   
       + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
       + CHAR(13) + 'order by sAMAccountName'  
              
            EXEC SP_EXECUTESQL @strSQL  
                
            SET @intRowCount = @@ROWCOUNT  
                                 
            -- prints what string is being searched for : no of inserts  
            -- PRINT @chvSearch + ' : ' + CONVERT(VARCHAR,@intRowCount)  
              
            -- if searched on @chvSearchLevel1 and under 1000 then everything is fine so skip search2 to next search1 eg A > B  
            IF @intRowCount < 1000  
               AND @chvSearchLevel2 = ''  
              SET @intcountLevel2 = @intcountLevel2 + 100  
                                                        
            -- if searched on @chvSearchLevel2 and under 1000 then everything is fine so skip to next search2 eg AA > AB  
            IF @intRowCount < 1000  
               AND @chvSearchLevel3 = ''  
              SET @intcountLevel3 = @intcountLevel3 + 100  
                                                        
            -- else over 1000 so increment third level  
            SET @intcountLevel3 = @intcountLevel3 + 1  
          END  
            
        -- increment next second level char  
        SET @intcountLevel2 = @intcountLevel2 + 1  
      END  
        
    -- increment next first level char  
    SET @intcountLevel1 = @intcountLevel1 + 1  
  END  
    
  
-- POPULATION OF GROUPS  
--
-- We need to break up the set of groups due an openquery/LDAP limitation on the number of rows that can be
-- returned, i.e. we can only get 1900 odd at a time.
--
-- GET ALL GROUPS WHERE THE NAME IS NOT LIKE GROUP
SET @strADSISQL = 'select objectSid, managedBy, whenChanged, whenCreated, distinguishedName, name, samAccountName, mail '   
       + CHAR(13) + 'FROM ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'WHERE objectCategory = ''''Group'''' and name <> ''''Group*''''  '  
                                                                                                                                                                                                                                                                                                                             
SET @strSQL  = 'insert into #LDAP_AD_V2_Groups (sid,mgr,changeddate,createddate,distname,acctname,email,login) '   
      + CHAR(13) + 'select objectSid,managedBy,whenChanged,whenCreated,distinguishedName,name,mail,samAccountName '   
      + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
      + CHAR(13) + 'order by sAMAccountName'
PRINT ( @strSQL )    
EXEC SP_EXECUTESQL @strSQL

-- GET ALL GROUPS WHERE THE NAME IS LIKE GROUP BUT EXCLUDE RSA GROUPS
SET @strADSISQL = 'select objectSid, managedBy, whenChanged, whenCreated, distinguishedName, name, samAccountName, mail '   
       + CHAR(13) + 'FROM ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'WHERE objectCategory = ''''Group'''' and name <> ''''Group-SG1-FS*'''' and name = ''''Group-A*'''' '  
                                                                                                                                                                                                                                                                                                                             
SET @strSQL  = 'insert into #LDAP_AD_V2_Groups (sid,mgr,changeddate,createddate,distname,acctname,email,login) '   
      + CHAR(13) + 'select objectSid,managedBy,whenChanged,whenCreated,distinguishedName,name,mail,samAccountName '   
      + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
      + CHAR(13) + 'order by sAMAccountName'  
PRINT ( @strSQL )    
EXEC SP_EXECUTESQL  @strSQL

SET @strADSISQL = 'select objectSid, managedBy, whenChanged, whenCreated, distinguishedName, name, samAccountName, mail '   
       + CHAR(13) + 'FROM ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'WHERE objectCategory = ''''Group'''' and name <> ''''Group-SG1-FS*'''' and name <> ''''Group-A*'''' and name = ''''Group*'''' '  
                                                                                                                                                                                                                                                                                                                             
SET @strSQL  = 'insert into #LDAP_AD_V2_Groups (sid,mgr,changeddate,createddate,distname,acctname,email,login) '   
      + CHAR(13) + 'select objectSid,managedBy,whenChanged,whenCreated,distinguishedName,name,mail,samAccountName '   
      + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
      + CHAR(13) + 'order by sAMAccountName'  
PRINT ( @strSQL )    
EXEC SP_EXECUTESQL  @strSQL  

--GET ALL RSA GROUPS LIKE 'Group-SG1-FS-R*'
SET @strADSISQL = 'select objectSid, managedBy, whenChanged, whenCreated, distinguishedName, name, samAccountName, mail '   
       + CHAR(13) + 'FROM ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'WHERE objectCategory = ''''Group'''' and name = ''''Group-SG1-FS-R*'''''  
                                                                                                                                                                                                                                                                                                                             
SET @strSQL  = 'insert into #LDAP_AD_V2_Groups (sid,mgr,changeddate,createddate,distname,acctname,email,login) '   
      + CHAR(13) + 'select objectSid,managedBy,whenChanged,whenCreated,distinguishedName,name,mail,samAccountName '   
      + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
      + CHAR(13) + 'order by sAMAccountName'  
PRINT ( @strSQL )      
EXEC SP_EXECUTESQL  @strSQL  

--GET ALL REMAINING RSA GROUPS NOT LIKE 'Group-SG1-FS-R*'
SET @strADSISQL = 'select objectSid, managedBy, whenChanged, whenCreated, distinguishedName, name, samAccountName, mail '   
       + CHAR(13) + 'FROM ''''LDAP://' + @strDC + '''''  '   
       + CHAR(13) + 'WHERE objectCategory = ''''Group'''' and name <> ''''Group-SG1-FS-R*'''' and name = ''''Group-SG1-FS*'''''  
                                                                                                                                                                                                                                                                                                                             
SET @strSQL  = 'insert into #LDAP_AD_V2_Groups (sid,mgr,changeddate,createddate,distname,acctname,email,login) '   
      + CHAR(13) + 'select objectSid,managedBy,whenChanged,whenCreated,distinguishedName,name,mail,samAccountName '   
      + CHAR(13) + 'from openquery(ADSI,''' + @strADSISQL + ''' ) '   
      + CHAR(13) + 'order by sAMAccountName'  
PRINT ( @strSQL )     
EXEC SP_EXECUTESQL  @strSQL  
   

DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-App-Zantaz-EAS-AllUsers%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-App-O365Active-Users%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-App-Duo-AWUsers%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%BDA_SQL_ADMIN%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%AWACServices%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-SG1-FS-Nick-Garrity-RW%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-Duo-Auth-VerifiedPush%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-Disclaimer-US%'
DELETE FROM #LDAP_AD_V2_GROUPS  WHERE DISTNAME LIKE '%Group-AWAC-App-AWCyberTraining%'

-- POPULATION OF USER > GROUPS RELATIONSHIP TABLE  
                   
IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#CT'))  
  DROP TABLE #CT  
    
-- Create a temporary table to hold AD user SID values  
CREATE TABLE #CT (CT VARBINARY(85))  
  
-- Declare and open a cursor to step through the list of Active Directory groups  
DECLARE CURGROUPS CURSOR  FOR  
SELECT   SID,  
         DISTNAME  
FROM     #LDAP_AD_V2_GROUPS  
ORDER BY LOGIN  
  
OPEN CURGROUPS  
  
FETCH NEXT FROM CURGROUPS  
INTO @Login,  
     @CN  
  
WHILE @@FETCH_STATUS = 0  
  BEGIN  
    -- Empty the temp table  
    TRUNCATE TABLE #CT  
      
    -- Build a SQL statement to insert the SID values directly from the linked server into the temp table
    
    --Note that the proc errors out if the group name contains an unmatched parenthesis.
    --To avoid this replace all parentheses in group names with: '\28' for '(', '\29' for ')'.
	PRINT (@CN)
    SET @strsql = 'INSERT #CT  
    SELECT *  
    FROM OPENQUERY (  
    ADSI,  
    ''SELECT objectSid  
    FROM ''''LDAP://' + @strDC + '''''    
    WHERE objectCategory = ''''User''''  
    AND memberof=''''' + REPLACE((REPLACE((REPLACE(@CN, '(', '\28')), ')', '\29')),'''','''''''''') + ''''''')'  
    PRINT ( @strSQL )    
   EXEC( @strsql)  
    
    -- Select the number of records inserted. If this value is less than 1000 then there is no need  
    -- to execute the OLE calls, and we simply copy the values into the correlation table.  
    SELECT @CT = COUNT(* )  
    FROM   #CT  

    --PRINT @ct      
    --PRINT @strsql  
      
    IF @CT <> 0  
      BEGIN  
        INSERT #LDAP_AD_V2_USERGROUPS  
              (USERLOGIN,  
               GROUPLOGIN)  
        SELECT CT,  
               @Login  
        FROM   #CT  
        WHERE  CT IS NOT NULL  
      END  
        
    FETCH NEXT FROM CURGROUPS  
    INTO @Login,  
         @CN  
  END  
    
CURSORERROR:  
CLOSE CURGROUPS  
DEALLOCATE CURGROUPS  
DROP TABLE #CT  
  
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'MAP_AD_USER_GROUP_CURR')
drop table EDW_PREPROD.dbo.MAP_AD_USER_GROUP_CURR

SELECT USERLOGIN AS UserLogIn,GROUPLOGIN AS GroupLogIn
INTO EDW_PREPROD.dbo.MAP_AD_USER_GROUP_CURR
FROM #LDAP_AD_V2_UserGroups ; 



-- use the MERGE statement to populate the target from the source
MERGE EDW_PREPROD.dbo.MAP_AD_USER_GROUP GROUPS -- target
USING EDW_PREPROD.dbo.MAP_AD_USER_GROUP_CURR GROUPS_CURR -- source
ON	GROUPS.UserLogIn = GROUPS_CURR.UserLogIn
AND GROUPS.GroupLogIn = GROUPS_CURR.GroupLogIn

WHEN MATCHED THEN 
UPDATE 
SET GROUPS.Deleted=0


WHEN NOT MATCHED BY TARGET 
THEN INSERT (
UserLogIn,
GroupLogIn
)

VALUES
(

GROUPS_CURR.UserLogIn,
GROUPS_CURR.GroupLogIn
)

WHEN NOT MATCHED BY SOURCE THEN
UPDATE 
SET GROUPS.Deleted=1

;




if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_AD_GROUPS_CURR')
drop table EDW_PREPROD.dbo.LOOKUP_AD_GROUPS_CURR

SELECT SID,[LOGIN] AS [LogIn],EMAIL AS Email,ACCTNAME AS [Name], 
DISTNAME AS DistName ,CONVERT(VARCHAR(4000),NULL) AS [Description],MGR AS Manager, CREATEDDATE AS CreatedDate,
CHANGEDDATE AS ModifiedDate
INTO EDW_PREPROD.dbo.LOOKUP_AD_GROUPS_CURR
FROM #LDAP_AD_V2_Groups; 


/****************************
Merge GROUPS and GROUPS_CURR Tables:
Update Delete flag accordingly
*****************************/

-- use the MERGE statement to populate the target from the source
MERGE EDW_PREPROD.dbo.LOOKUP_AD_GROUPS GROUPS -- target
USING EDW_PREPROD.dbo.LOOKUP_AD_GROUPS_CURR GROUPS_CURR -- source
ON GROUPS.SID = GROUPS_CURR.SID
WHEN MATCHED THEN 
UPDATE 
SET GROUPS.LogIn = GROUPS_CURR.LogIn,
GROUPS.Email = GROUPS_CURR.Email,
GROUPS.Name = GROUPS_CURR.Name,
GROUPS.DistName = GROUPS_CURR.DistName,
GROUPS.Description = GROUPS_CURR.Description,
GROUPS.Deleted=0



WHEN NOT MATCHED BY TARGET 
THEN INSERT (
SID,
LogIn,
Email,
Name,
DistName,
Description,
Manager,
CreatedDate,
ModifiedDate
)

VALUES
(

GROUPS_CURR.SID,
GROUPS_CURR.LogIn,
GROUPS_CURR.Email,
GROUPS_CURR.Name,
GROUPS_CURR.DistName,
GROUPS_CURR.Description,
GROUPS_CURR.Manager,
GROUPS_CURR.CreatedDate,
GROUPS_CURR.ModifiedDate
)


WHEN NOT MATCHED BY SOURCE THEN

UPDATE 
SET GROUPS.Deleted=1

;










						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH
    	
