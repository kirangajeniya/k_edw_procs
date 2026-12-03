-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RefData


CREATE PROCEDURE SSIS.usp_DRW_RefData
AS /*****************************************************************************
	**		Name:	SSIS.usp_DRW_RefData
	**		Desc:	add description here


			07/24/2009	rmotiani
			10/20/2009	rmotiani	Included partition function to take care of duplicates in ProductGroup
			11/19/2009	rmotiani	Commented and and added modified and condition to take care of PK violation in LOB
			1/2/13		rmm			template
			1/30/13		tap			performance tune
			2/13/13		tap			remove stat creation
			2/14/13		tap			truncate lookup tables
			2/21/2013	Gray		DBA change to update product department name to Defense Base Act for C1PY dept code
			9/14/2015	tq			Name changes for AWRE, DNA and DSI
			8/8/2018	tap			Dont load darwin insurers into stg_cbe_company table

	**
	**
	******************************************************************************/

    SET NOCOUNT ON;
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
		
			-- build lookups
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_ASSRD_KEY;
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_ASSRD_KEY_DELTA;
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_BRKR_KEY;
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_BRKR_KEY_DELTA;
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_BRKRCON_KEY_DELTA;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_ASSRD_KEY
                SELECT  ASSRD_CD
                FROM    EDW_PREPROD.dbo.ATT_ASSRD
                WHERE   END_DATE = '12/31/9999'
                        AND ASSRD_CD IS NOT NULL;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_ASSRD_KEY_DELTA
                SELECT  'DRA' + ACCID AS companycode
                FROM    SRC_DRW_DB.dbo.V_EDW_ACCOUNT_delta;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_BRKR_KEY
                SELECT  BRKR_CD
                FROM    EDW_PREPROD.dbo.ATT_BRKR
                WHERE   END_DATE = '12/31/9999'
                        AND BRKR_CD IS NOT NULL;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_BRKR_KEY_DELTA
                SELECT  'DRP' + PRODID AS companycode
                FROM    SRC_DRW_DB.dbo.V_EDW_PRODUCER_delta;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_BRKRCON_KEY_DELTA
                SELECT  'DRC' + PRODCONTACTID AS contactcode
                FROM    SRC_DRW_DB.dbo.V_EDW_PRODUCERCONTACT_delta;

			 
			-- 01 policy term
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_POLICYTERM]
                ( [PolicyTermCode] ,
                  [PolicyTermName]
                )
                SELECT DISTINCT
                        DATEDIFF(MONTH, SUBEFFDATE, SUBEXPDATE) ,
                        CONVERT(VARCHAR(10), DATEDIFF(MONTH, SUBEFFDATE,
                                                      SUBEXPDATE)) + ' Months'
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
                WHERE   DATEDIFF(MONTH, SUBEFFDATE, SUBEXPDATE) IS NOT NULL
                        AND DATEDIFF(MONTH, SUBEFFDATE, SUBEXPDATE) NOT IN (
                        SELECT  [PolicyTermCode]
                        FROM    [EDW_Staging].[dbo].[STG_CBE_POLICYTERM] )
                UNION
                SELECT DISTINCT
                        DATEDIFF(MONTH, RI.TREATYEFFDATE, RI.TREATYEXPDATE) ,
                        CONVERT(VARCHAR(10), DATEDIFF(MONTH, RI.TREATYEFFDATE,
                                                      RI.TREATYEXPDATE))
                        + ' Months'
                FROM    SRC_DRW_DB.dbo.V_EDW_RI_TREATY RI
                WHERE   DATEDIFF(MONTH, RI.TREATYEFFDATE, RI.TREATYEXPDATE) IS NOT NULL
                        AND DATEDIFF(MONTH, RI.TREATYEFFDATE, RI.TREATYEXPDATE) NOT IN (
                        SELECT  [PolicyTermCode]
                        FROM    [EDW_Staging].[dbo].[STG_CBE_POLICYTERM] );




			-- 02 uw
			/************************************************************************************************************
			rmotiani: Changed this on 09/18/2009. While loading there were records with same uw code but different name
			e.g Dan and Daniel, resulting in PK violation. Replaced distinct with Partition
			*************************************************************************************************************/
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_UNDERWRITER]
                ( [UnderwriterCode] ,
                  [UnderwriterName] ,
                  [FirstName] ,
                  [LastName]
                )
                SELECT  UnderwriterCode ,
                        UnderwriterName ,
                        firstname ,
                        lastname
                FROM    ( SELECT    CASE WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                              + ' '
                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Doug Markey'
                                         THEN 'DOUMAR'
                                         WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                              + ' '
                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Margaret Hyland'
                                         THEN 'MARHYN'
                                         WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                              + ' '
                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Sue Ann Bauer'
                                         THEN 'SUABAU'
                                         WHEN SUBUNDFIRSTNAME = 'Yesenia (Jesse)'
                                         THEN 'YERIOS1'
                                         WHEN SUBUNDFIRSTNAME = 'Bethany'
                                              AND SUBUNDLASTNAME = 'Asselin'
                                         THEN 'BEASIN1'
                                         WHEN SUBUNDFIRSTNAME = 'Jeff'
                                              AND SUBUNDLASTNAME = 'Anderson'
                                         THEN 'JEA'
                                         ELSE UPPER(LEFT(LTRIM(RTRIM(SUBUNDFIRSTNAME)),
                                                         2)
                                                    + LEFT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                           2)
                                                    + RIGHT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                            2))
                                    END AS UnderwriterCode ,
                                    ROW_NUMBER() OVER ( PARTITION BY CASE
                                                              WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                              + ' '
                                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Doug Markey'
                                                              THEN 'DOUMAR'
                                                              WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                              + ' '
                                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Margaret Hyland'
                                                              THEN 'MARHYN'
                                                              WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                              + ' '
                                                              + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Sue Ann Bauer'
                                                              THEN 'SUABAU'
                                                              WHEN SUBUNDFIRSTNAME = 'Yesenia (Jesse)'
                                                              THEN 'YERIOS1'
                                                              WHEN SUBUNDFIRSTNAME = 'Bethany'
                                                              AND SUBUNDLASTNAME = 'Asselin'
                                                              THEN 'BEASIN1'
                                                              WHEN SUBUNDFIRSTNAME = 'Jeff'
                                                              AND SUBUNDLASTNAME = 'Anderson'
                                                              THEN 'JEA'
                                                              ELSE UPPER(LEFT(LTRIM(RTRIM(SUBUNDFIRSTNAME)),
                                                              2)
                                                              + LEFT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                              2)
                                                              + RIGHT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                              2))
                                                              END ORDER BY SUBID DESC ) AS ROW_NUM ,
                                    LTRIM(RTRIM(SUBUNDFIRSTNAME)) + ' '
                                    + LTRIM(RTRIM(SUBUNDLASTNAME)) AS UnderwriterName ,
                                    LTRIM(RTRIM(SUBUNDFIRSTNAME)) AS firstname ,
                                    LTRIM(RTRIM(SUBUNDLASTNAME)) AS lastname
                          FROM      SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
                          WHERE     SUBUNDLASTNAME IS NOT NULL
				---and upper(left(subundfirstname,2) + left(subundlastname,2) + right(subundlastname,2)) not in (select underwritercode from [EDW_Staging].[dbo].[STG_CBE_UNDERWRITER])--commnted by rmotiani 09/18/2009. Added line below
                                    AND CASE WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                  + ' '
                                                  + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Doug Markey'
                                             THEN 'DOUMAR'
                                             WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                  + ' '
                                                  + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Margaret Hyland'
                                             THEN 'MARHYN'
                                             WHEN LTRIM(RTRIM(SUBUNDFIRSTNAME))
                                                  + ' '
                                                  + LTRIM(RTRIM(SUBUNDLASTNAME)) = 'Sue Ann Bauer'
                                             THEN 'SUABAU'
                                             WHEN SUBUNDFIRSTNAME = 'Yesenia (Jesse)'
                                             THEN 'YERIOS1'
                                             WHEN SUBUNDFIRSTNAME = 'Bethany'
                                                  AND SUBUNDLASTNAME = 'Asselin'
                                             THEN 'BEASIN1'
                                             WHEN SUBUNDFIRSTNAME = 'Jeff'
                                                  AND SUBUNDLASTNAME = 'Anderson'
                                             THEN 'JEA'
                                             ELSE UPPER(LEFT(LTRIM(RTRIM(SUBUNDFIRSTNAME)),
                                                             2)
                                                        + LEFT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                              2)
                                                        + RIGHT(LTRIM(RTRIM(SUBUNDLASTNAME)),
                                                              2))
                                        END ---added by rmotiani 09/18/2009
				NOT IN ( SELECT UnderwriterCode
                         FROM   [EDW_Staging].[dbo].[STG_CBE_UNDERWRITER] )
                        ) sub
                WHERE   ROW_NUM = 1;
			--order by 1




			-- 03 insurer / 04 transactioninsurer
        TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_INSURER;

        INSERT  INTO EDW_Staging.dbo.MAP_DRW_INSURER
                SELECT DISTINCT
                        [CompanyCode] = CASE WHEN SUBCARRIER = 'Allied World National Assurance Company'
                                             THEN 'NUIC'
                                             ELSE CARRIER_ABBREV
                                        END ,
                        [CompanyName] = SUBCARRIER ,
                        [LegalName] = SUBCARRIER ,
                        [InsurerFlag] = 'Y' ,
                        [TransactionInsurerFlag] = 'Y' ,
                        [BrokerFlag] = 'N' ,
                        [AssuredFlag] = 'N' ,
                        [RSCBrokerFlag] = 'N' ,
                        [OriginalBrokerFlag] = 'N' ,
                        [CaptiveFlag] = 'N' ,
                        [ReassuredFlag] = 'N' ,
                        [ParticipantFlag] = 'N' ,
                        [RPIIFlag] = 'N' ,
                        [ClaimantFlag] = 'N' ,
                        [CLM_AssuredFlag] = 'N' ,
                        [CLM_LossBrokerFlag] = 'N' ,
                        [PayeeFlag] = 'N' ,
                        [SettlementFlag] = 'N' ,
                        [TransactionBrokerFlag] = 'N' ,
                        [TransactionAssuredFlag] = 'N'
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
                WHERE   SUBCARRIER IS NOT NULL; 

			-- 05 branch
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_BRANCH]
                ( [BranchCode] ,
                  [BranchName]
                )
                SELECT DISTINCT
                        UPPER(SUBSTRING(BRANCHDESC,
                                        CHARINDEX(' ', BRANCHDESC) + 1, 8)) AS branchcode ,
                        BRANCHDESC AS branchname
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
                        LEFT OUTER JOIN EDW_Staging.dbo.STG_CBE_BRANCH br ON br.BranchName = pol.BRANCHDESC
                WHERE   BRANCHDESC IS NOT NULL
                        AND BRANCHDESC NOT IN (
                        SELECT  BranchName
                        FROM    EDW_Staging.dbo.STG_CBE_BRANCH ); 

        UPDATE  [EDW_Staging].[dbo].[STG_CBE_BRANCH]
        SET     BranchCode = 'FARMGTN'
        WHERE   BranchCode = 'FARMINGT';

        UPDATE  [EDW_Staging].[dbo].[STG_CBE_BRANCH]
        SET     BranchCode = 'SOCAL'
        WHERE   BranchCode = 'SOUTHERN';

			-- 06 trx branch
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_TransactionBranch]
                ( [TRX_BRANCH_CD] ,
                  [TRX_BRANCH_NAME]
                )
                SELECT DISTINCT
                        BranchCode ,
                        BranchName
                FROM    EDW_Staging.dbo.[STG_CBE_BRANCH]
                WHERE   BranchCode NOT IN (
                        SELECT  [TRX_BRANCH_CD]
                        FROM    EDW_Staging.dbo.[STG_CBE_TransactionBranch] ); 

			-- 07 LOB
        DELETE  FROM [EDW_Staging].[dbo].[STG_CBE_LineOfBusiness]
        WHERE   LineOfBusinessCode IN ( 'P1', 'P2' );

        IF ( SELECT COUNT(LineOfBusinessCode)
             FROM   [EDW_Staging].[dbo].[STG_CBE_LineOfBusiness]
             WHERE  LineOfBusinessCode = '-9999'
           ) < 1
            INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_LineOfBusiness]
                    ( [LineOfBusinessCode] ,
                      [LineOfBusinessName]
                    )
            VALUES  ( '-9999' ,
                      'Uncoded'
                    );



        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_LineOfBusiness]
                ( [LineOfBusinessCode] ,
                  [LineOfBusinessName]
                )
                SELECT DISTINCT
                        LOB_CD ,
                        LOB_NAME
                FROM    SRC_DRW_DB.dbo.MAP_LOB_DRAGON
                WHERE   LOB_CD NOT IN (
                        SELECT  [LineOfBusinessCode]
                        FROM    EDW_Staging.dbo.STG_CBE_LineOfBusiness );



			-- 08 product
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_PRODUCT]
                ( [ProductCode] ,
                  [ProductName]
                )
                SELECT DISTINCT
                        UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(PRODUCTCODE,
                                                              ' ', ''), '/',
                                                           ''), '-', ''), '&',
                                           ''), 25)) ,
                        SUBPRODUCT
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
                WHERE   PRODUCTCODE IS NOT NULL
                        AND UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(PRODUCTCODE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                               '&', ''), 25)) NOT IN (
                        SELECT  ProductCode
                        FROM    [EDW_Staging].[dbo].[STG_CBE_PRODUCT] );


			/*

			10/20/2009: Changed by rmotiani. Included partition function to take care of duplicates
			ProductGroupCode ProductDepartmentCode SectionCode. Below is the probelmatic row

			--------------------------------------------------------------------------
			*/


			-- 09 product group
        INSERT  INTO EDW_Staging.dbo.STG_CBE_PRODUCTGROUP
                ( ProductGroupCode ,
                  ProductGroupName ,
                  ProductDepartmentCode ,
                  ProductDepartmentName ,
                  SectionCode ,
                  SectionName
                )
                SELECT DISTINCT
                        [ProductGroupCode] = ProductGroupCode ,
                        [ProductGroupName] = [ProductGroupName] ,
                        [ProductDepartmentCode] = [ProductDepartmentCode] ,
                        [ProductDepartmentName] = [ProductDepartmentName] ,
                        [SectionCode] = SectionCode ,
                        [SectionName] = LOB_NAME
                FROM    SRC_DRW_DB.dbo.MAP_LOB_DRAGON
                WHERE   SectionCode NOT IN (
                        SELECT  SectionCode
                        FROM    EDW_Staging.dbo.STG_CBE_PRODUCTGROUP ); 

			-- DBA Update - Gray Eastaugh 2013-02-21
        UPDATE  EDW_Staging.dbo.STG_CBE_PRODUCTGROUP
        SET     ProductDepartmentName = 'Defense Base Act'
        WHERE   ProductDepartmentCode = 'C1PY';


			-- 10 status
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_PolicyStatus]
                ( [PolicyStatusCode] ,
                  [PolicyStatus]
                )
                SELECT DISTINCT
                        UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(SUBSTATUS,
                                                              ' ', ''), '/',
                                                           ''), '-', ''), '&',
                                           ''), 25)) AS statuscode ,
                        SUBSTATUS
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
                WHERE   SUBSTATUS NOT IN ( 'Bound', 'Canceled', 'Expired',
                                           'Lost Renewal', 'Quote Subject To',
                                           'Quoted', 'Submitted' )
                        AND SUBSTATUS IS NOT NULL
                        AND SUBSTATUS NOT IN (
                        SELECT  PolicyStatus
                        FROM    [EDW_Staging].[dbo].[STG_CBE_PolicyStatus] );

			-- 11 reason codes
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_REASON]
                ( [ReasonCode] ,
                  [ReasonName]
                )
                SELECT DISTINCT
                        AWReasonCode ,
                        AWReason
                FROM    EDW_Staging.dbo.MAP_DRW_ReasonCodes
                WHERE   AWReasonCode NOT IN (
                        SELECT  ReasonCode
                        FROM    [EDW_Staging].[dbo].[STG_CBE_REASON] )
                ORDER BY 2;

			-- trx type
        INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_TransactionType]
                ( [TransactionTypeCode] ,
                  [TransactionTypeName]
                )
                SELECT DISTINCT
                        [TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(POLICY_TRX_TYPE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                              '&', ''), 25)) ,
                        [TransactionTypeName] = POLICY_TRX_TYPE
                FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
                WHERE   POLICY_TRX_TYPE IS NOT NULL
                        AND POLICY_TRX_TYPE NOT IN (
                        SELECT  TransactionTypeName
                        FROM    [EDW_Staging].[dbo].[STG_CBE_TransactionType] );

			-- trx lob
        INSERT  INTO EDW_Staging.dbo.STG_CBE_TransactionLineOfBusiness
                ( [LineOfBusinessCode] ,
                  [LineOfBusinessName]
                )
                SELECT DISTINCT
                        LOB_CD ,
                        LOB_NAME
                FROM    SRC_DRW_DB.dbo.MAP_LOB_DRAGON
                WHERE   LOB_CD NOT IN (
                        SELECT  [LineOfBusinessCode]
                        FROM    EDW_Staging.dbo.STG_CBE_TransactionLineOfBusiness );


			-- trx aslob
        INSERT  INTO EDW_Staging.dbo.STG_CBE_TransactionASLOB
                ( TransactionASLOBCode ,
                  TransactionASLOBName
                )
                SELECT DISTINCT
                        LTRIM(RTRIM(ASLOB)) ,
                        LTRIM(RTRIM(ASLOB))
                FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
                WHERE   ASLOB NOT IN (
                        SELECT  TransactionASLOBCode
                        FROM    EDW_Staging.dbo.STG_CBE_TransactionASLOB );



			-- NYFTZ
        INSERT  INTO EDW_Staging.dbo.STG_CBE_NYFTZ
                ( NYFTZ ,
                  NYFTZ_Desc
                )
                SELECT DISTINCT
                        UPPER(LTRIM(RTRIM(SUBNYFTZCODE))) AS NYFTZ ,
                        UPPER(LTRIM(RTRIM(SUBNYFTZCODE))) AS NYFTZ_Desc
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
                WHERE   SUBNYFTZCODE IS NOT NULL
                        AND UPPER(LTRIM(RTRIM(SUBNYFTZCODE))) COLLATE DATABASE_DEFAULT NOT IN (
                        SELECT  UPPER(NYFTZ)
                        FROM    EDW_Staging.dbo.STG_CBE_NYFTZ );

			-- dept
        INSERT  INTO EDW_Staging.dbo.STG_CBE_Department
                SELECT DISTINCT
                        ProductDepartmentCode ,
                        ProductDepartmentName
                FROM    SRC_DRW_DB.dbo.MAP_LOB_DRAGON
                WHERE   ProductDepartmentCode NOT IN (
                        SELECT  DEPT_CD
                        FROM    EDW_Staging.dbo.STG_CBE_Department );

			-- DBA Update - Gray Eastaugh 2013-02-21
        UPDATE  EDW_Staging.dbo.STG_CBE_Department
        SET     DEPT_NAME = 'Defense Base Act'
        WHERE   DEPT_CD = 'C1PY';


			-- pol form 
        INSERT  INTO EDW_Staging.dbo.STG_CBE_POLICYFORM
                ( PolicyFormCode ,
                  PolicyFormName
                )
                SELECT DISTINCT
                        PolicyFormCode = LTRIM(RTRIM('DRPF_'
                                                     + REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(POLICYFORM,
                                                              '-', '_'), ' ',
                                                              ''), '/', ''),
                                                              '(', '_'), ')',
                                                              '_'))) ,
                        PolicyFormName = POLICYFORM
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
                WHERE   POLICYFORM IS NOT NULL
                        AND LTRIM(RTRIM('DRPF_'
                                        + REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(POLICYFORM,
                                                              '-', '_'), ' ',
                                                              ''), '/', ''),
                                                          '(', '_'), ')', '_'))) NOT IN (
                        SELECT DISTINCT
                                PolicyFormCode
                        FROM    EDW_Staging.dbo.STG_CBE_POLICYFORM )
                ORDER BY 1;

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

