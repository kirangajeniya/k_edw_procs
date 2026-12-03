-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_ActiveDirectory_DM_DataStandard_Refresh


CREATE PROCEDURE [SSIS].[usp_ActiveDirectory_DM_DataStandard_Refresh]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_ActiveDirectory_DM_DataStandard_Refresh
	**		Desc:	Refreshes Active Directory tables in DM_DataStandard from EDW_PREPROD
	**	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/12/2010	Rohit Motiani	Initial Version
	**		08/31/2011	Jeff Devine		Moving to proc template
	**		09/11/2024	CDA				SD-302537
	**		09/10/2025	Vitalii Gr.		GENUIS-857: Request for new ETL fields in DM_DataStandard (extensionAttribute1,extensionAttribute2,extensionAttribute3,extensionAttribute4,extensionAttribute5)
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
		
			-- Load code cross reference
			INSERT INTO DM_DataStandard.dbo.CodeCrossRef (KalidoID,GUID,CodeValue)
			SELECT networkid,NEWID(),networkid
			FROM EDW_Preprod.dbo.LOOKUP_AD_USERS
			LEFT JOIN 
				DM_DataStandard.dbo.CodeCrossRef
					ON networkid = KalidoID COLLATE Latin1_General_CI_AI
			WHERE KalidoID IS NULL

			-- Clear user table
			TRUNCATE TABLE DM_DataStandard.dbo.ActiveDirectoryUser
			
			-- Insert records
			INSERT INTO DM_DataStandard.dbo.ActiveDirectoryUser (KalidoID
					   ,GUID
					   ,UserID
					   ,AdPath
					   ,Location
					   ,EmployeeID
					   ,DisplayName
					   ,Surname
					   ,GivenName
					   ,Title
					   ,PersonalTitle
					   ,Department
					   ,Company
					   ,Office
					   ,Email
					   ,PhoneNumber
					   ,MobileNumber
					   ,InternalNumber
					   ,FaxNumber
					   ,JobTitle
					   ,JobTitleAbbreviated
					   ,CostCenter
					   ,AccountDisabled
					   ,Deleted
					   ,SourceID
					   ,extensionAttribute10
					   ,manager_adspath
					   ,extensionAttribute1
					   ,extensionAttribute2
					   ,extensionAttribute3
					   ,extensionAttribute4
					   ,extensionAttribute5
			)
			SELECT
				networkid as KalidoID,
				CodeCrossRef.GUID,
				SID as UserID,
				AdsPath,
				Location,
				EmployeeID,
				DisplayName,
				Surname,
				GivenName,
				Title,
				PersonalTitle,
				Department,
				Company,
				Office,
				Email,
				TelephoneNumber,
				Mobile,
				Internalphone,
				Faxnumber,
				[JobTitle],
				JobTitleAbbreviated,
				CostCenter,
				AccountDisabled,
				Deleted,
				7 as SourceID,
				extensionAttribute10,
				manager_adspath,
				extensionAttribute1,
				extensionAttribute2,
				extensionAttribute3,
				extensionAttribute4,
				extensionAttribute5
			FROM  EDW_Preprod.dbo.LOOKUP_AD_USERS
				LEFT JOIN DM_DataStandard.dbo.CodeCrossRef CodeCrossRef
					on networkid = CodeCrossRef.KalidoID COLLATE Latin1_General_CI_AI
			
			--  Load Active Directory Groups into the Code Cross Ref	
			INSERT INTO DM_DataStandard.dbo.CodeCrossRef (KalidoID,GUID,CodeValue)
			SELECT LogIn,NEWID(),LogIn
			FROM 
				EDW_Preprod.dbo.LOOKUP_AD_GROUPS
			LEFT JOIN 
				DM_DataStandard.dbo.CodeCrossRef
					ON LogIn = KalidoID COLLATE Latin1_General_CI_AI
			WHERE KalidoID IS NULL


			-- Load Active Directory Group Information
			TRUNCATE TABLE DM_DataStandard.dbo.ActiveDirectoryGroup 
			INSERT INTO DM_DataStandard.dbo.ActiveDirectoryGroup (KalidoID
					   ,GUID
					   ,GroupID
					   ,Email
					   ,DistName
					   ,Description
					   ,Manager
					   ,Deleted
					   ,SourceID)
			SELECT
				LogIn as KalidoID,
				CodeCrossRef.GUID,
				SID as GroupID,
				Email,
				DistName,
				Description,
				Manager,
				Deleted,
				7 as SourceID
			FROM  
				EDW_PREPROD.dbo.LOOKUP_AD_GROUPS
			LEFT JOIN DM_DataStandard.dbo.CodeCrossRef CodeCrossRef
				ON LogIn = CodeCrossRef.KalidoID COLLATE Latin1_General_CI_AI
				
			-- Fix kewhite
			update 
				[DM_DataStandard].[dbo].[ActiveDirectoryUser] 
			set 
				GUID = NEWID()
			where 
				KalidoID = 'kewhite'
			and 
				AccountDisabled = 1
			
			
			-- Load Active Directory User/Group Cross Reference
			TRUNCATE TABLE DM_DataStandard.dbo.ActiveDirectoryCrossRef
			INSERT INTO DM_DataStandard.dbo.ActiveDirectoryCrossRef (UserID,GroupID,Deleted)
			SELECT 
				UserLogIn,GroupLogIn,Deleted 
			FROM
				EDW_PREPROD.dbo.MAP_AD_USER_GROUP
		
		--SD-302537 remove problem AD entries
		DELETE   
		FROM [DM_DataStandard].[dbo].[CodeCrossRef]
		WHERE KalidoID like '%?%';
		
		DELETE  
		FROM [DM_DataStandard].[dbo].[ActiveDirectoryUser] 
		WHERE KalidoID LIKE '%?%';
						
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


