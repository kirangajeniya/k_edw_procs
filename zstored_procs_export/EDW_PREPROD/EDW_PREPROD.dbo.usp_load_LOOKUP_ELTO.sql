-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ELTO




CREATE PROCEDURE dbo.usp_load_LOOKUP_ELTO
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_ELTO
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_ELTO.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**                                   AR 5191 remove ELTO subsidiary filter
	**		07/15/2020	Robert Mc Gonigle  Trimmed Websure Assured_EmployeeNumber and Subsidiary_EmployeeNumber fields
  **                                   to fit table columns.
  **                                   Jira EDW-5536, CCB-3378
        **              2024-02-01      Brent Dej          SD-270955 Include new Scheme 692 (GM Commericial UKC)
        **
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

				-- FINAL Table 
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_ELTO;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_ELTO
        (
            PolicyNumber,
            PolicyStub,
            InceptionDate,
            ExpiryDate,
            MinInceptionDate,
            MinExpiryDate,
            AssuredName,
            Assured_ERNExempt,
            Assured_EmployeeNumber,
            SubsidiaryName,
            Subsidiary_ERNExempt,
            Subsidiary_EmployeeNumber,
            SubsidiaryAddress,
            AssuredAddress,
            PolicySource
        )
				-- GENIUS Data
                SELECT  PolicyNumber ,
                        PolicyStub ,
                        InceptionDate ,
                        ExpiryDate ,
                        MinInceptionDate ,
                        MinExpiryDate ,
                        AssuredName ,
                        CASE WHEN ISNULL(Assured_ERNExempt, '') = ''
                             THEN CASE WHEN ISNULL(Assured_EmployeeNumber, '') <> ''
                                       THEN 'No'
                                       ELSE 'Yes'
                                  END
                             ELSE ISNULL(Assured_ERNExempt, 'Yes')
                        END Assured_ERNExempt ,
                        Assured_EmployeeNumber ,
                        ISNULL(SubsidiaryName, '') SubsidiaryName ,
                        CASE WHEN ISNULL(Subsidiary_ERNExempt, '') = ''
                             THEN CASE WHEN ISNULL(Subsidiary_EmployeeNumber,
                                                   '') <> '' THEN 'No'
                                       ELSE 'Yes'
                                  END
                             ELSE ISNULL(Subsidiary_ERNExempt, 'Yes')
                        END Subsidiary_ERNExempt ,
                        ISNULL(Subsidiary_EmployeeNumber, '') Subsidiary_EmployeeNumber ,
                        ISNULL(SubsidiaryAddress, '') SubsidiaryAddress ,
                        ISNULL(AssuredAddress, '') AssuredAddress ,
                        'GENIUS' PolicySource
                FROM    EDW_PREPROD.dbo.LOOKUP_ELTO_GENIUS
                UNION ALL
				-- OB EL DATA
                SELECT  t1.PolicyReference COLLATE database_default PolicyReference ,
                        t1.PolicyStub COLLATE database_default PolicyStub ,
                        t1.InceptionDate ,
                        t1.ExpiryDate ,
                        t1.MinInceptionDate ,
                        t1.MinExpiryDate ,
                        CASE WHEN ISNULL(t1.AssuredLegalName, '') <> ''
                             THEN t1.AssuredLegalName
                             ELSE t2.assuredlegalname
                        END COLLATE database_default AssuredLegalName ,
                        CASE WHEN ISNULL(Assured_ERNExempt, '') = ''
                             THEN CASE WHEN ISNULL(Assured_EmployeeNumber, '') <> ''
                                       THEN 'No'
                                       ELSE 'Yes'
                                  END
                             ELSE ISNULL(Assured_ERNExempt, 'Yes')
                        END COLLATE database_default Assured_ERNExempt ,
                        CASE WHEN t2.Assured_EmployeeNumber IS NOT NULL
                             THEN t2.Assured_EmployeeNumber
                             ELSE ''
                        END COLLATE database_default Assured_EmployeeNumber ,
                        ISNULL(t1.SubsidiaryLegalName, '') COLLATE database_default SubsidiaryLegalName ,
                        CASE WHEN ISNULL(Subsidiary_ERNExempt, '') = ''
                             THEN CASE WHEN ISNULL(Subsidiary_EmployeeNumber,
                                                   '') <> '' THEN 'No'
                                       ELSE 'Yes'
                                  END
                             ELSE ISNULL(Subsidiary_ERNExempt, 'Yes')
                        END COLLATE database_default Subsidiary_ERNExempt ,
                        ISNULL(t1.Subsidiary_EmployeeNumber, '') COLLATE database_default Subsidiary_EmployeeNumber ,
                        ISNULL(t1.SubsidiaryAddress, '') COLLATE database_default SubsidiaryAddress ,
                        ISNULL(t2.AssuredAddress, '') COLLATE database_default AssuredAddress ,
                        'OPENBOX' PolicySource
                FROM    ( SELECT DISTINCT
                                    PolicyReference COLLATE database_default PolicyReference ,
                                    PolicyStub COLLATE database_default PolicyStub ,
                                    InceptionDate ,
                                    ExpiryDate ,
                                    MinInceptionDate ,
                                    MinExpiryDate ,
                                    AssuredLegalName ,
                                    SubsidiaryLegalName ,
                                    Subsidiary_ERNExempt ,
                                    Subsidiary_EmployeeNumber ,
                                    SubsidiaryAddress
                          FROM      EDW_PREPROD.dbo.LOOKUP_ELTO_OB

                        ) t1
                        LEFT OUTER JOIN ( SELECT DISTINCT
                                                    PolicyReference COLLATE database_default PolicyReference ,
                                                    PolicyStub COLLATE database_default PolicyStub ,
                                                    InceptionDate ,
                                                    ExpiryDate ,
                                                    MinInceptionDate ,
                                                    MinExpiryDate ,
                                                    AssuredLegalName ,
                                                    Assured_ERNExempt ,
                                                    Assured_EmployeeNumber ,
                                                    AssuredAddress
                                          FROM      EDW_PREPROD.dbo.LOOKUP_ELTO_OB
                                          WHERE     AssuredLegalName <> ''
                                                    AND Assured_ERNExempt <> ''
                                        ) t2 ON t1.PolicyReference = t2.PolicyReference
				UNION ALL

				SELECT 
				(LTRIM(RTRIM((CAST(ISNULL((NULLIF(wpolicy.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(wpolicy.PolicyCode AS  VARCHAR(10)))))) AS PolicyNumber,
				(LTRIM(RTRIM((CAST(ISNULL((NULLIF(wpolicy.CertificateNumber, '')), '-9999') AS  VARCHAR(15)))))) AS PolicyStub,
				coverfrom AS InceptionDate,
				coverto AS ExpiryDate,
				coverfrom AS MinInceptionDate,
				coverto AS MinExpiryDate,
				PolicyHolder AS AssuredName,
				'' AS Assured_ERNExempt,
				CAST(LTRIM(RTRIM(ISNULL(wpolicy.ExtraInfo10, ''))) AS VARCHAR(25)) AS Assured_EmployeeNumber,
				PolicyHolder AS SubsidiaryName,
				'' AS Subsidiary_ERNExempt,
				CAST(LTRIM(RTRIM(ISNULL(wpolicy.ExtraInfo10, ''))) AS VARCHAR(25)) AS Subsidiary_EmployeeNumber,
        ISNULL(acc.Address1, '') AS  SubsidiaryAddress,
        ISNULL(acc.Address1, '') AS  AssuredAddress,
				'WEBSURE' AS PolicySource
				FROM aw_stg.websure.qryEDW_Policy wpolicy
				LEFT JOIN AW_STG.websure.qryEDW_Account acc
				ON acc.AccountCode = wpolicy.ClientCode
				WHERE 1 = 1
				AND wpolicy.SchemeCode IN (612, 672, 692)
				--AND wpolicy.PolicyStatus = 'OnRisk'
				AND wpolicy.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
				AND LTRIM(RTRIM(ISNULL(wpolicy.ExtraInfo10, ''))) != ''



		-- Add PolicyStatus for all sources in one place based on EDW load.

		UPDATE 
			ELTO
		SET
			PolicyStatus=MP.plcy_STAT_NAME
		FROM
			EDW_PREPROD.dbo.LOOKUP_ELTO ELTO JOIN 
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP
				ON ELTO.PolicyNumber=MP.PLCY_NBR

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

