-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_OFAC_Reconciliation


--------------------------------------------------------------------------------
-- Stored Procedure: EDW_PREPROD.dbo.usp_OFAC_Reconciliation
--------------------------------------------------------------------------------
-- 2023-06-13 ststeedman SD-242154 Q1 2023 EDW Compliance Link Reconciliation
--------------------------------------------------------------------------------
-- 2022-08-30 ststeedman Rows: 4,748,932 Runtime: 00:04:05
--------------------------------------------------------------------------------
CREATE PROCEDURE dbo.usp_OFAC_Reconciliation AS
BEGIN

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

            DROP TABLE IF EXISTS #OFAC_Reconciliation;
            TRUNCATE TABLE dbo.OFAC_Reconciliation;

            --------------------------------------------------------------------------------
            -- Cache CL Reconcilation Data with modified JoinKey
            --------------------------------------------------------------------------------
            SELECT LEFT([Unique Customer Id], 120) AS [Unique Customer Id],
                CONVERT(BIT, CASE [Input Record Status ] 
                        WHEN 'A' THEN 1
                        WHEN 'I' THEN 0
                        END) AS IsActive, 
                CONVERT(VARCHAR(120), 
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--REPLACE(--REPLACE(--REPLACE(--REPLACE(--REPLACE(
                    [Unique Customer Id], 
                    -- '-', ''), -- And Dashes
                    --' ', ''),  -- And Spaces
                    -- '.', ''), -- 2022-08-31 Removing the "." does not improve the reconciliation
                    -- '_', ''), -- Checking...  Removal may be required...
                    -- ',',''),  -- Nor does "," (Now the commas loading issue has been dealt with)
                    '"', ''),    -- Excluded as we replace them in the load (Could be improved by lopping them off the beginning and end instead of replacing all)
                    '''-''', '-'),-- 2022-08-31 Single quotes around '-' MUST be removed to get a good match
                    '''+''', '+'),-- 2022-08-31 Single quotes around '+' MUST be removed to get a good match
                    '''=''', '='),-- 2022-08-31 Single quotes around '=' MUST be removed to get a good match
                    '''@''', '@'),-- 2022-08-31 Single quotes around '@' MUST be removed to get a good match
                    'AÂ¦', 'Ã¯Â¿Â½Â¦')-- PSG0703216_ÃƒÂ¦ & R CONSTRUCTION PTE LTD
                ) AS JoinKey, 
                CONVERT(DATETIME, IIF(ISDATE([Current Input Record Version]) = 1, [Current Input Record Version], NULL)) AS ModifiedDate,
                CONVERT(BIT, 0) AS 'ExcludeCL'
            INTO #OFAC_Reconciliation
                FROM dbo.OFAC_Reconciliation_All;

            --------------------------------------------------------------------------------
            -- Exclude Older DUPES
            --------------------------------------------------------------------------------
            WITH src AS (
                SELECT
                    ROW_NUMBER() OVER(PARTITION BY JoinKey ORDER BY ModifiedDate DESC) AS 'RowNumber', 
                    COUNT(*) OVER(PARTITION BY JoinKey) AS 'CountRows',
                    rec.*
                FROM #OFAC_Reconciliation AS rec
            )
            UPDATE src SET ExcludeCL = 1
            WHERE RowNumber > 1;

            CREATE CLUSTERED INDEX idx_JoinKey ON #OFAC_Reconciliation (JoinKey);

            -- Pull all currently active EDW producers and load into temp table where no match is found against the producer files from Compliance Link
            -- this is the SELECT statement from the SSIS pacakge. Any changes to the package should be added here also.
            WITH cte_ofac AS
            (SELECT *,
            LEFT(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                --REPLACE(--REPLACE(--REPLACE(--REPLACE(--REPLACE(
            companyCode COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            --  ' ', '') COLLATE SQL_Latin1_General_CP1253_CI_AS, -- And Spaces
            --  '-', '') COLLATE SQL_Latin1_General_CP1253_CI_AS, -- And Dashes
            --  '.', '') COLLATE SQL_Latin1_General_CP1253_CI_AS, -- 2022-08-31 Removing the "." does not improve the reconciliation
            --  '_', '') COLLATE SQL_Latin1_General_CP1253_CI_AS, -- I don't think we need this
            --  ',', '') COLLATE SQL_Latin1_General_CP1253_CI_AS, -- Nor does "," (Now the commas loading issue has been dealt with)
            '"', '') COLLATE SQL_Latin1_General_CP1253_CI_AS,    -- Excluded as we replace them in the load (Could be improved by lopping them off the beginning and end instead of replacing all)
            '''-''', '-') COLLATE SQL_Latin1_General_CP1253_CI_AS,   -- 2022-08-31 Single quotes around '-' MUST be removed to get a good match
            '''+''', '+') COLLATE SQL_Latin1_General_CP1253_CI_AS,   -- 2022-08-31 Single quotes around '+' MUST be removed to get a good match
            '''=''', '=') COLLATE SQL_Latin1_General_CP1253_CI_AS,   -- 2022-08-31 Single quotes around '=' MUST be removed to get a good match
            '''@''', '@') COLLATE SQL_Latin1_General_CP1253_CI_AS,   -- 2022-08-31 Single quotes around '@' MUST be removed to get a good match
            CHAR(150), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(192), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(193), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(194), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(195), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(196), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(197), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(199), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(200), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS,
            CHAR(201), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(202), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(203), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(204), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(205), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(206), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(208), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(209), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(210), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(211), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(212), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(213), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(214), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(216), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(217), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(218), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(219), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(220), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            CHAR(221), 'Ã¯Â¿Â½') COLLATE SQL_Latin1_General_CP1253_CI_AS, 
            120) AS JoinKey
            FROM dbo.OFAC_UNION AS src
                JOIN MDS.mdm.Lists AS lst ON src.[System] = CONVERT(VARCHAR(255), lst.[Code]) COLLATE DATABASE_DEFAULT 
                    WHERE lst.Name = 'OFAC Source Systems'
            ),
            cte_first AS
            (
                --we only want to push the inital version of a company
                SELECT *,
                    ROW_NUMBER() OVER (PARTITION BY Joinkey ORDER BY CreateDatetime) AS RowNum
                FROM cte_ofac
            )
            INSERT INTO dbo.OFAC_Reconciliation(
            JoinKey,
            [Unique Customer Id],
            CompanyLegalName,
            CompanyCode,
            AddressLine1,
            AddressLine2,
            AddressLine3,
            AddressLine4,
            AddressLine5,
            City,
            [State],
            Country,
            ZipCode,
            [System],
            CreateDatetime,
            ModifyDatetime,
            IsActive, 
            CLActive, 
            Exclude, 
            ExcludeCL     
            )
                SELECT
                COALESCE(ofac.joinkey, rec.joinkey) AS JoinKey,    
                rec.[Unique Customer Id],
                    mins.CompanyLegalName,
                ofac.CompanyCode,    
                    mins.AddressLine1,
                    mins.AddressLine2,
                    -- Quick fix for bad data from SUN
                    CASE WHEN mins.CompanyCode IN ('CL94732', 'USC_CL94732') THEN '11302 GLENBROOK CIR.' ELSE mins.AddressLine3 END AS AddressLine3,
                    CASE WHEN mins.CompanyCode IN ('USC_VEND801', 'VEND801') THEN 'SUITE 700 7089' ELSE mins.AddressLine4 END AS AddressLine4,
                    mins.AddressLine5,
                    mins.City,
                    mins.State,
                    mins.Country,
                    mins.ZipCode,
                    mins.System,
                ofac.createdatetime,
                COALESCE(ofac.modifydatetime, rec.modifieddate) as ModifyDateTime,
                ofac.IsActive,
                rec.IsActive AS CLActive,
                0 AS Exclude,
                COALESCE(rec.ExcludeCL, 0) AS ExcludeCL
                FROM cte_ofac AS ofac
                    JOIN cte_first as mins ON ofac.CompanyCode = mins.CompanyCode AND mins.RowNum = 1 AND ofac.iscurrent = 1
                    FULL OUTER JOIN #OFAC_Reconciliation rec
                    ON ofac.JoinKey = rec.JoinKey;


            -- Gather info for etl_controller
            SET @vn_rows_processed = ROWCOUNT_BIG();
            SET @vn_last_processed_event_id = SCOPE_IDENTITY();
            SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                    @vn_max_event_id);

            SELECT @vdt_data_datetime = ( SELECT sql_date
                FROM ETL.dbo.day
                WHERE    today = 1
                                                );

            -- Update etl_controller
            EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                            @pn_rows_processed = @vn_rows_processed,
                            @pdt_data_datetime = @vdt_data_datetime,
                            @pdt_process_start_datetime = @vdt_process_start_datetime,
                            @pdt_process_end_datetime = @vdt_process_end_datetime,
                            @pn_error_number = @vn_error, @ps_comment = NULL,
                            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
                        + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
                        + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                        @pn_rows_processed = @vn_rows_processed,
                        @pdt_process_start_datetime = @vdt_process_start_datetime,
                        @pdt_data_datetime = @vdt_data_datetime,
                        @pdt_process_end_datetime = @vdt_process_end_datetime,
                        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
                        @pn_max_processed_event_id = @vn_max_event_id;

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

END;