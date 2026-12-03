-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_ActiveDirectory_Create_Tables



CREATE PROCEDURE [SSIS].[usp_ActiveDirectory_Create_Tables]
AS 
/*****************************************************************************
	**		Name:	SSIS.usp_ActiveDirectory_Create_Tables


		* Purpose:	Truncates table referred in admin.DataImportSQLTables
		*              

		06/02/2009 rmotiani
		12/28/12	rmm			proc template
		20-Jun-2014	tq			add logic to flag disabled users as deleted so they do not show in intranet search
		03-Sep-2014	tq			add logic to ensure resilvers is not deleted as part of resource deletions
		03-Oct-2015	tq			add logic to delete dept = resource
		03-Mar-2015	tq			add specific table to manage deletes EDW_Staging.dbo.MAP_AD_USERS_ToDelete
		27-May-2015	tq			add logic to handle RSA sub OU users
		20-Aug-2015	tq			revise logic to handle RSA sub OU users
		30-Jun-2020 EL			Update to include Vault users
		18-Mar-2021 CD			SD-142881: Update to include Global Service Account AWACGBL/SPSOWNER
		27-Sep-2021 SAS         SD-148572: Update to include Vault users: crdorville, brhewlett, apesterhuizen, amlockwood, defranks, grcollins, jadisimone
		18-May-2922 EL			SD-189698: Update to include Global Service Account AWACGBL/srv-sharedservices
		06-Jul-2022				SD-198859: Removing Vault users
	******************************************************************************/

    SET NOCOUNT ON

    DECLARE @vsLocation AS VARCHAR(250) ,
        @vsADSISQL AS VARCHAR(4000) ,
        @vsDC AS VARCHAR(250) ,
        @vsSQL AS VARCHAR(MAX) ,
        @vsPrintMessage NVARCHAR(2000)= '' ,
        @vsServerName AS VARCHAR(250)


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

	DECLARE @subOU AS VARCHAR(250) 
    
	SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


    SET @vsLocation = ''
	SET @subOU = ''

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        DECLARE location_cursor CURSOR
        FOR
		
            SELECT  LocationName
            FROM    ETL.admin.ActiveDirectoryLocations
            WHERE   Active = 1
      
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
		--TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR_VAULT
		

        OPEN location_cursor
        FETCH NEXT FROM location_cursor INTO @vsLocation


        WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @vsDC = 'LDAP://OU=' + @vsLocation + ' ,DC=awacgbl,DC=com' 
		
                SET @vsADSISQL = 'SELECT objectSID,adspath, mail, homephone,mobile, title, department, company, manager, physicalDeliveryOfficeName, ipphone, displayName, sAMAccountName, givenName, telephoneNumber, facsimileTelephoneNumber, userAccountControl,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,sn,extensionAttribute10  '
                    + CHAR(13) + 'from  ''''' + @vsDC + ''''''
                    + ' WHERE objectCategory = ''''Person'''' AND objectClass= ''''user'''''   
         

                SET @vsSQL = 'INSERT INTO EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR(SID,Adspath,Location,DisplayName,Surname,GivenName,Title,Department,Company,Office,Email,NetworkID,TelephoneNumber,Mobile,InternalPhone,FaxNumber,EmployeeID,JobTitle,JobTitleAbbreviated,CostCenter,PersonalTitle,AccountDisabled,manager_adspath,extensionAttribute10) '
                    + CHAR(13)
                    + 'Select objectSID AS SID ,adspath,''@vsLocation'' as Location, displayName, sn as Surname, givenName, title, department, company, physicalDeliveryOfficeName as Office, mail as email, sAMAccountName as networkid, telephoneNumber, mobile,  ipphone as internalphone, facsimileTelephoneNumber as faxnumber,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,CASE userAccountControl & 2 WHEN 0 then 0 else 1 end as accountdisabled,manager,extensionAttribute10 '
                    + CHAR(13) + 'from openquery(ADSI,''' + @vsADSISQL
                    + ''' )'   
                SET @vsSQL = REPLACE(@vsSQL, '@vsLocation', @vsLocation)
  
                PRINT ( @vsSQL )
                EXEC (@vsSQL)
                FETCH NEXT FROM location_cursor INTO @vsLocation
            END

        CLOSE location_cursor
        DEALLOCATE location_cursor

		-- RSA handled here
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR_RSA
		-- Singapore
        SET @vsLocation = 'HK and SG'
        SET @subOU = 'Singapore'

        SET @vsDC = 'LDAP://OU=' + @SubOU + ' ,OU=' + @vsLocation
            + ' ,DC=awacgbl,DC=com' 
		
        SET @vsADSISQL = 'SELECT objectSID,adspath, mail, homephone,mobile, title, department, company, manager, physicalDeliveryOfficeName, ipphone, displayName, sAMAccountName, givenName, telephoneNumber, facsimileTelephoneNumber, userAccountControl,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,sn,extensionAttribute10  '
            + CHAR(13) + 'from  ''''' + @vsDC + ''''''
            + ' WHERE objectCategory = ''''Person'''' AND objectClass= ''''user'''''   
         

        SET @vsSQL = 'INSERT INTO EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR_RSA(SID,Adspath,Location,DisplayName,Surname,GivenName,Title,Department,Company,Office,Email,NetworkID,TelephoneNumber,Mobile,InternalPhone,FaxNumber,EmployeeID,JobTitle,JobTitleAbbreviated,CostCenter,PersonalTitle,AccountDisabled,manager_adspath,extensionAttribute10) '
            + CHAR(13)
            + 'Select objectSID AS SID ,adspath,''Singapore'' as Location, displayName, sn as Surname, givenName, title, department, company, physicalDeliveryOfficeName as Office, mail as email, sAMAccountName as networkid, telephoneNumber, mobile,  ipphone as internalphone, facsimileTelephoneNumber as faxnumber,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,CASE userAccountControl & 2 WHEN 0 then 0 else 1 end as accountdisabled,manager,extensionAttribute10 '
            + CHAR(13) + 'from openquery(ADSI,''' + @vsADSISQL + ''' )'   
        SET @vsSQL = REPLACE(@vsSQL, '@vsLocation', @vsLocation)
  
        PRINT ( @vsSQL )
        EXEC (@vsSQL)

		-- RSA handled here
		-- Hong Kong
        SET @vsLocation = 'HK and SG'
        SET @subOU = 'Hong Kong'

        SET @vsDC = 'LDAP://OU=' + @SubOU + ' ,OU=' + @vsLocation
            + ' ,DC=awacgbl,DC=com' 
		
        SET @vsADSISQL = 'SELECT objectSID,adspath, mail, homephone,mobile, title, department, company, manager, physicalDeliveryOfficeName, ipphone, displayName, sAMAccountName, givenName, telephoneNumber, facsimileTelephoneNumber, userAccountControl,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,sn,extensionAttribute10  '
            + CHAR(13) + 'from  ''''' + @vsDC + ''''''
            + ' WHERE objectCategory = ''''Person'''' AND objectClass= ''''user'''''   
         

        SET @vsSQL = 'INSERT INTO EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR_RSA(SID,Adspath,Location,DisplayName,Surname,GivenName,Title,Department,Company,Office,Email,NetworkID,TelephoneNumber,Mobile,InternalPhone,FaxNumber,EmployeeID,JobTitle,JobTitleAbbreviated,CostCenter,PersonalTitle,AccountDisabled,manager_adspath,extensionAttribute10) '
            + CHAR(13)
            + 'Select objectSID AS SID ,adspath,''Hong Kong'' as Location, displayName, sn as Surname, givenName, title, department, company, physicalDeliveryOfficeName as Office, mail as email, sAMAccountName as networkid, telephoneNumber, mobile,  ipphone as internalphone, facsimileTelephoneNumber as faxnumber,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,CASE userAccountControl & 2 WHEN 0 then 0 else 1 end as accountdisabled,manager,extensionAttribute10 '
            + CHAR(13) + 'from openquery(ADSI,''' + @vsADSISQL + ''' )'   
        SET @vsSQL = REPLACE(@vsSQL, '@vsLocation', @vsLocation)
  
        PRINT ( @vsSQL )
        EXEC (@vsSQL)

	
		-- SD-142881: Global Service Account users handled here. 
		-- As these are only one location, they can be handled in one Insert and are not required in the above cursor section
		-- To add another globaly service account add the name to WHERE displayname IN ()
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
                ( SID ,
                  Adspath ,
                  Location ,
                  DisplayName ,
                  Surname ,
                  GivenName ,
                  Title ,
                  Department ,
                  Company ,
                  Office ,
                  Email ,
                  NetworkID ,
                  TelephoneNumber ,
                  Mobile ,
                  InternalPhone ,
                  FaxNumber ,
                  EmployeeID ,
                  JobTitle ,
                  JobTitleAbbreviated ,
                  CostCenter ,
                  PersonalTitle ,
                  AccountDisabled,
                  manager_adspath,extensionAttribute10
                )
                SELECT  objectSID AS SID ,
                        adspath ,
                        'Global Service Accounts and Groups' AS Location ,
                        displayName ,
                        sn AS Surname ,
                        givenName ,
                        title ,
                        department ,
                        company ,
                        physicalDeliveryOfficeName AS Office ,
                        mail AS email ,
                        sAMAccountName AS networkid ,
                        telephoneNumber ,
                        mobile ,
                        ipphone AS internalphone ,
                        facsimileTelephoneNumber AS faxnumber ,
                        employeeID ,
                        jobTitle ,
                        jobTitleAbbreviated ,
                        costCenter ,
                        personalTitle ,
                        CASE userAccountControl & 2
                          WHEN 0 THEN 0
                          ELSE 1
                        END AS accountdisabled,
                        manager,extensionAttribute10
                FROM    OPENQUERY(ADSI,
                                  'SELECT objectSID,adspath, mail, homephone,mobile, title, department, company, manager, physicalDeliveryOfficeName, ipphone, displayName, sAMAccountName, givenName, telephoneNumber, facsimileTelephoneNumber, userAccountControl,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,sn ,extensionAttribute10 
								   FROM  ''LDAP://OU=Global Service Accounts and Groups,DC=awacgbl,DC=com'' 
								   WHERE objectCategory = ''Person'' AND objectClass= ''User''')
				WHERE displayname IN ('SPSOwner','SPSOwner Test','srv-sharedservices','srv-CatModeling','srv-CatModeling-uat')

		-- Consultants handled here
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
                ( SID ,
                  Adspath ,
                  Location ,
                  DisplayName ,
                  Surname ,
                  GivenName ,
                  Title ,
                  Department ,
                  Company ,
                  Office ,
                  Email ,
                  NetworkID ,
                  TelephoneNumber ,
                  Mobile ,
                  InternalPhone ,
                  FaxNumber ,
                  EmployeeID ,
                  JobTitle ,
                  JobTitleAbbreviated ,
                  CostCenter ,
                  PersonalTitle ,
                  AccountDisabled,
                  manager_adspath,extensionAttribute10
                )
                SELECT  objectSID AS SID ,
                        adspath ,
                        'Consultants' AS Location ,
                        displayName ,
                        sn AS Surname ,
                        givenName ,
                        title ,
                        department ,
                        company ,
                        physicalDeliveryOfficeName AS Office ,
                        mail AS email ,
                        sAMAccountName AS networkid ,
                        telephoneNumber ,
                        mobile ,
                        ipphone AS internalphone ,
                        facsimileTelephoneNumber AS faxnumber ,
                        employeeID ,
                        jobTitle ,
                        jobTitleAbbreviated ,
                        costCenter ,
                        personalTitle ,
                        CASE userAccountControl & 2
                          WHEN 0 THEN 0
                          ELSE 1
                        END AS accountdisabled,
                        manager,extensionAttribute10
                FROM    OPENQUERY(ADSI,
                                  'SELECT objectSID,adspath, mail, homephone,mobile, title, department, company, manager, physicalDeliveryOfficeName, ipphone, displayName, sAMAccountName, givenName, telephoneNumber, facsimileTelephoneNumber, userAccountControl,employeeID,jobTitle,jobTitleAbbreviated,costCenter,personalTitle,sn  ,extensionAttribute10
from  ''LDAP://OU=Consultants ,DC=awacgbl,DC=com'' WHERE objectCategory = ''Person'' AND objectClass= ''user''')
        IF @@SERVERNAME LIKE 'AWNJP%'---delete only in PROD per Guido
            BEGIN

                DELETE  FROM EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
                WHERE   NetworkID COLLATE DATABASE_DEFAULT IN (
                        SELECT  networkid
                        FROM    EDW_Staging.dbo.MAP_AD_USERS_ToDelete )
            END

UPDATE  edw_preprod.dbo.LOOKUP_AD_USERS_CURR
SET     isRSA = 0
WHERE   isRSA IS NULL;

-- specific user fixes

		-- change AWAC-SG users to Singapore
        UPDATE  EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
        SET     Location = 'Singapore'
        WHERE   office = 'AWAC-SG'
                AND Location <> 'Singapore'

		-- change AWAC-SG RSA users to Singapore
        UPDATE  EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
        SET     Location = 'Singapore',
                isRSA=1
        WHERE   office = 'AWAC-SG'
                AND Location = 'HK and SG'

		-- change AWAC-HK RSA users to Hong Kong
        UPDATE  EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR
        SET     Location = 'Hong Kong',
                isRSA=1
        WHERE   office = 'AWAC-HK'
                AND Location = 'HK and SG'

		-- change RSA users to have correct location based upon sub OU
        UPDATE  xxx
        SET     Location = rsa.Location ,
                Office = CASE WHEN rsa.Location = 'Singapore' THEN 'AWAC-SG'
                              ELSE 'AWAC-HK'
                         END,
                         isRSA=1
        FROM    EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR xxx
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR_RSA rsa ON rsa.Networkid = xxx.Networkid
                                                              --AND xxx.office IS NULL
                                                              AND xxx.Location = 'HK and SG'

		


/****************************
Merge USERS and USERS_CURR Tables:
Update Delete flag accordingly

*****************************/
-- use the MERGE statement to populate the target from the source
        MERGE EDW_PREPROD.dbo.LOOKUP_AD_USERS USERS -- target
        USING EDW_PREPROD.dbo.LOOKUP_AD_USERS_CURR USERS_CURR -- source
        ON USERS.SID = USERS_CURR.SID
        WHEN MATCHED THEN
            UPDATE SET
                    USERS.Adspath = USERS_CURR.Adspath ,
                    USERS.Location = USERS_CURR.Location ,
                    USERS.DisplayName = USERS_CURR.DisplayName ,
                    USERS.Surname = USERS_CURR.Surname ,
                    USERS.GivenName = USERS_CURR.GivenName ,
                    USERS.Title = USERS_CURR.Title ,
                    USERS.Department = USERS_CURR.Department ,
                    USERS.Company = USERS_CURR.Company ,
                    USERS.Office = USERS_CURR.Office ,
                    USERS.Email = USERS_CURR.Email ,
                    USERS.NetworkID = USERS_CURR.NetworkID ,
                    USERS.TelephoneNumber = USERS_CURR.TelephoneNumber ,
                    USERS.Mobile = USERS_CURR.Mobile ,
                    USERS.InternalPhone = USERS_CURR.InternalPhone ,
                    USERS.FaxNumber = USERS_CURR.FaxNumber ,
                    USERS.EmployeeID = USERS_CURR.EmployeeID ,
                    USERS.JobTitleAbbreviated = USERS_CURR.JobTitleAbbreviated ,
                    USERS.JobTitle = USERS_CURR.JobTitle ,
                    USERS.CostCenter = USERS_CURR.CostCenter ,
                    USERS.PersonalTitle = USERS_CURR.PersonalTitle ,
                    USERS.AccountDisabled = USERS_CURR.AccountDisabled ,
                    USERS.manager_adspath=USERS_CURR.manager_adspath,
					USERS.extensionAttribute10=USERS_CURR.extensionAttribute10,
                    USERS.Deleted = 0
        WHEN NOT MATCHED BY TARGET THEN
            INSERT ( SID ,
                     Adspath ,
                     Location ,
                     DisplayName ,
                     Surname ,
                     GivenName ,
                     Title ,
                     Department ,
                     Company ,
                     Office ,
                     Email ,
                     NetworkID ,
                     TelephoneNumber ,
                     Mobile ,
                     InternalPhone ,
                     FaxNumber ,
                     EmployeeID ,
                     JobTitle ,
                     JobTitleAbbreviated ,
                     CostCenter ,
                     PersonalTitle ,
                     AccountDisabled,
                     manager_adspath,extensionAttribute10
                   )
            VALUES ( USERS_CURR.SID ,
                     USERS_CURR.Adspath ,
                     USERS_CURR.Location ,
                     USERS_CURR.DisplayName ,
                     USERS_CURR.Surname ,
                     USERS_CURR.GivenName ,
                     USERS_CURR.Title ,
                     USERS_CURR.Department ,
                     USERS_CURR.Company ,
                     USERS_CURR.Office ,
                     USERS_CURR.Email ,
                     USERS_CURR.NetworkID ,
                     USERS_CURR.TelephoneNumber ,
                     USERS_CURR.Mobile ,
                     USERS_CURR.InternalPhone ,
                     USERS_CURR.FaxNumber ,
                     USERS_CURR.EmployeeID ,
                     USERS_CURR.JobTitle ,
                     USERS_CURR.JobTitleAbbreviated ,
                     USERS_CURR.CostCenter ,
                     USERS_CURR.PersonalTitle ,
                     USERS_CURR.AccountDisabled,
                     users_curr.manager_adspath,
					 USERS_CURR.extensionAttribute10

                   )
        WHEN NOT MATCHED BY SOURCE THEN
            UPDATE SET
                    USERS.Deleted = 1;



-- specific fix set disabled to deleted
        UPDATE  EDW_PREPROD.dbo.LOOKUP_AD_USERS
        SET     Deleted = 1
        WHERE   AccountDisabled = 1
                AND Deleted <> 1;


        SET @vsDC = 'dc=awacgbl,dc=com' 

        EXEC EDW_Staging.SSIS.usp_ActiveDirectory_Create_Group_User_Table @vsDC





						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
    
  
  
  

