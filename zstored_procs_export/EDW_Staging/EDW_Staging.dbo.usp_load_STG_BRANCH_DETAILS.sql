-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_BRANCH_DETAILS


CREATE PROCEDURE [dbo].[usp_load_STG_BRANCH_DETAILS] 

AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50),
		@vdtCloseDate DATETIME , 
		@vsAccountingPeriod VARCHAR(10);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		TRUNCATE TABLE [dbo].[STG_BRANCH_DETAILS]

		INSERT INTO [dbo].[STG_BRANCH_DETAILS]
		([BRANCH_CD]
		,[BRANCH_NAME]
		,[BRANCH_ADDRESS]
		,[BRANCH_CITY]
		,[BRANCH_STATE]
		,[BRANCH_POSTAL_CODE]
		,[BRANCH_COUNTRY]
		,[BRANCH_TELEPHONE]
		,[BRANCH_FAX]
		,[BRANCH_EMAIL])

		SELECT SUNBranch AS BRANCH_CD
			  ,BranchName AS BRANCH_NAME
			  ,ADDRESS AS BRANCH_ADDRESS
			  ,CITY AS BRANCH_CITY
			  ,STATE AS BRANCH_STATE
			  ,ZIP AS BRANCH_POSTAL_CODE
			  ,BRANCHCOUNTRY AS BRANCH_COUNTRY
			  ,TELEPHONE AS BRANCH_TELEPHONE
			  ,FAX AS BRANCH_FAX
			  ,NULL AS BRANCH_EMAIL
		FROM (SELECT DISTINCT SUNBranch,BranchName FROM EDW_Staging.dbo._USBranchMappings) MAP
		INNER JOIN aw_src.darwin.DRAGON_BRANCH SRC
		ON MAP.BranchName = SRC.BRANCHDESC
		WHERE BRANCHCOUNTRY IN ('USA','Canada')
		
		UNION ALL
		
		SELECT 'LLYMIA' AS BRANCH_CD
			  ,'AWAC Miami Lloyds' AS BRANCH_NAME
			  ,ADDRESS AS BRANCH_ADDRESS
			  ,CITY AS BRANCH_CITY
			  ,STATE AS BRANCH_STATE
			  ,ZIP AS BRANCH_POSTAL_CODE
			  ,BRANCHCOUNTRY AS BRANCH_COUNTRY
			  ,TELEPHONE AS BRANCH_TELEPHONE
			  ,FAX AS BRANCH_FAX
			  ,NULL AS BRANCH_EMAIL
		FROM (SELECT DISTINCT SUNBranch,BranchName FROM EDW_Staging.dbo._USBranchMappings) MAP
		INNER JOIN aw_src.darwin.DRAGON_BRANCH SRC
		ON MAP.BranchName = SRC.BRANCHDESC
		WHERE SUNBranch = 'MIAMI'
		
		UNION ALL
		
		SELECT 'LA' AS BRANCH_CD
			  ,'AWAC Los Angeles' AS BRANCH_NAME
			  ,ADDRESS AS BRANCH_ADDRESS
			  ,CITY AS BRANCH_CITY
			  ,STATE AS BRANCH_STATE
			  ,ZIP AS BRANCH_POSTAL_CODE
			  ,BRANCHCOUNTRY AS BRANCH_COUNTRY
			  ,TELEPHONE AS BRANCH_TELEPHONE
			  ,FAX AS BRANCH_FAX
			  ,NULL AS BRANCH_EMAIL
		FROM (SELECT DISTINCT SUNBranch,BranchName FROM EDW_Staging.dbo._USBranchMappings) MAP
		INNER JOIN aw_src.darwin.DRAGON_BRANCH SRC
		ON MAP.BranchName = SRC.BRANCHDESC
		WHERE SUNBranch = 'SOCAL'
		
		UNION ALL
		
		SELECT DISTINCT SUNBranch as BRANCH_CD
		,BRCH.BranchName as BRANCH_NAME
		,CASE WHEN RIGHT(REPLACE(REPLACE(CONCAT(RTRIM(ADADL1),', ',RTRIM(ADADL2),', ',RTRIM(ADADL3),', ',RTRIM(ADADL4),', ',RTRIM(ADADL5)),', ,',','),',,',','),2) = ', '
			  THEN SUBSTRING(
							REPLACE(REPLACE(CONCAT(RTRIM(ADADL1),', ',RTRIM(ADADL2),', ',RTRIM(ADADL3),', ',RTRIM(ADADL4),', ',RTRIM(ADADL5)),', ,',','),',,',',')
							,1
							,LEN(REPLACE(REPLACE(CONCAT(RTRIM(ADADL1),', ',RTRIM(ADADL2),', ',RTRIM(ADADL3),', ',RTRIM(ADADL4),', ',RTRIM(ADADL5)),', ,',','),',,',',')) - 1
							)
			  ELSE REPLACE(REPLACE(CONCAT(RTRIM(ADADL1),', ',RTRIM(ADADL2),', ',RTRIM(ADADL3),', ',RTRIM(ADADL4),', ',RTRIM(ADADL5)),', ,',','),',,',',')
			  END AS BRANCH_ADDRESS
		,CASE WHEN CTRY.Description = 'AUSTRALIA' THEN 'Sydney'
			  WHEN CTRY.Description = 'BERMUDA' THEN 'Pembroke'
			  WHEN CTRY.Description = 'SWITZERLAND' THEN 'Zug'
			  WHEN CTRY.Description = 'NEW ZEALAND' THEN 'Auckland'
			  ELSE REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(BRCH.BranchName,' RE ',' '),'Branch',''),'Astra',''),'Lloyds',''),'AWAC ',''),'Delta','')
			  END AS BRANCH_CITY
		,NULL AS BRANCH_STATE
		,ADQIAZ AS BRANCH_POSTAL_CODE
		,CTRY.Description AS BRANCH_COUNTRY
		,ADTEA2 AS BRANCH_TELEPHONE
		,ADHFAZ AS BRANCH_FAX
		,ADMLA2 AS BRANCH_EMAIL
		FROM SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress PADDR
		INNER JOIN (SELECT * FROM SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress
				    WHERE NZNACD IN(SELECT MAMABN 
								    FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master 
									GROUP BY MAMABN)
		)NADDR
		ON PADDR.adadcd = NADDR.nzadcd
		INNER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader ADDRH
		ON NADDR.NZADCD = ADDRH.AQADCD
		INNER JOIN DM_DataStandard.[dbo].[Country] CTRY
		ON ADDRH.AQA2CD = CTRY.CodeValue
		INNER JOIN EDW_Staging.dbo._USBranchMappings BRCH
		on NADDR.NZNACD = BRCH.Branch
		WHERE AQA2CD NOT IN ('USA','Canada')
        
		INSERT INTO [dbo].[STG_BRANCH_DETAILS]
		([BRANCH_CD]
		,[BRANCH_NAME]
		,[BRANCH_ADDRESS]
		,[BRANCH_CITY]
		,[BRANCH_STATE]
		,[BRANCH_POSTAL_CODE]
		,[BRANCH_COUNTRY]
		,[BRANCH_TELEPHONE]
		,[BRANCH_FAX]
		,[BRANCH_EMAIL])

		SELECT 'LLY' AS BRANCH_CD
		,'AWAC London Lloyds' AS BRANCH_NAME
		,BRANCH_ADDRESS
		,BRANCH_CITY
		,BRANCH_STATE
		,BRANCH_POSTAL_CODE
		,BRANCH_COUNTRY
		,BRANCH_TELEPHONE
		,BRANCH_FAX
		,BRANCH_EMAIL
		FROM EDW_Staging.dbo.STG_BRANCH_DETAILS
		WHERE BRANCH_CD = 'LONDON'

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );



        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';
		
		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;


